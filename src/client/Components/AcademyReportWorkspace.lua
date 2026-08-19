--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(ReplicatedStorage.VTR.Shared.Theme)
local Button = require(script.Parent.Button)
local PlayerPortrait = require(script.Parent.PlayerPortrait)
local Visual = require(script.Parent.ClubVisualComponents)

local Workspace = {}

local function prospectCard(parent: Instance, prospect: any, index: number, mobile: boolean, onCallUp: ((any) -> ())?, onRelease: ((any) -> ())?)
	local root = Visual.CutCornerSurface(parent, mobile and UDim2.new(1, -32, 0, 176) or UDim2.new(1 / 3, -18, 0, 176), Color3.fromRGB(80, 153, 210), false)
	root.Name = "AcademyProspectCard"
	root:SetAttribute("VTRAcademyYouthId", tostring(prospect.YouthId or ""))
	root.Position = mobile and UDim2.fromOffset(16, 50 + (index - 1) * 188) or UDim2.new((index - 1) / 3, 12 + (index - 1) * 3, 0, 50)
	local portrait = PlayerPortrait.new({ Parent = root, Player = { Name = prospect.Name, displayName = prospect.Name, portraitSeed = prospect.PortraitSeed, appearance = prospect.Appearance }, Size = UDim2.fromOffset(64, 64), Circular = true })
	portrait.Name = "AcademyFaceIcon" portrait.Position = UDim2.fromOffset(14, 14)
	Visual.Label(root, string.upper(tostring(prospect.Name or "ACADEMY PLAYER")), UDim2.fromOffset(88, 14), UDim2.new(1, -100, 0, 22), 11, Theme.Colors.White, Theme.Fonts.Display).TextTruncate = Enum.TextTruncate.AtEnd
	Visual.Label(root, tostring(prospect.Position or "--") .. "  •  " .. tostring(prospect.Overall or 0) .. " OVR  •  AGE " .. tostring(prospect.Age or "--"), UDim2.fromOffset(88, 39), UDim2.new(1, -100, 0, 18), 8, Theme.Colors.Electric, Theme.Fonts.Strong)
	Visual.Label(root, "POTENTIAL  " .. tostring(prospect.PotentialEstimate or "--") .. "  •  " .. string.upper(tostring(prospect.Trend or "STABLE")), UDim2.fromOffset(88, 59), UDim2.new(1, -100, 0, 16), 7, Theme.Colors.Silver, Theme.Fonts.Strong)
	local report = Visual.Label(root, "FOCUS  " .. string.upper(tostring(prospect.RecommendedFocus or "DEVELOPMENT")) .. "  •  " .. string.upper(tostring(prospect.PromotionRecommendation or "CONTINUE DEVELOPMENT")), UDim2.fromOffset(14, 88), UDim2.new(1, -28, 0, 32), 7, Theme.Colors.Muted, Theme.Fonts.Strong)
	report.TextWrapped = true
	local callUp = Button.new({ Text = "CALL UP", Variant = "Primary", Size = UDim2.new(.54, -18, 0, 36), OnActivated = function() if onCallUp then onCallUp(prospect) end end })
	callUp.Name = "AcademyCallUpButton" callUp.Position = UDim2.fromOffset(14, 128) callUp.Parent = root
	local release = Button.new({ Text = "RELEASE", Variant = "Secondary", Size = UDim2.new(.46, -14, 0, 36), OnActivated = function() if onRelease then onRelease(prospect) end end })
	release.Name = "AcademyReleaseButton" release.Position = UDim2.new(.54, 2, 0, 128) release.Parent = root
end

function Workspace.new(parent: Instance, props: any): Frame
	local academy = props.Academy or {}
	local latest = academy.LatestReport or {}
	local prospects = latest.Pages or {}
	local mobile = props.Mobile == true
	local rootHeight = mobile and 50 + math.max(1, #prospects) * 188 or 240
	local root = Visual.AcademyReportPage(parent, UDim2.new(1, 0, 0, rootHeight), Color3.fromRGB(80, 153, 210))
	root.Name = "AcademyReportSection"
	root:SetAttribute("VTRAcademyCapacity", tonumber(academy.Capacity) or 3)
	Visual.Label(root, "ACADEMY INTAKE  •  MONTH " .. tostring(latest.Month or 1), UDim2.fromOffset(16, 12), UDim2.new(1, -310, 0, 24), 15, Theme.Colors.White, Theme.Fonts.Display)
	local nextIntake = Visual.Label(root, tostring(#prospects) .. "/" .. tostring(academy.Capacity or 3) .. " PLACES  •  NEXT INTAKE DAY " .. tostring(academy.NextIntakeDay or "--"), UDim2.new(1, -292, 0, 15), UDim2.fromOffset(270, 18), 7, Theme.Colors.Electric, Theme.Fonts.Strong)
	nextIntake.TextXAlignment = Enum.TextXAlignment.Right
	for index, prospect in prospects do if index <= 3 then prospectCard(root, prospect, index, mobile, props.OnCallUp, props.OnRelease) end end
	if #prospects == 0 then
		local empty = Visual.Label(root, "NO ACTIVE ACADEMY PLAYERS  •  RELEASED PLACES WILL BE FILLED IN THE NEXT MONTHLY INTAKE", UDim2.fromOffset(16, 72), UDim2.new(1, -32, 0, 54), 9, Theme.Colors.Silver, Theme.Fonts.Strong)
		empty.TextWrapped = true empty.TextXAlignment = Enum.TextXAlignment.Center
	end
	return root
end

return Workspace
