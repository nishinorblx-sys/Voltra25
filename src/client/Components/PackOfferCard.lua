--!strict

local StoreOfferCard = require(script.Parent.StoreOfferCard)
local Component = {}

function Component.new(props: any): Frame
	return StoreOfferCard.new(props)
end

return Component
