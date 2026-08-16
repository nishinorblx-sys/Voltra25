--!strict

local Visual = require(script.Parent.ClubVisualComponents)
local Workspace = {}

function Workspace.new(parent: Instance, stories: any): ScrollingFrame
	local root = Instance.new("ScrollingFrame") root.Name = "WorldNewsWorkspace" root.BackgroundTransparency = 1 root.BorderSizePixel = 0 root.Size = UDim2.new(1, 0, 0, 560) root.AutomaticCanvasSize = Enum.AutomaticSize.Y root.CanvasSize = UDim2.new() root.ScrollBarThickness = 3 root.Parent = parent
	local layout = Instance.new("UIListLayout") layout.Padding = UDim.new(0, 9) layout.Parent = root
	for index, story in stories or {} do Visual.NewsHeadlineCard(root, story, index) end
	return root
end

return Workspace
