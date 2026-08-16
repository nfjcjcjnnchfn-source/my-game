local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Dance = {};

local LocalPlayer = Players.LocalPlayer

local AdminAbuseEvents = ReplicatedStorage:WaitForChild("Events"):WaitForChild("AdminAbuse")

function Dance:Init(data)
	AdminAbuseEvents:WaitForChild("StartDance").OnClientEvent:Connect(function(danceid: number, time: number)
		local Char = LocalPlayer.Character
		if Char then
			local Humanoid = Char:FindFirstChild("Humanoid")
			if Humanoid then
				local Animator = Humanoid:FindFirstChild("Animator")
				if Animator then
					local Animation = Instance.new("Animation")
					Animation.AnimationId = "rbxassetid://"..danceid
					local Track = Animator:LoadAnimation(Animation)

					if Track.IsPlaying then
						Track:Stop()
					end

					if time ~= 0 then
						Track.Looped = true
						Track:Play()

						task.wait(time)
						if Track.IsPlaying then
							Track:Stop()
						end
					else
						Track.Looped = false
						Track:Play()

						Track.Stopped:Wait()
					end
				end
			end
		end
	end)
end

return Dance;