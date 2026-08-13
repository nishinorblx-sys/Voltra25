--!strict

local StoreOfferCard = require(script.Parent.StoreOfferCard)
local Component = {}

function Component.new(props: any): Frame
	props.Size = props.Size or UDim2.fromOffset(260, 220)
	return StoreOfferCard.new(props)
end

return Component
