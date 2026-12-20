local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

local SPEED_GAMEPASS_ID = 1899806275
local BASE_SPEED  = 45
local BOOST_SPEED = 70

local ownsSpeed = {}      -- [player] = bool (владеет геймпассом G4)
local speedOverride = {}  -- [player] = "basic" | "boost" | nil (ручной выбор командой)

local function targetSpeed(player)
	local override = speedOverride[player]
	if override == "basic" then return BASE_SPEED end
	if override == "boost" then return BOOST_SPEED end
	-- авто: по владению геймпассом
	return ownsSpeed[player] and BOOST_SPEED or BASE_SPEED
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
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.WalkSpeed = targetSpeed(player)
end

local function checkOwnership(player)
	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, SPEED_GAMEPASS_ID)
	end)
	if ok then
		ownsSpeed[player] = owns
		applySpeed(player)
	end
end

local function setupPlayer(player)
	ownsSpeed[player] = false

	if player.Character then
		onCharacterAdded(player, player.Character)
	end
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)

	-- команды только для владельцев G4
	player.Chatted:Connect(function(message)
		local cmd = string.lower((string.gsub(message, "%s+", "")))
		if cmd ~= "/basicspeed" and cmd ~= "/boostspeed" then return end
		if not ownsSpeed[player] then return end
		speedOverride[player] = (cmd == "/basicspeed") and "basic" or "boost"
		applySpeed(player)
	end)

	task.spawn(function()
		checkOwnership(player)
	end)
end

for _, player in ipairs(Players:GetPlayers()) do
	setupPlayer(player)
end
Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(function(player)
	ownsSpeed[player] = nil
	speedOverride[player] = nil
end)

-- мгновенное применение при покупке в игре
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
	if passId ~= SPEED_GAMEPASS_ID or not wasPurchased then return end
	ownsSpeed[player] = true
	speedOverride[player] = nil  -- сбрасываем ручной выбор → авто-буст
	applySpeed(player)
end)