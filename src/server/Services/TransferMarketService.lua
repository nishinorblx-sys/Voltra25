--!strict
local DataStoreService=game:GetService("DataStoreService")
local HttpService=game:GetService("HttpService")
local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local CardProgressionResolver=require(ReplicatedStorage.VTR.Shared.CardProgressionResolver)
local EconomyConfig=require(ReplicatedStorage.VTR.Shared.EconomyConfig)
local DeveloperConfig=require(ReplicatedStorage.VTR.Shared.DeveloperConfig)
local Service={};Service.__index=Service
local VALID_DURATIONS={[3600]=true,[10800]=true,[21600]=true,[43200]=true,[86400]=true}

local function copy(value:any):any
	if type(value)~="table"then return value end
	local result={};for key,child in value do result[copy(key)]=copy(child)end;return result
end
local function idOf(card:any):string return tostring(card and(card.cardInstanceId or card.Id)or"")end
local function findCard(profile:any,id:string):any?for _,card in profile.PlayerCardInventory or{}do if idOf(card)==id then return card end end;return nil end
local function hasBudget(kind:any):boolean local ok,budget=pcall(function()return DataStoreService:GetRequestBudgetForRequestType(kind)end);return not ok or(tonumber(budget)or 0)>0 end
local function public(listing:any):any
	return{ListingId=listing.ListingId,SellerUserId=listing.SellerUserId,SellerName=listing.SellerName,CardInstanceId=listing.CardInstanceId,PlayerId=listing.PlayerId,Name=listing.Name,Rating=listing.Rating,Position=listing.Position,Rarity=listing.Rarity,CardType=listing.CardType,StartPrice=listing.StartPrice,CurrentBid=listing.CurrentBid,CurrentBidderUserId=listing.CurrentBidderUserId,CurrentBidderName=listing.CurrentBidderName,BidCount=listing.BidCount or 0,CreatedAt=listing.CreatedAt,EndsAt=listing.EndsAt,Status=listing.Status}
end

function Service.new(profiles:any,inventory:any,squad:any)
	return setmetatable({Profiles=profiles,Inventory=inventory,Squad=squad,Listings=DataStoreService:GetDataStore("VTR25_TransferListings_v4"),Index=DataStoreService:GetOrderedDataStore("VTR25_TransferIndex_v4"),Mail=DataStoreService:GetDataStore("VTR25_TransferMail_v4"),Local={},Token=game.JobId~=""and game.JobId or HttpService:GenerateGUID(false)},Service)
end

function Service:_queueMail(userId:number,entry:any):boolean
	local queued=false
	local ok=pcall(function()self.Mail:UpdateAsync(tostring(userId),function(current:any)
		local mail=type(current)=="table"and current or{}
		for _,existing in mail do if existing.TransactionId==entry.TransactionId then queued=true;return mail end end
		table.insert(mail,copy(entry));queued=true;return mail
	end)end)
	return ok and queued
end

function Service:_queuePendingRefunds(listing:any)
	for _,refund in listing.PendingRefunds or{}do
		if(tonumber(refund.UserId)or 0)>0 and(tonumber(refund.Amount)or 0)>0 then
			self:_queueMail(refund.UserId,{TransactionId=refund.TransactionId,Type="Coins",Amount=refund.Amount})
			local online=Players:GetPlayerByUserId(refund.UserId)
			if online then task.spawn(function()self:_applyMail(online)end)end
		end
	end
end

function Service:_removeCard(profile:any,id:string)
	for index,reference in profile.TransferList or{}do if reference==id then table.remove(profile.TransferList,index);break end end
	if profile.SquadState and profile.SquadState.transferList then for index,reference in profile.SquadState.transferList do if reference==id then table.remove(profile.SquadState.transferList,index);break end end end
	for index,card in profile.PlayerCardInventory or{}do if idOf(card)==id then table.remove(profile.PlayerCardInventory,index);break end end
	if profile.PlayerCardMeta then profile.PlayerCardMeta[id]=nil end;if profile.PlayerInstructions then profile.PlayerInstructions[id]=nil end
end

function Service:_deliverExactCard(profile:any,entry:any)
	local snapshot=copy(entry.Card);local id=idOf(snapshot);if id==""or findCard(profile,id)then return end
	local calendar=profile.ClubMode and profile.ClubMode.ClubCalendar;local day=math.max(1,math.floor(tonumber(calendar and calendar.CurrentDay)or 1));local registrationOpen=day<=28 or(day>=150 and day<=178)
	snapshot.Id=id;snapshot.cardInstanceId=id;snapshot.location=registrationOpen and"club"or"incoming_transfer";snapshot.Location=snapshot.location;table.insert(profile.PlayerCardInventory,snapshot)
	profile.PlayerCardMeta=type(profile.PlayerCardMeta)=="table"and profile.PlayerCardMeta or{}
	local meta=copy(entry.Meta or{});meta.Favorite=nil;meta.Locked=nil;profile.PlayerCardMeta[id]=meta
	if not registrationOpen and profile.ClubMode then profile.ClubMode.IncomingTransfers=type(profile.ClubMode.IncomingTransfers)=="table"and profile.ClubMode.IncomingTransfers or{};table.insert(profile.ClubMode.IncomingTransfers,{CardInstanceId=id,AcquiredAtDay=day,RegistrationStatus="Waiting for registration window"})end
end

function Service:_applyMail(player:Player)
	local profile=self.Profiles:GetProfile(player);if not profile then return end
	local ok,mail=pcall(function()return self.Mail:GetAsync(tostring(player.UserId))end);if not ok or type(mail)~="table"or#mail==0 then return end
	profile.TransferTransactionLedger=type(profile.TransferTransactionLedger)=="table"and profile.TransferTransactionLedger or{}
	local processed:{[string]:boolean}={}
	for _,entry in mail do
		local transactionId=tostring(entry.TransactionId or"")
		if transactionId~=""and profile.TransferTransactionLedger[transactionId]==nil then
			if entry.Type=="Coins"then
				profile.Currency.Coins=math.min(EconomyConfig.MaximumCoins,(tonumber(profile.Currency.Coins)or 0)+(tonumber(entry.Amount)or 0))
				if entry.FinanceCategory=="TransferProfit"then local management=profile.CampaignProgress and profile.CampaignProgress.Management;if management then management.Finance=type(management.Finance)=="table"and management.Finance or{};management.Finance.TransferProfit=(tonumber(management.Finance.TransferProfit)or 0)+(tonumber(entry.Amount)or 0)end end
			elseif entry.Type=="RemoveCard"then self:_removeCard(profile,tostring(entry.CardId or""))
			elseif entry.Type=="ReturnCard"then local card=findCard(profile,tostring(entry.CardId or""));if card then self.Squad:MovePlayer(player,idOf(card),"Club",nil)end
			elseif entry.Type=="ExactCard"then self:_deliverExactCard(profile,entry)end
			profile.TransferTransactionLedger[transactionId]={AppliedAt=os.time(),Type=entry.Type}
		end
		if transactionId~=""then processed[transactionId]=true end
	end
	if self.Profiles:Save(player,true)then pcall(function()self.Mail:UpdateAsync(tostring(player.UserId),function(current:any)
		local retained={}
		for _,entry in type(current)=="table"and current or{}do if not processed[tostring(entry.TransactionId or"")]then table.insert(retained,entry)end end
		return#retained>0 and retained or nil
	end)end)end
end

function Service:_write(id:string,listing:any):boolean
	local saved=false;if hasBudget(Enum.DataStoreRequestType.SetIncrementAsync)then saved=pcall(function()self.Listings:SetAsync(id,listing)end)end
	local indexed=listing.Status~="Active";if saved and listing.Status=="Active"and hasBudget(Enum.DataStoreRequestType.SetIncrementSortedAsync)then indexed=pcall(function()self.Index:SetAsync(id,listing.EndsAt)end)end
	if not saved or not indexed then self.Local[id]=copy(listing)end;return saved or self.Local[id]~=nil
end

function Service:_settle(source:any)
	if not source or not table.find({"Active","Settling"},source.Status)or source.EndsAt>os.time()then return end
	local claimed=false;local listing=source
	local ok,updated=pcall(function()return self.Listings:UpdateAsync(source.ListingId,function(current:any)
		if type(current)~="table"or current.EndsAt>os.time()or not table.find({"Active","Settling"},current.Status)then return current end
		if current.Status=="Settling"and os.time()-(tonumber(current.SettlementStartedAt)or os.time())<30 and current.SettlementToken~=self.Token then return current end
		current.Status="Settling";current.SettlementToken=self.Token;current.SettlementStartedAt=os.time();claimed=true;return current
	end)end)
	if ok then if not claimed or not updated or updated.SettlementToken~=self.Token then return end;listing=updated
	elseif self.Local[source.ListingId]then listing=self.Local[source.ListingId];listing.Status="Settling"else return end
	local transaction="auction:"..tostring(listing.ListingId);local queued=false
	if(tonumber(listing.CurrentBidderUserId)or 0)>0 and type(listing.CardSnapshot)~="table"then
		-- Legacy listings generated replacement cards and cannot prove exact-instance
		-- delivery. Cancel them safely: return the escrowed card and refund the bid.
		local returned=self:_queueMail(listing.SellerUserId,{TransactionId=transaction..":legacy-return",Type="ReturnCard",CardId=listing.CardInstanceId})
		local refunded=self:_queueMail(listing.CurrentBidderUserId,{TransactionId=transaction..":legacy-refund",Type="Coins",Amount=listing.CurrentBid})
		queued=returned and refunded;if queued then listing.Status="CancelledLegacy"end
	elseif(tonumber(listing.CurrentBidderUserId)or 0)>0 then
		local remove=self:_queueMail(listing.SellerUserId,{TransactionId=transaction..":seller-card",Type="RemoveCard",CardId=listing.CardInstanceId})
		local pay=self:_queueMail(listing.SellerUserId,{TransactionId=transaction..":seller-coins",Type="Coins",Amount=listing.CurrentBid,FinanceCategory="TransferProfit"})
		local deliver=self:_queueMail(listing.CurrentBidderUserId,{TransactionId=transaction..":buyer-card",Type="ExactCard",Card=listing.CardSnapshot,Meta=listing.MetaSnapshot})
		queued=remove and pay and deliver;if queued then listing.Status="Sold"end
	else queued=self:_queueMail(listing.SellerUserId,{TransactionId=transaction..":return",Type="ReturnCard",CardId=listing.CardInstanceId});if queued then listing.Status="Expired"end end
	if not queued then listing.Status="Settling";listing.SettlementStartedAt=0 end;self:_write(listing.ListingId,listing)
	for _,userId in{listing.SellerUserId,listing.CurrentBidderUserId}do local online=tonumber(userId)and Players:GetPlayerByUserId(userId);if online then task.spawn(function()self:_applyMail(online)end)end end
	if queued and hasBudget(Enum.DataStoreRequestType.SetIncrementSortedAsync)then pcall(function()self.Index:RemoveAsync(listing.ListingId)end)end;if queued then self.Local[listing.ListingId]=nil end
end

function Service:Start()
	Players.PlayerAdded:Connect(function(player)task.spawn(function()task.wait(1);self:_applyMail(player)end)end);for _,player in Players:GetPlayers()do task.spawn(function()self:_applyMail(player)end)end
	task.spawn(function()while task.wait(5)do
		for _,listing in self.Local do self:_queuePendingRefunds(listing);self:_settle(listing)end
		if hasBudget(Enum.DataStoreRequestType.GetSortedAsync)then local loaded,pages=pcall(function()return self.Index:GetSortedAsync(true,40,nil,os.time())end);if loaded and pages then for _,entry in pages:GetCurrentPage()do local got,listing=pcall(function()return self.Listings:GetAsync(entry.key)end);if got and listing then self:_queuePendingRefunds(listing);self:_settle(listing)end end end end
	end end)
end

function Service:CreateListing(player:Player,requestedId:string,startPrice:number,duration:number):(boolean,string,any?)
	startPrice=math.floor(tonumber(startPrice)or 0);duration=math.floor(tonumber(duration)or 0);if startPrice<1000 or startPrice>EconomyConfig.MaximumCoins or not VALID_DURATIONS[duration]then return false,"Use a price of at least 1,000 and a valid auction duration.",nil end
	local profile=self.Profiles:GetProfile(player);local card=profile and findCard(profile,requestedId);if not profile or not card then return false,"Player card is not owned.",nil end
	local id=idOf(card);local meta=profile.PlayerCardMeta[id]or{};if meta.Locked or meta.Loan then return false,"Locked and loan cards cannot enter the market.",nil end
	local active=profile.CampaignProgress and profile.CampaignProgress.ActiveProject;if active and active.CardInstanceId==id then return false,"Club Project players cannot be transfer listed.",nil end;if CardProgressionResolver.IsBound(meta)then return false,"Campaign reward players are account-bound.",nil end;if card.location=="transfer_list"then return false,"Card is already transfer listed.",nil end
	local moved,message=self.Squad:MovePlayer(player,id,"TransferList",nil);if not moved then return false,message,nil end
	if not self.Profiles:Save(player,true)then self.Squad:MovePlayer(player,id,"Club",nil);self.Profiles:Save(player,true);return false,"The card could not be secured in transfer escrow.",nil end
	local snapshot=copy(card);snapshot.Id=id;snapshot.cardInstanceId=id;snapshot.location="club";snapshot.Location="club";local metaSnapshot=copy(meta);metaSnapshot.Favorite=nil;metaSnapshot.Locked=nil
	local listingId="listing_"..HttpService:GenerateGUID(false);local listing={ListingId=listingId,SellerUserId=player.UserId,SellerName=player.Name,CardInstanceId=id,PlayerId=card.playerId or card.PlayerId,Name=card.Name or card.displayName,Rating=card.Rating or card.overall,Position=card.Position or card.bestPosition,Rarity=card.Rarity,CardType=card.CardType,CardSnapshot=snapshot,MetaSnapshot=metaSnapshot,StartPrice=startPrice,CurrentBid=0,CurrentBidderUserId=0,CurrentBidderName="",BidCount=0,CreatedAt=os.time(),EndsAt=os.time()+duration,Status="Active"}
	if not self:_write(listingId,listing)then self.Squad:MovePlayer(player,id,"Club",nil);self.Profiles:Save(player,true);return false,"The auction could not be saved; the card was returned to your club.",nil end
	return true,"Player moved to escrow and listed on the global market.",public(listing)
end

function Service:GetListings(_player:Player):any
	local result,seen={},{};local ok,pages=pcall(function()return self.Index:GetSortedAsync(true,60,os.time()-86400,os.time()+86400)end)
	if ok and pages then for _,entry in pages:GetCurrentPage()do local loaded,listing=pcall(function()return self.Listings:GetAsync(entry.key)end);if loaded and listing and listing.Status=="Active"and listing.EndsAt>os.time()then seen[listing.ListingId]=true;table.insert(result,public(listing))end end end
	for id,listing in self.Local do if not seen[id]and listing.Status=="Active"and listing.EndsAt>os.time()then table.insert(result,public(listing))end end;table.sort(result,function(a,b)if a.EndsAt~=b.EndsAt then return a.EndsAt<b.EndsAt end;return(a.CurrentBid>0 and a.CurrentBid or a.StartPrice)<(b.CurrentBid>0 and b.CurrentBid or b.StartPrice)end);return result
end

function Service:PlaceBid(player:Player,listingId:string,amount:number):(boolean,string,any?)
	amount=math.floor(tonumber(amount)or 0);if amount<1000 then return false,"Invalid bid.",nil end;local profile=self.Profiles:GetProfile(player);if not profile then return false,"Profile unavailable.",nil end
	local listing=self.Local[listingId];if not listing then local ok,value=pcall(function()return self.Listings:GetAsync(listingId)end);if ok then listing=value end end;if not listing or listing.Status~="Active"or listing.EndsAt<=os.time()then return false,"Auction is no longer active.",nil end;if listing.SellerUserId==player.UserId then return false,"You cannot bid on your own player.",nil end
	local minimum=listing.CurrentBid>0 and listing.CurrentBid+250 or listing.StartPrice;if amount<minimum then return false,"Minimum bid is "..tostring(minimum).." coins.",nil end;if not DeveloperConfig.InfiniteCoinsEveryone and(tonumber(profile.Currency.Coins)or 0)<amount then return false,"Insufficient coins.",nil end
	if not DeveloperConfig.InfiniteCoinsEveryone then profile.Currency.Coins-=amount;if not self.Profiles:Save(player,true)then profile.Currency.Coins+=amount;return false,"Bid funds could not be reserved.",nil end end
	local previousUser,previousAmount=listing.CurrentBidderUserId,listing.CurrentBid;local accepted=false
	local updateOk,updated=pcall(function()return self.Listings:UpdateAsync(listingId,function(current:any)
		if type(current)~="table"or current.Status~="Active"or current.EndsAt<=os.time()then return current end;local currentMinimum=current.CurrentBid>0 and current.CurrentBid+250 or current.StartPrice;if amount<currentMinimum then return current end
		previousUser,previousAmount=current.CurrentBidderUserId,current.CurrentBid;current.BidCount=(tonumber(current.BidCount)or 0)+1
		if previousUser and previousUser>0 and previousAmount>0 and not DeveloperConfig.InfiniteCoinsEveryone then current.PendingRefunds=type(current.PendingRefunds)=="table"and current.PendingRefunds or{};table.insert(current.PendingRefunds,{UserId=previousUser,Amount=previousAmount,TransactionId="bid-refund:"..listingId..":"..tostring(current.BidCount)..":"..tostring(previousUser)})end
		current.CurrentBid=amount;current.CurrentBidderUserId=player.UserId;current.CurrentBidderName=player.Name;if current.EndsAt-os.time()<10 then current.EndsAt=os.time()+10 end;accepted=true;return current
	end)end)
	if updateOk and accepted and updated and updated.CurrentBidderUserId==player.UserId and updated.CurrentBid==amount then listing=updated
	elseif not updateOk and self.Local[listingId]then listing.BidCount=(listing.BidCount or 0)+1;if previousUser and previousUser>0 and previousAmount>0 and not DeveloperConfig.InfiniteCoinsEveryone then listing.PendingRefunds=type(listing.PendingRefunds)=="table"and listing.PendingRefunds or{};table.insert(listing.PendingRefunds,{UserId=previousUser,Amount=previousAmount,TransactionId="bid-refund:"..listingId..":"..tostring(listing.BidCount)..":"..tostring(previousUser)})end;listing.CurrentBid=amount;listing.CurrentBidderUserId=player.UserId;listing.CurrentBidderName=player.Name;if listing.EndsAt-os.time()<10 then listing.EndsAt=os.time()+10 end;self.Local[listingId]=listing;accepted=true
	else if not DeveloperConfig.InfiniteCoinsEveryone then profile.Currency.Coins=math.min(EconomyConfig.MaximumCoins,profile.Currency.Coins+amount);self.Profiles:Save(player,true)end;return false,"Another bid arrived first. Your reserved funds were returned.",nil end
	self:_queuePendingRefunds(listing)
	if hasBudget(Enum.DataStoreRequestType.SetIncrementSortedAsync)then pcall(function()self.Index:SetAsync(listingId,listing.EndsAt)end)else self.Local[listingId]=listing end
	return true,"Bid placed. Funds are reserved and the auction is synchronized globally.",public(listing)
end

return Service
