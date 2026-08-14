local SoundService = game:GetService("SoundService")

local Fists = script.Parent

local Char = Fists.Parent
if not Char or not Char:IsA("Model") then Char = Fists.Parent.Parent.Character end

local Humanoid = Char:WaitForChild("Humanoid")
local StompAttackID = "rbxassetid://130205410837745"
local StompAttack = Instance.new("Animation")
StompAttack.AnimationId = StompAttackID
local StompAttackTrack = Humanoid:LoadAnimation(StompAttack)
StompAttackTrack.Name = "StompAttackTrack"

local Debounce = false

local function Stomp()
	if Humanoid.Health <= 0 then return end
	StompAttackTrack:Play()
end

Fists.Activated:Connect(function()
	if not Debounce then
		Debounce = true
		Stomp()
		task.wait(.7)
		Debounce = false
	end
end)