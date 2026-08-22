local Category = {}

--[[ CONFIG ]]

Category.NAME = "SUPERMOTO"			-- How the category will appear in the menu
Category.ATTRIBUTE = "SUPERMOTO"	-- "CarCategory" attribute of car must be set to this

Category.ACCESS = "GAMEPASS"					-- "ALL", "GAMEPASS", or "CUSTOM"
Category.HIDDEN = false					-- If player is not allowed to spawn category, can they still view it in the menu?
Category.PRIORITY = 0					-- Determines display order in the menu (increase to show category lower than others)

Category.GAMEPASS_ID = "1905968067"		-- Only necessary if category is set to gamepass access
Category.PROMPT_GAMEPASS = true			-- Prompt player to purchase gamepass if they do not own it

--[[ END CONFIG ]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local ownershipCache = {}

Players.PlayerRemoving:Connect(function(plr)
	ownershipCache[plr.UserId] = nil
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, gamePassId, wasPurchased)
	if wasPurchased and tostring(gamePassId) == tostring(Category.GAMEPASS_ID) then
		ownershipCache[plr.UserId] = true
	end
end)

Category.CanPlayerSpawn = function(plr: Player): boolean
	if Category.ACCESS == "CUSTOM" then
		-- Program custom behavior here
	end

	if Category.ACCESS == "GAMEPASS" then
		local cached = ownershipCache[plr.UserId]
		if cached ~= nil then
			return cached
		end

		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, Category.GAMEPASS_ID)
		end)

		if not ok then
			return false
		end

		ownershipCache[plr.UserId] = owns
		return owns
	end

	return true
end

return Category