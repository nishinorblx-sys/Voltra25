--!strict

local RunService = game:GetService("RunService")

local Diagnostics = {}
local counters: {[string]: number} = {}
local active: {[string]: any} = {}

local function enabled(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("VTRUIResponsivenessDebug") == true
end

function Diagnostics.Count(name: string, amount: number?)
	counters[name] = (counters[name] or 0) + (amount or 1)
end

function Diagnostics.Begin(action: string, resource: string?): string
	local id = tostring(action) .. ":" .. tostring(os.clock())
	active[id] = {
		Action = action,
		Resource = resource,
		InputAt = os.clock(),
	}
	Diagnostics.Count("Actions")
	return id
end

function Diagnostics.Mark(id: string?, key: string)
	if not id or not active[id] then return end
	active[id][key] = os.clock()
end

function Diagnostics.End(id: string?, ok: boolean?)
	if not id then return end
	local data = active[id]
	if not data then return end
	active[id] = nil
	if not enabled() then return end
	local inputAt = tonumber(data.InputAt) or os.clock()
	local feedback = data.FeedbackAt and math.floor((data.FeedbackAt - inputAt) * 1000 + .5) or -1
	local sent = data.RequestSentAt and math.floor((data.RequestSentAt - inputAt) * 1000 + .5) or -1
	local ack = data.AckAt and math.floor((data.AckAt - inputAt) * 1000 + .5) or -1
	print(("[VTR UI] %s %s feedback=%dms sent=%dms ack=%dms ok=%s"):format(tostring(data.Resource or "UI"), tostring(data.Action), feedback, sent, ack, tostring(ok ~= false)))
end

function Diagnostics.Snapshot(): any
	local result = {}
	for key, value in counters do result[key] = value end
	return result
end

return Diagnostics
