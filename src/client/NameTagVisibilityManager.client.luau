--[[
	NameTagVisibilityManager
	Hides all custom player nametags (BillboardGui named "NameTag" in player Heads)
	when the Cinematic Camera (Shift+C) is active.
]]

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local Workspace    = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera

-- Whether nametags are currently hidden by this script
local nameTagsHidden = false

local function shouldHideNameTags()
	return LocalPlayer:GetAttribute("CinematicCameraActive") == true
end

local function hideNameTag(player)
	local character = player.Character
	if not character then return end
	local head = character:FindFirstChild("Head")
	if not head then return end
	local nameTag = head:FindFirstChild("NameTag")
	if nameTag and nameTag:IsA("BillboardGui") then
		nameTag.Enabled = false
	end
end

local function hideAllNameTags()
	for _, player in ipairs(Players:GetPlayers()) do
		hideNameTag(player)
	end
end

local function showAllNameTags()
	for _, player in ipairs(Players:GetPlayers()) do
		-- Do NOT re-enable the local player's own nametag;
		-- HideOwnNameTag keeps it disabled and we must not override that.
		if player ~= LocalPlayer then
			local character = player.Character
			if character then
				local head = character:FindFirstChild("Head")
				if head then
					local nameTag = head:FindFirstChild("NameTag")
					if nameTag and nameTag:IsA("BillboardGui") then
						nameTag.Enabled = true
					end
				end
			end
		end
	end
end

-- Only toggle when the desired state actually changes (avoids per-frame work)
RunService.RenderStepped:Connect(function()
	local shouldHide = shouldHideNameTags()
	if shouldHide ~= nameTagsHidden then
		nameTagsHidden = shouldHide
		if shouldHide then
			hideAllNameTags()
		else
			showAllNameTags()
		end
	end
end)

-- Hide nametags on players who join or respawn while a camera mode is active
local function onCharacterAdded(player)
	return function(character)
		if not nameTagsHidden then return end
		task.wait(0.3)  -- wait for server-side NameTagScript to parent the BillboardGui
		if not nameTagsHidden then return end
		hideNameTag(player)
	end
end

for _, player in ipairs(Players:GetPlayers()) do
	player.CharacterAdded:Connect(onCharacterAdded(player))
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(onCharacterAdded(player))
end)
