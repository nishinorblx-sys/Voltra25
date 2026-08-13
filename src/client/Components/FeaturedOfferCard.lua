--!strict

local StoreOfferCard = require(script.Parent.StoreOfferCard)
local Component = {}

function Component.new(props: any): Frame
	props.Size = props.Size or UDim2.new(1, 0, 0, 320)
	return StoreOfferCard.new(props)
end

return Component
