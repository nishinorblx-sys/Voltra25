--!strict

local Service = {}

local function seasonDay(day: number): (number, number)
	day = math.max(1, math.floor(tonumber(day) or 1))
	local relative = (day - 1) % 365 + 1
	return relative, day - relative + 1
end

function Service.IsOpen(day: number): boolean
	local relative = seasonDay(day)
	return relative <= 28 or relative >= 150 and relative <= 178
end

function Service.Status(day: number): any
	day = math.max(1, math.floor(tonumber(day) or 1))
	local relative, seasonStart = seasonDay(day)
	if relative <= 28 then
		local closeDay = seasonStart + 27
		return { Open = true, Phase = "OPEN", OpenDay = seasonStart, CloseDay = closeDay, NextBoundaryDay = closeDay, NextOpenDay = seasonStart + 149, DaysRemaining = closeDay - day + 1 }
	elseif relative < 150 then
		local openDay = seasonStart + 149
		return { Open = false, Phase = "CLOSED", OpenDay = openDay, CloseDay = seasonStart + 177, NextBoundaryDay = openDay, NextOpenDay = openDay, DaysRemaining = openDay - day }
	elseif relative <= 178 then
		local closeDay = seasonStart + 177
		return { Open = true, Phase = "OPEN", OpenDay = seasonStart + 149, CloseDay = closeDay, NextBoundaryDay = closeDay, NextOpenDay = seasonStart + 365, DaysRemaining = closeDay - day + 1 }
	end
	local openDay = seasonStart + 365
	return { Open = false, Phase = "CLOSED", OpenDay = openDay, CloseDay = openDay + 27, NextBoundaryDay = openDay, NextOpenDay = openDay, DaysRemaining = openDay - day }
end

function Service.BoundaryEvent(day: number): any?
	local relative = seasonDay(day)
	if relative == 1 or relative == 150 then return { Kind = "TransferWindow", Title = "TRANSFER WINDOW OPENS", WindowState = "Open", Meaningful = true } end
	if relative == 28 or relative == 178 then return { Kind = "TransferDeadline", Title = "TRANSFER DEADLINE • CLOSES 23:59", WindowState = "Deadline", Meaningful = true } end
	if relative == 29 or relative == 179 then return { Kind = "TransferWindow", Title = "TRANSFER WINDOW CLOSED", WindowState = "Closed", Meaningful = true } end
	return nil
end

return Service
