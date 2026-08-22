local Character = script.Parent
local RagdollJoints = require(game.ReplicatedStorage:WaitForChild("RagdollJoints"))
local head = Character:FindFirstChild("Head")
local leftarm = Character:FindFirstChild("Left Arm")
local leftleg = Character:FindFirstChild("Left Leg")
local rightleg = Character:FindFirstChild("Right Leg")
local rightarm = Character:FindFirstChild("Right Arm")
local torso = Character:FindFirstChild("Torso")
local root = Character:FindFirstChild("HumanoidRootPart")
local Ragdolled = false
local Player = game.Players:GetPlayerFromCharacter(Character)

local RagdollEvent
local RagdollRemote
local RagdollFunction

if Player then
	RagdollEvent = Player:FindFirstChild("RagdollEvent")
	RagdollFunction = Player:FindFirstChild("RagdollFunction")
	RagdollRemote = Player:FindFirstChild("RagdollRemote")
else
	RagdollEvent = Character:FindFirstChild("RagdollEvent")
	RagdollFunction = Character:FindFirstChild("RagdollFunction")
end
local Humanoid = Character:FindFirstChildOfClass("Humanoid")
local ActuallyRagdolled = 1
function IsRagdolled()
	if ActuallyRagdolled == 2 then
		return true
	end
	return false
end

-- Set the OnInvoke callback to be our function
if RagdollFunction then
	RagdollFunction.OnInvoke = IsRagdolled
end
function RemoveValueFromArray(ChosenTable, ChosenValue)
	if ChosenTable and ChosenValue then
		if #ChosenTable > 0 then
			for i, v in pairs(ChosenTable) do
				if v == ChosenValue then
					table.remove(ChosenTable, i)
				end
			end
		end
	end
end

RagdollJoints:SetupJoints(Character, Humanoid)

function DoRagdoll(Down, UseFallingDown)
	if Down then
		if not Ragdolled then
			for i,v in pairs(Humanoid:GetPlayingAnimationTracks()) do
				v:Stop()
			end
			Humanoid.AutoRotate = false
			--RagdollModule:Ragdoll(maid.instance, maid.humanoid)
			--[[for i, v in pairs(Character:GetDescendants()) do
				if v:IsA("BallSocketConstraint") or v:IsA("Motor6D") then
					v.Enabled = true
				end
			end]]
			for i, v in pairs(Character:GetDescendants()) do
				if v:IsA("Motor6D") and v.Name ~= "RootJoint" and v.Name ~= "Waist" and v.Name ~= "Root" then
					v.Enabled = false
				end
			end
			if Humanoid.RigType == Enum.HumanoidRigType.R15 then
				head.CanCollide = true
				root.CanCollide = false
			end
			if not UseFallingDown then
				if Player then
					local Falldown = script.FalldownClient:Clone()
					Falldown:FindFirstChild("Down").Value = true
					Falldown.Parent = Character
					Falldown.Disabled = false
				else
					local Falldown = script.FalldownServer:Clone()
					Falldown:FindFirstChild("Down").Value = true
					Falldown.Parent = Character
					Falldown.Disabled = false
				end
			end
			Ragdolled = true
		end
	elseif not Down then
		if Humanoid.Health > 0 then
			if Ragdolled then
				for i, v in pairs(Character:GetDescendants()) do
					if v:IsA("Motor6D") and v.Name ~= "RootJoint" and v.Name ~= "Waist" and v.Name ~= "Root" then
						v.Enabled = true
					end
				end
				Humanoid.AutoRotate = true
				if Humanoid.RigType == Enum.HumanoidRigType.R15 then
					head.CanCollide = false
					root.CanCollide = true
				end
				if not UseFallingDown then
					if Player then
						local Falldown = script.FalldownClient:Clone()
						Falldown:FindFirstChild("Down").Value = false
						Falldown.Parent = Character
						Falldown.Disabled = false
					else
						local Falldown = script.FalldownServer:Clone()
						Falldown:FindFirstChild("Down").Value = false
						Falldown.Parent = Character
						Falldown.Disabled = false
					end
				end
				--[[wait()
				for i, v in pairs(Character:GetDescendants()) do
					if v:IsA("BallSocketConstraint") or v:IsA("Motor6D") then
						v.Enabled = false
					end
				end]]
			end
			Ragdolled = false
		end
	end
end
if Player then
	RagdollRemote.OnServerEvent:Connect(function(Client, Manual, Fall)
		if Player ~= Client then return end
		--print("")
		if Manual and ActuallyRagdolled ~= 2 then
			--print("hELLO")
			if ActuallyRagdolled == 0 then
				if Humanoid.Health > 0 then
					--print("hELLO2")
					DoRagdoll(false)
					ActuallyRagdolled = 1
				end
			elseif ActuallyRagdolled == 1 then
				if Humanoid.Health > 0 then
					ActuallyRagdolled = 0
					DoRagdoll(true)
				end
			end
		elseif not Manual and ActuallyRagdolled ~= 0 then
			if Fall == true then
				if Humanoid.Health > 0 then
					ActuallyRagdolled = 2
					DoRagdoll(true, true)
					--Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp, true)
				end
			else
				if Humanoid.Health > 0 then
					ActuallyRagdolled = 1

					DoRagdoll(false, true)
					--Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp, true)
				end
			end
		end
	end)
end
RagdollEvent.Event:Connect(function(Prioity, Down, Prioitized)
	if Prioity and Down and Humanoid.Health > 0 then
		ActuallyRagdolled = 2
		DoRagdoll(Down)
	elseif Prioity and not Down and Humanoid.Health > 0 then
		ActuallyRagdolled = 1
		DoRagdoll(Down)
	end
end)
local torso = Character:FindFirstChild("Torso") or Character:FindFirstChild("UpperTorso")
Humanoid.BreakJointsOnDeath = false
torso.ChildRemoved:Connect(function(Object)
	if Object.Name == "Neck" then
		if Humanoid.RigType == Enum.HumanoidRigType.R15 then
			root.CanCollide = true
		end
		Humanoid.BreakJointsOnDeath = true
		for i, v in pairs(Character:GetDescendants()) do
			if v:IsA("BallSocketConstraint") or v:IsA("Motor6D") then
				v:Destroy()
			end
		end
	end
end)

Humanoid.Died:Connect(function()
	if Humanoid.RigType == Enum.HumanoidRigType.R15 then
		root.CanCollide = false
	end
	for i, v in pairs(Character:GetDescendants()) do
		if v:IsA("Motor6D") and v.Name ~= "RootJoint" and v.Name ~= "Root" then
			v.Enabled = false
		end
	end
end)