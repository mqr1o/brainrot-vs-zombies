--[[
	MonetizationService.lua
	Location in Studio: ServerScriptService > Services > MonetizationService (ModuleScript)

	Wires RequestPurchasePrompt and ProcessReceipt. NOT functional until
	real Developer Product IDs are created in the Creator Dashboard and
	filled into PRODUCT_IDS below — this only wires the plumbing so the
	remote contract Net.lua already rate-limits has a live handler instead
	of silently doing nothing.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage.Modules.Net)

local MonetizationService = {}

-- Fill these in from the Creator Dashboard once real products exist, e.g.
-- AuraBoost500 = 1234567890.
local PRODUCT_IDS = {}

function MonetizationService.Init()
	Net.OnEvent("RequestPurchasePrompt", function(player, payload)
		if type(payload) ~= "table" then
			return
		end
		local productId = PRODUCT_IDS[payload.productId]
		if not productId then
			warn(("MonetizationService: unknown or unconfigured product '%s'"):format(tostring(payload.productId)))
			return
		end
		MarketplaceService:PromptProductPurchase(player, productId)
	end)

	MarketplaceService.ProcessReceipt = function(_receiptInfo)
		-- No real products configured yet; nothing to grant. Once
		-- PRODUCT_IDS is filled in, map receiptInfo.ProductId back to a
		-- productKey here, fire PurchaseGranted, then return PurchaseGranted.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return MonetizationService
