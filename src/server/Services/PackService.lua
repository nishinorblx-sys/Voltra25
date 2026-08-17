--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VTRPendingPackAnimation = require(script.Parent:WaitForChild("PendingPackAnimationService"))

local QuickSellValueConfig = require(ReplicatedStorage.VTR.Shared.QuickSellValueConfig)
local PackData = require(script.Parent.Parent.Data.Packs)
local PlayerDatabase = require(script.Parent.Parent.Data.PlayerDatabase)

local PackService = {}
PackService.__index = PackService

local rarityOrder = { "Starter", "Common", "Bronze", "Silver", "Gold", "Rare", "Elite", "Legendary", "Icon", "Mythic" }
local rarityRank = {};for index, rarity in rarityOrder do rarityRank[rarity] = index end

local function poolFor(rarity: string): { any }
	return PlayerDatabase.Pools[rarity]
		or ((rarity == "Common" or rarity == "Bronze") and PlayerDatabase.Pools.Starter)
		or ((rarity == "Silver" or rarity == "Gold") and PlayerDatabase.Pools.Rare)
		or (rarity == "Icon" and PlayerDatabase.Pools.Legendary)
		or PlayerDatabase.Pools.Starter
end

local cardTypeAliases = {
	["Voltra Hero"] = "Hero",
	Event = "Spark",
	Champion = "Electrum",
}

local CLUB_ITEMS = {
	{Id="stamina_boost",Name="SECOND WIND",Type="Stamina",Utility="fitness_recovery"},
	{Id="training_point",Name="TRAINING CREDIT CHIP",Type="Training",Utility="training_point"},
	{Id="finisher_boost",Name="FINISHER BOOST",Type="Boost",Booster="finisher"},
	{Id="playmaker_boost",Name="PLAYMAKER BOOST",Type="Boost",Booster="playmaker"},
	{Id="contract_card",Name="CONTRACT EXTENSION",Type="Contract",Utility="contract_card"},
	{Id="morale_boost",Name="DRESSING ROOM LIFT",Type="Morale",Utility="morale_boost"},
}

local function grantClubItems(profile:any,definition:any):any
	local granted={}
	local count=math.max(0,math.floor(tonumber(definition.BonusItemCount)or 0))
	if count==0 then return granted end
	profile.Inventory=type(profile.Inventory)=="table"and profile.Inventory or{Items={}}
	profile.Inventory.Items=type(profile.Inventory.Items)=="table"and profile.Inventory.Items or{}
	local management=profile.CampaignProgress and profile.CampaignProgress.Management
	for index=1,count do
		local item=CLUB_ITEMS[((index+#profile.PlayerCardInventory+#tostring(definition.Id))%#CLUB_ITEMS)+1]
		local existing=nil;for _,ownedItem in profile.Inventory.Items do if ownedItem.Kind=="Consumable"and ownedItem.Id==item.Id then existing=ownedItem break end end
		if existing then existing.Quantity=(tonumber(existing.Quantity)or 0)+1 else table.insert(profile.Inventory.Items,{Id=item.Id,Kind="Consumable",Quantity=1,AcquiredAt=os.time()})end
		if management then
			management.Utilities=type(management.Utilities)=="table"and management.Utilities or{}
			management.Boosters=type(management.Boosters)=="table"and management.Boosters or{}
			management.ClubItemSyncLedger=type(management.ClubItemSyncLedger)=="table"and management.ClubItemSyncLedger or{}
			if item.Utility then management.Utilities[item.Utility]=(tonumber(management.Utilities[item.Utility])or 0)+1 end
			if item.Booster then management.Boosters[item.Booster]=(tonumber(management.Boosters[item.Booster])or 0)+1 end
			management.ClubItemSyncLedger[item.Id]=tonumber(existing and existing.Quantity)or 1
		end
		table.insert(granted,{Id=item.Id,Name=item.Name,Type=item.Type,Quantity=1,IsClubItem=true})
	end
	return granted
end

local function cardTypeCandidates(cardType: string?): { string }
	if type(cardType) ~= "string" or cardType == "" or cardType == "Base" then return {} end
	local result = { cardType }
	local alias = cardTypeAliases[cardType]
	if alias and alias ~= cardType then table.insert(result, alias) end
	return result
end

local function poolForCard(rarity: string, cardType: string?): { any }
	for _, candidate in cardTypeCandidates(cardType) do
		local typed = PlayerDatabase.TypedPools and PlayerDatabase.TypedPools[candidate]
		if typed then
			if typed[rarity] and #typed[rarity] > 0 then return typed[rarity] end
			local broader = PlayerDatabase.TypePools and PlayerDatabase.TypePools[candidate]
			if broader and #broader > 0 then return broader end
		end
	end
	return poolFor(rarity)
end

local function rollRarity(odds: any): string
	local roll = math.random() * 100
	local cumulative = 0
	for _, rarity in rarityOrder do
		cumulative += odds[rarity] or 0
		if roll <= cumulative then return rarity end
	end
	return "Starter"
end

local function vtrNormalizeNewPackCards(profile:any, startIndex:number)
	profile.PlayerCardInventory=profile.PlayerCardInventory or{}
	profile.PlayerCardMeta=profile.PlayerCardMeta or{}
	for index=math.max(1,startIndex),#profile.PlayerCardInventory do
		local card=profile.PlayerCardInventory[index]
		if type(card)=="table" then
			local id=card.Id or card.cardInstanceId
			card.location="club"
			card.Location="club"
			card.RosterLocation="Club"
			card.RosterSlot=nil
			if id then
				profile.PlayerCardMeta[id]=profile.PlayerCardMeta[id] or{}
				profile.PlayerCardMeta[id].AcquiredAt=profile.PlayerCardMeta[id].AcquiredAt or os.time()
				profile.PlayerCardMeta[id].NewPackPull=true
			end
		end
	end
end

local function packPrice(definition:any):number
	if type(definition)~="table"then return 0 end
	return tonumber(definition.PriceCoins or definition.priceCoins or definition.CostCoins or definition.costCoins or definition.Price or definition.price)or 0
end

local function stampQuickSellMetadata(profile:any,owned:any,definition:any,cards:{any},reveals:{any})
	profile.PlayerCardMeta=profile.PlayerCardMeta or{}
	local source=tostring(owned.source or owned.Source or "Legacy")
	local packId=owned.packId or owned.Id
	local packInstanceId=owned.packInstanceId or owned.PackInstanceId
	local values={}
	if source=="Purchase"then
		values=QuickSellValueConfig.PurchasedPackValues(cards,packPrice(definition))
	else
		for index,card in cards do values[index]=QuickSellValueConfig.NaturalValue(card)end
	end
	for index,card in cards do
		local id=card and(card.Id or card.cardInstanceId)
		if id then
			local value=values[index]or QuickSellValueConfig.NaturalValue(card)
			profile.PlayerCardMeta[id]=profile.PlayerCardMeta[id]or{}
			local meta=profile.PlayerCardMeta[id]
			meta.QuickSellValue=value
			meta.AcquiredFromPackId=packId
			meta.AcquiredFromPackInstanceId=packInstanceId
			meta.AcquisitionSource=source
			card.QuickSellValue=value
			card.AcquiredFromPackId=packId
			card.AcquiredFromPackInstanceId=packInstanceId
			card.AcquisitionSource=source
			local reveal=reveals[index]
			if type(reveal)=="table"then
				reveal.QuickSellValue=value
				reveal.AcquiredFromPackId=packId
				reveal.AcquiredFromPackInstanceId=packInstanceId
				reveal.AcquisitionSource=source
				reveal.Meta=reveal.Meta or{}
				reveal.Meta.QuickSellValue=value
				reveal.Meta.AcquiredFromPackId=packId
				reveal.Meta.AcquiredFromPackInstanceId=packInstanceId
				reveal.Meta.AcquisitionSource=source
			end
		end
	end
end

local function specialCardLimit(definition:any):number
	if type(definition)~="table"then return 0 end
	if tonumber(definition.SpecialCardLimit)then return math.clamp(math.floor(tonumber(definition.SpecialCardLimit)or 0),0,2)end
	if type(definition.GuaranteedCardType)=="string"then return 2 end
	if type(definition.CardTypeWeights)=="table"then return 1 end
	return 0
end

local function rollCardType(definition:any,index:number,specialCount:number): string?
	if specialCount>=specialCardLimit(definition)then return nil end
	if index==1 and type(definition.GuaranteedCardType)=="string" then return definition.GuaranteedCardType end
	local weights=definition.CardTypeWeights
	if type(weights)~="table" then return nil end
	local total=0
	for _,weight in weights do total+=tonumber(weight) or 0 end
	if total<=0 then return nil end
	local roll=math.random()*total
	local cumulative=0
	for cardType,weight in weights do
		cumulative+=tonumber(weight) or 0
		if roll<=cumulative then
			cardType=tostring(cardType)
			if cardType=="Base"or cardType==""then return nil end
			return cardType
		end
	end
	return nil
end

function PackService.new(profiles: any, inventory: any)
	return setmetatable({ Profiles = profiles, Inventory = inventory, LastOpen = {}, RankedProfiles = nil }, PackService)
end

local function hasVip(profile:any):boolean
	local passes=profile and profile.StoreOwnership and profile.StoreOwnership.GamePasses
	return type(passes)=="table" and table.find(passes,"vip_pass")~=nil
end

local function boostedOdds(odds:any, vip:boolean):any
	local result=table.clone(odds or {})
	if not vip then return result end
	local total=0
	for _,rarity in rarityOrder do
		local value=tonumber(result[rarity])or 0
		if (rarityRank[rarity]or 0)>=(rarityRank.Rare or 6) then value*=1.1 end
		result[rarity]=value
		total+=value
	end
	if total>0 then
		for _,rarity in rarityOrder do result[rarity]=(tonumber(result[rarity])or 0)/total*100 end
	end
	return result
end

local function lowerRarity(rarity:string):string
	local rank=rarityRank[rarity]or rarityRank.Bronze
	return rarityOrder[math.max(1,rank-1)]or"Starter"
end

local function lowTierOdds(definition:any):any
	local odds=definition.Odds or{Starter=100}
	local minimum=definition.GuaranteedMinRarity
	if not minimum then
		local bestRank=1
		for rarity,value in odds do
			if (tonumber(value)or 0)>0 then bestRank=math.max(bestRank,rarityRank[rarity]or 1)end
		end
		minimum=rarityOrder[math.max(1,bestRank-1)]or"Bronze"
	end
	local maxRank=math.max(1,(rarityRank[minimum]or 2)-1)
	local result={}
	local total=0
	local minRank=math.max(1,maxRank-1)
	for _,rarity in rarityOrder do
		local rank=rarityRank[rarity]or 1
		if rank>=minRank and rank<=maxRank then
			local value=tonumber(odds[rarity])or 0
			if value<=0 then value=(rank==maxRank and 75 or 25)end
			result[rarity]=value
			total+=value
		end
	end
	if total<=0 then result[lowerRarity(minimum)]=100 end
	return result
end

local function rollPackRarities(definition:any,odds:any):{string}
	local count=math.max(1,math.floor(tonumber(definition.CardCount)or 1))
	local goodSlots=math.min(count,math.random()<.34 and 2 or 1)
	if count<=3 then goodSlots=1 end
	local minimum=definition.GuaranteedMinRarity
	local lowOdds=lowTierOdds(definition)
	local rolled={}
	for index=1,count do rolled[index]=rollRarity(lowOdds)end
	local usedSlots={}
	for _=1,goodSlots do
		local slot
		repeat slot=math.random(1,count)until not usedSlots[slot]
		usedSlots[slot]=true
		local rarity=rollRarity(odds)
		if minimum and (rarityRank[rarity]or 0)<(rarityRank[minimum]or 0)then rarity=minimum end
		rolled[slot]=rarity
	end
	return rolled
end

function PackService:SetRankedProfiles(rankedProfiles:any)
	self.RankedProfiles=rankedProfiles
end

function PackService:GetClientData(player: Player): any?
	local profile = self.Profiles:GetProfile(player)
	if not profile then return nil end

	if self.Inventory and self.Inventory.GetClientData then
		local data = self.Inventory:GetClientData(player)
		if data then
			return {
				Packs = data.Packs or {},
				History = data.History or {},
			}
		end
	end

	local inventory = {}
	local history = {}

	for _, owned in profile.PackInventory or {} do
		local definition = PackData[owned.packId or owned.Id]
		if definition then
			if (owned.status or owned.Status) == "unopened" then
				table.insert(inventory, {
					packInstanceId = owned.packInstanceId or owned.PackInstanceId,
					packId = definition.Id,
					name = definition.Name,
					description = definition.Description,
					CardCount = definition.CardCount,
					cardCount = definition.CardCount,
					odds = table.clone(definition.Odds or {}),
					guaranteedMinRarity = definition.GuaranteedMinRarity,
					bonusItemCount = definition.BonusItemCount or 0,
					status = "unopened",
					purchasedAt = owned.purchasedAt,
					openedAt = 0,
				})
			elseif (owned.status or owned.Status) == "opened" then
				table.insert(history, {
					packInstanceId = owned.packInstanceId or owned.PackInstanceId,
					packId = definition.Id,
					name = definition.Name,
					description = definition.Description,
					status = "opened",
					purchasedAt = owned.purchasedAt,
					openedAt = owned.openedAt,
					bestPull = owned.bestPull,
				})
			end
		end
	end

	table.sort(inventory, function(a, b)
		if a.purchasedAt == b.purchasedAt then return tostring(a.packInstanceId) < tostring(b.packInstanceId) end
		return (a.purchasedAt or 0) < (b.purchasedAt or 0)
	end)

	return { Packs = inventory, History = history }
end

function PackService:Open(player: Player, packInstanceId: string): (boolean, { any } | string)
	if type(packInstanceId) ~= "string" or #packInstanceId > 80 then return false, "Invalid pack instance." end
	local owned = self.Inventory:GetPack(player, packInstanceId)
	if not owned then return false, "Unopened pack is not owned." end
	if (owned.status or owned.Status) ~= "unopened" then return false, "This pack has already been opened." end
	local definition = PackData[owned.packId or owned.Id]
	if not definition then return false, "Pack definition unavailable." end
	local now = os.clock()
	if now - (self.LastOpen[player] or 0) < 0.75 then return false, "Please wait." end
	self.LastOpen[player] = now
	owned.status = "opening";owned.Status = "opening"
	local profile = self.Profiles:GetProfile(player)
	if not profile then owned.status="unopened";owned.Status="unopened";return false,"Profile unavailable." end
	local vipBoost=hasVip(profile)
	local odds=boostedOdds(definition.Odds or { Starter = 100 },vipBoost)
	local previousCardCount = #profile.PlayerCardInventory
	local reveals = {}
	local newCards = {}
	local success = pcall(function()
		local rolled = rollPackRarities(definition,odds)
		local specialCount=0
		for index, rarity in rolled do
			local specialType=rollCardType(definition,index,specialCount)
			if specialType then specialCount+=1 end
			local pool = poolForCard(rarity,specialType)
			local playerDefinition = pool[math.random(1, #pool)]
			local added, instance = self.Inventory:AddCard(player, playerDefinition)
			if not added or not instance then error("Card grant rejected") end
			if specialType and specialType~="Base" and (instance.cardType=="Base" or instance.CardType=="Base") then
				instance.cardType=specialType
				instance.CardType=specialType
			end
			table.insert(newCards,instance)
			local details = self.Inventory:GetCardDetails(player, instance.cardInstanceId)
			if details then
				for key, value in instance do if details[key] == nil then details[key] = value end end
				details.cardType=instance.cardType
				details.CardType=instance.CardType
				details.VTRVipPackBoost=vipBoost
				table.insert(reveals, details)
			else
				instance.VTRVipPackBoost=vipBoost
				table.insert(reveals, instance)
			end
		end
	end)
	if not success or #reveals ~= definition.CardCount then
		while #profile.PlayerCardInventory > previousCardCount do table.remove(profile.PlayerCardInventory) end
		owned.status="unopened";owned.Status="unopened";owned.openedAt=0;owned.Count=1
		return false,"Pack roll failed safely. The pack was not consumed."
	end
	owned.status = "opened";owned.Status = "opened";owned.openedAt = os.time();owned.Count = 0
	vtrNormalizeNewPackCards(profile, previousCardCount + 1)
	stampQuickSellMetadata(profile,owned,definition,newCards,reveals)
	local clubItems=grantClubItems(profile,definition);reveals[1].PackClubItems=clubItems;owned.clubItems=clubItems
	local best=reveals[1];for _,card in reveals do if (card.Rating or card.overall or 0)>(best.Rating or best.overall or 0) then best=card end end
	local packRating=math.floor(tonumber(best.Rating or best.overall)or 0)
	owned.bestPull={cardInstanceId=best.cardInstanceId or best.Id,playerId=best.playerId or best.PlayerId,name=best.Name or best.displayName,rating=packRating,position=best.Position or best.bestPosition,rarity=best.Rarity or best.rarity,cardType=best.CardType or best.cardType}
	owned.packRating=packRating;owned.PackRating=packRating
	if self.RankedProfiles and self.RankedProfiles.RecordPackRating then
		self.RankedProfiles:RecordPackRating(player,packRating)
	end
	if self.Profiles.Save then self.Profiles:Save(player) end
	return true, reveals
end

function PackService:OpenAll(player: Player, packId: string): (boolean, { any } | string, number)
	if type(packId)~="string" or not PackData[packId] then return false,"Unknown pack type.",0 end
	local profile=self.Profiles:GetProfile(player);if not profile then return false,"Profile unavailable.",0 end
	local instanceIds={};for _,pack in profile.PackInventory do if (pack.packId or pack.Id)==packId and (pack.status or pack.Status)=="unopened" then table.insert(instanceIds,pack.packInstanceId or pack.PackInstanceId) end end
	if #instanceIds<2 then return false,"Open All requires at least two unopened packs of this type.",0 end
	local reveals={};local allClubItems={};local openedCount=0
	for _,instanceId in instanceIds do self.LastOpen[player]=0;local opened,result=self:Open(player,instanceId);if not opened then return false,result,openedCount end;openedCount+=1;for _,card in result::any do table.insert(reveals,card) end;for _,item in ((result::any)[1]and(result::any)[1].PackClubItems)or{}do table.insert(allClubItems,item)end end
	if reveals[1]then reveals[1].PackClubItems=allClubItems end
	return true,reveals,openedCount
end

return PackService
