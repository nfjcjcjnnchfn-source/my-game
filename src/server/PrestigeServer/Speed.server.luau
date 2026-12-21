local players = game:GetService("Players")
local marketplaceService = game:GetService("MarketplaceService")

local speedGamepassId = 1899806275
local baseSpeed  = 45
local boostSpeed = 70

local ownsSpeed = {}
local speedOverride = {}

local function targetSpeed(player)
	if player:GetAttribute("PassesPaused") then return baseSpeed end
	local override = speedOverride[player]
	if override == "basic" then return baseSpeed end
	if override == "boost" then return boostSpeed end

	return ownsSpeed[player] and boostSpeed or baseSpeed
end

local function applySpeed(player)
	local character = player.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = targetSpeed(player)
	end
end

local function onCharacterAdded(player, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then return end
	humanoid.WalkSpeed = targetSpeed(player)
end

local function checkOwnership(player)
	local ok, owns = pcall(function()
		return marketplaceService:UserOwnsGamePassAsync(player.UserId, speedGamepassId)
	end)
	if ok and owns and player.Parent == players then
		ownsSpeed[player] = owns
		applySpeed(player)
	end
end

local function setupPlayer(player)
	ownsSpeed[player] = false
	player:GetAttributeChangedSignal("PassesPaused"):Connect(function() applySpeed(player) end)

	if player.Character then
		onCharacterAdded(player, player.Character)
	end
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)

	player.Chatted:Connect(function(message)
		local cmd = string.lower((string.gsub(message, "%s+", "")))
		if cmd ~= "/basicspeed" and cmd ~= "/boostspeed" then return end
		if player:GetAttribute("PassesPaused") or not ownsSpeed[player] then return end
		speedOverride[player] = (cmd == "/basicspeed") and "basic" or "boost"
		applySpeed(player)
	end)

	task.spawn(function()
		checkOwnership(player)
	end)
end

for _, player in ipairs(players:GetPlayers()) do
	setupPlayer(player)
end
players.PlayerAdded:Connect(setupPlayer)

players.PlayerRemoving:Connect(function(player)
	ownsSpeed[player] = nil
	speedOverride[player] = nil
end)

marketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
	if passId ~= speedGamepassId or not wasPurchased then return end
	ownsSpeed[player] = true
	speedOverride[player] = nil
	applySpeed(player)
end)