local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local NightEvent = {};
NightEvent.IsStarted = false;
NightEvent.CurrentTween = nil;

function NightEvent:Start()
	task.spawn(function()
		if NightEvent.IsStarted then
			return
		end
		if NightEvent.CurrentTween then
			NightEvent.CurrentTween:Cancel()
			NightEvent.CurrentTween = nil
		end
		NightEvent.CurrentTween = TweenService:Create(
			Lighting,
			TweenInfo.new(5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut),
			{
				ClockTime = 0
			}
		);
		NightEvent.CurrentTween:Play()
		NightEvent.IsStarted = true
	end)
end

function NightEvent:Stop()
	task.spawn(function()
		if not NightEvent.IsStarted then
			return
		end
		if NightEvent.CurrentTween then
			NightEvent.CurrentTween:Cancel()
			NightEvent.CurrentTween = nil
		end
		NightEvent.CurrentTween = TweenService:Create(
			Lighting,
			TweenInfo.new(5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut),
			{
				ClockTime = 10
			}
		);
		NightEvent.CurrentTween:Play()
		NightEvent.IsStarted = false
	end)
end

return NightEvent;