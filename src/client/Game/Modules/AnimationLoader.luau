local ammloader = {};

function ammloader:Init()
	local anim_folder = workspace:WaitForChild("Animating")
	task.wait(.5)
	for _, child in anim_folder:GetChildren() do
		if child:FindFirstChildOfClass("Animation") then
			local anim = child:FindFirstChildOfClass("Animation")
			local animator = child:FindFirstChild("Animator")
			local hum = child:FindFirstChild("Humanoid")
			if animator then
				local track = animator:LoadAnimation(anim)
				track:Play()
			elseif hum then
				if hum:FindFirstChildOfClass("Animator") then
					local track = hum:FindFirstChildOfClass("Animator"):LoadAnimation(anim)
					track:Play()
				else
					local track = hum:LoadAnimation(anim)
					track:Play()
				end
			end
		end
	end
end

function ammloader:Stop()
	return nil;
end

return ammloader;