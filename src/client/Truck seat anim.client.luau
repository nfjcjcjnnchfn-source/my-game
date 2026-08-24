local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

local TARGET_COLOR = Color3.fromRGB(152, 0, 0)
local ANIMATION_ID = "rbxassetid://136679920978489"

local humanoid
local animTrack

local function findVehicleSeat(part)
	if not part then return nil end
	local obj = part
	for _ = 1, 20 do
		if obj:IsA("VehicleSeat") then
			return obj
		end
		obj = obj.Parent
		if not obj then break end
	end
	return nil
end

local function setupCharacter(character)
	humanoid = character:WaitForChild("Humanoid")
	local animator = humanoid:WaitForChild("Animator")

	local anim = Instance.new("Animation")
	anim.AnimationId = ANIMATION_ID
	animTrack = animator:LoadAnimation(anim)
	animTrack.Priority = Enum.AnimationPriority.Action2
	animTrack.Looped = true
end

player.CharacterAdded:Connect(setupCharacter)
if player.Character then
	setupCharacter(player.Character)
end

RunService.RenderStepped:Connect(function()
	if not humanoid or not animTrack then return end

	local seat = findVehicleSeat(humanoid.SeatPart)
	if seat and seat.Color == TARGET_COLOR then
		if not animTrack.IsPlaying then
			animTrack:Play()
		end
	else
		if animTrack.IsPlaying then
			animTrack:Stop()
		end
	end
end)
