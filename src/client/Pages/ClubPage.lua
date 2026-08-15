--!strict

local CampaignPage = require(script.Parent.CampaignPage)

local Page = {}

function Page.new(context: any): Frame
	local page = CampaignPage.new(context)
	page.Name = "Club"
	return page
end

return Page
