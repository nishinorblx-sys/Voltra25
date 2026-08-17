--!strict

local Service = {}
Service.OpeningBalance = 150000

local INCOME_KEYS = { "Sponsors", "StadiumTickets", "FanRevenue", "MatchIncome", "WinBonuses", "CompetitionRewards", "TrophyRewards", "TransferProfit" }
local EXPENSE_KEYS = { "ContractSpend", "TrainingSpend", "CoachSpend", "WageSpend", "TransferSpend", "FacilityExpenses" }

local function total(ledger: any, keys: {string}): number
	local amount = 0
	for _, key in keys do amount += math.max(0, tonumber(ledger[key]) or 0) end
	return amount
end

function Service.Ensure(profile: any): any
	profile.CampaignProgress = type(profile.CampaignProgress) == "table" and profile.CampaignProgress or {}
	profile.CampaignProgress.Management = type(profile.CampaignProgress.Management) == "table" and profile.CampaignProgress.Management or {}
	local management = profile.CampaignProgress.Management
	management.Finance = type(management.Finance) == "table" and management.Finance or {}
	local ledger = management.Finance
	if ledger.ClubBalance == nil then
		ledger.ClubBalance = math.max(0, Service.OpeningBalance + total(ledger, INCOME_KEYS) - total(ledger, EXPENSE_KEYS))
		ledger.StartingBalance = Service.OpeningBalance
		ledger.OpeningCapitalGrant = Service.OpeningBalance
		ledger.OpeningCapitalApplied = true
	end
	ledger.ClubBalance = math.max(0, math.floor(tonumber(ledger.ClubBalance) or 0))
	if (tonumber(ledger.StartingBalance) or 0) <= 0 then ledger.StartingBalance = Service.OpeningBalance end
	return ledger
end

function Service.Spend(profile: any, amount: number, ledgerKey: string?): (boolean, string)
	local ledger = Service.Ensure(profile)
	amount = math.max(0, math.floor(tonumber(amount) or 0))
	if ledger.ClubBalance < amount then return false, "The club does not have enough operating funds." end
	ledger.ClubBalance -= amount
	if ledgerKey then ledger[ledgerKey] = (tonumber(ledger[ledgerKey]) or 0) + amount end
	return true, "Club payment recorded."
end

function Service.Credit(profile: any, amount: number, ledgerKey: string?): number
	local ledger = Service.Ensure(profile)
	amount = math.max(0, math.floor(tonumber(amount) or 0))
	ledger.ClubBalance += amount
	if ledgerKey then ledger[ledgerKey] = (tonumber(ledger[ledgerKey]) or 0) + amount end
	return ledger.ClubBalance
end

return Service
