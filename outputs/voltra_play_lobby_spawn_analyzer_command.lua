-- Paste this entire script into Roblox Studio Command Bar.
-- Select your Play lobby / street stadium model first.
-- The command analyzes the selected model, finds the likely pitch, and creates
-- VOLTRA_PLAY_LOBBY_LAYOUT with spawn markers for players, balls, and AI keepers.

local Selection = game:GetService("Selection")

local selected = Selection:Get()
local root = selected[1] or workspace

local OLD_NAME = "VOLTRA_PLAY_LOBBY_LAYOUT"
local old = workspace:FindFirstChild(OLD_NAME)
if old then
	old:Destroy()
end

local function isBasePart(item)
	return item and item:IsA("BasePart")
end

local function flatScore(part)
	local size = part.Size
	local area = math.max(size.X * size.Z, size.X * size.Y, size.Y * size.Z)
	local minAxis = math.min(size.X, size.Y, size.Z)
	local maxAxis = math.max(size.X, size.Y, size.Z)
	if maxAxis <= 0 then
		return 0
	end
	return area * math.clamp(maxAxis / math.max(minAxis, 0.05), 1, 160)
end

local function colorLooksLikePitch(color)
	local r = color.R
	local g = color.G
	local b = color.B
	return g > r * 1.18 and g > b * 1.05 and g > 0.22
end

local function nameLooksLikePitch(name)
	name = string.lower(tostring(name or ""))
	return string.find(name, "pitch") or string.find(name, "field") or string.find(name, "grass") or string.find(name, "turf")
end

local function choosePitchPart(container)
	local namedPitch = container:FindFirstChild("Pitch", true)
	if isBasePart(namedPitch) then
		return namedPitch
	end
	local bestPart = nil
	local bestScore = -math.huge
	for _, item in ipairs(container:GetDescendants()) do
		if isBasePart(item) and item.Transparency < 0.95 then
			local size = item.Size
			local wideEnough = math.max(size.X, size.Z) >= 60 and math.min(size.X, size.Z) >= 25
			if wideEnough then
				local score = flatScore(item)
				if colorLooksLikePitch(item.Color) then
					score *= 5
				end
				if nameLooksLikePitch(item.Name) or nameLooksLikePitch(item.Parent and item.Parent.Name) then
					score *= 7
				end
				if item.Material == Enum.Material.Grass then
					score *= 2
				end
				if score > bestScore then
					bestScore = score
					bestPart = item
				end
			end
		end
	end
	return bestPart
end

local pitchPart = choosePitchPart(root)
if not pitchPart then
	error("No likely pitch part found. Select the whole lobby/stadium model and run the command again.")
end

local rawSize = pitchPart.Size
local pitchCFrame = pitchPart.CFrame
local width = math.min(rawSize.X, rawSize.Z)
local length = math.max(rawSize.X, rawSize.Z)

-- Normalize so local Z is always the long direction of the pitch.
if rawSize.X > rawSize.Z then
	pitchCFrame = pitchCFrame * CFrame.Angles(0, math.rad(90), 0)
end

local topY = pitchPart.Position.Y + pitchPart.Size.Y * 0.5
local markerY = topY + 2.85
local ballY = topY + 1.45
local lengthPad = math.max(6, length * 0.035)
local widthPad = math.max(5, width * 0.05)
local playableHalfWidth = math.max(18, width * 0.5 - widthPad)
local playableHalfLength = math.max(30, length * 0.5 - lengthPad)

local folder = Instance.new("Folder")
folder.Name = OLD_NAME
folder:SetAttribute("AnalyzedRoot", root:GetFullName())
folder:SetAttribute("PitchPart", pitchPart:GetFullName())
folder:SetAttribute("PitchCFrame", pitchCFrame)
folder:SetAttribute("PitchWidth", width)
folder:SetAttribute("PitchLength", length)
folder:SetAttribute("TopY", topY)
folder.Parent = workspace

local markerFolder = Instance.new("Folder")
markerFolder.Name = "Markers"
markerFolder.Parent = folder

local function world(localX, localY, localZ)
	return pitchCFrame:PointToWorldSpace(Vector3.new(localX, localY, localZ))
end

local COLORS = {
	Home = Color3.fromRGB(40, 120, 255),
	Away = Color3.fromRGB(255, 45, 55),
	Keeper = Color3.fromRGB(255, 215, 35),
	Ball = Color3.fromRGB(245, 245, 245),
	Reference = Color3.fromRGB(70, 255, 120),
}

local function makeMarker(name, localPos, color, shape, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Transparency = 1
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Shape = shape or Enum.PartType.Block
	p.Size = size or Vector3.new(2.8, 0.35, 2.8)
	p.CFrame = CFrame.new(world(localPos.X, localPos.Y, localPos.Z))
	p:SetAttribute("LocalPosition", localPos)
	p:SetAttribute("WorldPosition", p.Position)
	p.Parent = markerFolder
	return p
end

local function makeFacingMarker(name, localX, localZ, side, role, color)
	local localPos = Vector3.new(localX, markerY - pitchCFrame.Position.Y, localZ)
	local p = makeMarker(name, localPos, color, Enum.PartType.Cylinder, Vector3.new(2.2, 0.35, 2.2))
	local faceTarget = world(0, markerY - pitchCFrame.Position.Y, side == "Home" and 18 or -18)
	p.CFrame = CFrame.lookAt(p.Position, faceTarget) * CFrame.Angles(math.rad(90), 0, 0)
	p:SetAttribute("Team", side)
	p:SetAttribute("Role", role)
	p:SetAttribute("UseForPlayLobby", true)
	return p
end

local zHome = -playableHalfLength
local zAway = playableHalfLength
local keeperDepth = math.max(6, length * 0.055)
local ballLocalY = ballY - pitchCFrame.Position.Y

makeMarker("PitchCenter", Vector3.new(0, markerY - pitchCFrame.Position.Y, 0), COLORS.Reference, Enum.PartType.Ball, Vector3.new(2.3, 2.3, 2.3))
makeMarker("MatchBall", Vector3.new(0, ballLocalY, 0), COLORS.Ball, Enum.PartType.Ball, Vector3.new(1.5, 1.5, 1.5))
makeMarker("TrainingBall_Home", Vector3.new(-playableHalfWidth * 0.35, ballLocalY, -playableHalfLength * 0.35), COLORS.Ball, Enum.PartType.Ball, Vector3.new(1.25, 1.25, 1.25))
makeMarker("TrainingBall_Away", Vector3.new(playableHalfWidth * 0.35, ballLocalY, playableHalfLength * 0.35), COLORS.Ball, Enum.PartType.Ball, Vector3.new(1.25, 1.25, 1.25))

makeFacingMarker("Home_AI_GK", 0, -playableHalfLength + keeperDepth, "Home", "GK", COLORS.Keeper)
makeFacingMarker("Away_AI_GK", 0, playableHalfLength - keeperDepth, "Away", "GK", COLORS.Keeper)

local modeSlots = {
	[1] = {
		Home = {{0, -10, "ST"}},
		Away = {{0, 10, "ST"}},
	},
	[2] = {
		Home = {{-playableHalfWidth * 0.24, -18, "LM"}, {playableHalfWidth * 0.24, -10, "ST"}},
		Away = {{playableHalfWidth * 0.24, 18, "LM"}, {-playableHalfWidth * 0.24, 10, "ST"}},
	},
	[3] = {
		Home = {{0, -playableHalfLength * 0.36, "CB"}, {-playableHalfWidth * 0.25, -18, "CM"}, {playableHalfWidth * 0.25, -9, "ST"}},
		Away = {{0, playableHalfLength * 0.36, "CB"}, {playableHalfWidth * 0.25, 18, "CM"}, {-playableHalfWidth * 0.25, 9, "ST"}},
	},
	[4] = {
		Home = {{-playableHalfWidth * 0.26, -playableHalfLength * 0.38, "LB"}, {playableHalfWidth * 0.26, -playableHalfLength * 0.38, "RB"}, {-playableHalfWidth * 0.22, -18, "CM"}, {playableHalfWidth * 0.22, -9, "ST"}},
		Away = {{playableHalfWidth * 0.26, playableHalfLength * 0.38, "LB"}, {-playableHalfWidth * 0.26, playableHalfLength * 0.38, "RB"}, {playableHalfWidth * 0.22, 18, "CM"}, {-playableHalfWidth * 0.22, 9, "ST"}},
	},
	[5] = {
		Home = {{0, -playableHalfLength * 0.55, "CB"}, {-playableHalfWidth * 0.38, -playableHalfLength * 0.24, "LW"}, {0, -playableHalfLength * 0.18, "CM"}, {playableHalfWidth * 0.38, -playableHalfLength * 0.24, "RW"}, {0, -9, "ST"}},
		Away = {{0, playableHalfLength * 0.55, "CB"}, {playableHalfWidth * 0.38, playableHalfLength * 0.24, "LW"}, {0, playableHalfLength * 0.18, "CM"}, {-playableHalfWidth * 0.38, playableHalfLength * 0.24, "RW"}, {0, 9, "ST"}},
	},
}

for mode, sides in pairs(modeSlots) do
	local modeFolder = Instance.new("Folder")
	modeFolder.Name = tostring(mode) .. "v" .. tostring(mode)
	modeFolder.Parent = markerFolder
	for side, slots in pairs(sides) do
		for index, slot in ipairs(slots) do
			local x, z, role = slot[1], slot[2], slot[3]
			local p = makeFacingMarker(string.format("%s_%dv%d_P%d_%s", side, mode, mode, index, role), x, z, side, role, side == "Home" and COLORS.Home or COLORS.Away)
			p:SetAttribute("Mode", mode)
			p:SetAttribute("SlotIndex", index)
			p.Parent = modeFolder
		end
	end
end

local config = {
	Root = root:GetFullName(),
	PitchPart = pitchPart:GetFullName(),
	PitchWidth = width,
	PitchLength = length,
	TopY = topY,
	PlayableHalfWidth = playableHalfWidth,
	PlayableHalfLength = playableHalfLength,
	GeneratedAt = os.date("!%Y-%m-%dT%H:%M:%SZ"),
	Usage = "Use marker.WorldPosition attributes or local positions with the PitchCFrame attribute on VOLTRA_PLAY_LOBBY_LAYOUT.",
}

local function luaString(value)
	return string.format("%q", tostring(value))
end

local function luaValue(value, indent)
	indent = indent or ""
	local kind = typeof(value)
	if kind == "string" then
		return luaString(value)
	elseif kind == "number" or kind == "boolean" then
		return tostring(value)
	elseif kind == "Vector3" then
		return string.format("Vector3.new(%.6f, %.6f, %.6f)", value.X, value.Y, value.Z)
	elseif kind == "CFrame" then
		local components = {value:GetComponents()}
		for i, component in ipairs(components) do
			components[i] = string.format("%.8f", component)
		end
		return "CFrame.new(" .. table.concat(components, ", ") .. ")"
	elseif kind == "table" then
		local lines = {"{"}
		local nextIndent = indent .. "\t"
		for key, child in pairs(value) do
			table.insert(lines, nextIndent .. "[" .. luaValue(key, nextIndent) .. "] = " .. luaValue(child, nextIndent) .. ",")
		end
		table.insert(lines, indent .. "}")
		return table.concat(lines, "\n")
	end
	return "nil"
end

local module = Instance.new("ModuleScript")
module.Name = "PlayLobbySpawnLayoutConfig"
module.Source = "return " .. luaValue(config)
module.Parent = folder

local report = Instance.new("StringValue")
report.Name = "AnalysisReport"
report.Value = string.format(
	"Analyzed %s\nPitch part: %s\nWidth: %.2f  Length: %.2f  TopY: %.2f\nCreated markers for MatchBall, training balls, Home/Away AI keepers, and 1v1-5v5 player slots.",
	root:GetFullName(),
	pitchPart:GetFullName(),
	width,
	length,
	topY
)
report.Parent = folder

Selection:Set({folder})
print("[VOLTRA] Play lobby spawn analyzer complete.")
print(report.Value)
