--!strict

local Service = {}
Service.__index = Service

function Service.new(sessionId: string?): any
	return setmetatable({SessionId = sessionId or tostring(os.clock()), Events = {}, Impressions = {}}, Service)
end

function Service:Track(name: string, fields: any?)
	local safe = {}
	for key, value in fields or {} do
		local valueType = typeof(value)
		if valueType == "string" or valueType == "number" or valueType == "boolean" then
			safe[key] = value
		end
	end
	table.insert(self.Events, {Name = name, Fields = safe, At = os.clock()})
end

function Service:Impression(offer: any, placement: string, profile: string?)
	local key = tostring(offer and offer.Id or "") .. ":" .. placement
	if self.Impressions[key] then return end
	self.Impressions[key] = true
	self:Track("OfferImpression", {
		OfferId = offer and offer.Id,
		OfferKind = offer and offer.Kind,
		Section = offer and offer.Section,
		Subcategory = offer and offer.Subcategory,
		Placement = placement,
		RecommendationReason = offer and offer.RecommendationReason,
		ResponsiveProfile = profile,
		PriceLoaded = offer and offer.PriceLoaded == true,
		Owned = offer and offer.Owned == true,
		Equipped = offer and offer.Equipped == true,
	})
end

function Service:GetEvents(): {any}
	return table.clone(self.Events)
end

return Service
