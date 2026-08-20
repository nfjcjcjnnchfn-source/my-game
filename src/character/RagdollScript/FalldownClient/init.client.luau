local Down = script:WaitForChild("Down")
local Character = script.Parent
local Humanoid = Character:FindFirstChildOfClass("Humanoid")
local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")
--local Velocity = HumanoidRootPart.Velocity
Humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, not Down.Value)
if Down.Value == true then
	Humanoid:ChangeState(Enum.HumanoidStateType.Physics, Down.Value)
elseif Down.Value == false then
	Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp, true)
end
--HumanoidRootPart.Velocity = Velocity

script:Destroy()