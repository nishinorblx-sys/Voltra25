--!strict

local RunService = game:GetService("RunService")

local Service = {}

function Service.Scenarios(): {any}
	if not RunService:IsStudio() then return {} end
	return {
		{Id = "all_products_available", Name = "All products available"},
		{Id = "all_durable_owned", Name = "All durable products owned"},
		{Id = "no_products_owned", Name = "No products owned"},
		{Id = "large_balances", Name = "Large balances"},
		{Id = "zero_balances", Name = "Zero balances"},
		{Id = "failed_marketplace_metadata", Name = "Failed marketplace metadata"},
		{Id = "long_product_names", Name = "Long product names"},
		{Id = "phone_portrait", Name = "Phone portrait"},
		{Id = "ultrawide_desktop", Name = "Ultrawide desktop"},
	}
end

function Service.Attach(root: Instance, offerCount: number)
	if not RunService:IsStudio() then return end
	root:SetAttribute("VTRStoreDiagnosticEnabled", true)
	root:SetAttribute("VTRStoreDiagnosticOfferCount", offerCount)
	root:SetAttribute("VTRStoreDiagnosticScenarios", #Service.Scenarios())
end

return Service
