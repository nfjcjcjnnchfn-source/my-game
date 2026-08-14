local SoundService = game:GetService("SoundService")

local Fists = script.Parent

local Char = Fists.Parent
if not Char or not Char:IsA("Model") then Char = Fists.Parent.Parent.Character end

local Humanoid = Char:WaitForChild("Humanoid")
local LeftFistAttackID = "rbxassetid://102945492378338"
local RightFistAttackID = "rbxassetid://104162796794141"
local LeftFistAttackA = Instance.new("Animation")
LeftFistAttackA.AnimationId = LeftFistAttackID
local LeftFistAttackTrack = Humanoid:LoadAnimation(LeftFistAttackA)
LeftFistAttackTrack.Name = "LeftFistAttack"
local RightLiftAttackA = Instance.new("Animation")
RightLiftAttackA.AnimationId = RightFistAttackID
local RightLiftAttackTrack = Humanoid:LoadAnimation(RightLiftAttackA)
RightLiftAttackTrack.Name = "RightFistAttack"
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local Punch_Sound = LocalSoundStorage:WaitForChild("Punch_Sound")

local CurrentPunch = 1
local PunchDebounce = false

local function Punch()
	if Humanoid.Health <= 0 then return end
	Punch_Sound:Play()
	if CurrentPunch == 1 then
		LeftFistAttackTrack:Play()
		CurrentPunch = 2
	else
		RightLiftAttackTrack:Play()
		CurrentPunch = 1
	end
end

Fists.Activated:Connect(function()
	if not PunchDebounce then
		PunchDebounce = true
		Punch()
		task.wait(.5)
		PunchDebounce = false
	end
end)