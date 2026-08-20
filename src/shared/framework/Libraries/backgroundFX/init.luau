local main = {}

-- || CORE || --

local removeInfo = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local addInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

function main.setBackgroundFX(framework, toEnable:boolean, saturationSize: number, blurSize: number)
	local lighting = framework.useService("Lighting")
	local tweenService = framework.useService("TweenService")
	
	local blur = lighting.blur_UI
	local colorCorrection = lighting.colorCorrection_UI
	
	local saturationGoal
	local blurGoal
	
	if toEnable and not colorCorrection.Enabled then
		colorCorrection.Enabled = true
		blur.Enabled = true
		
		saturationGoal = { Saturation = saturationSize }
		blurGoal = { Size = blurSize }
		
		local saturationTween = tweenService:Create(colorCorrection, addInfo, saturationGoal)
		local blurTween = tweenService:Create(blur, addInfo, blurGoal)
		saturationTween:Play()
		blurTween:Play()
	elseif not toEnable and colorCorrection.Enabled	then
		saturationGoal = { Saturation = 0 }
		blurGoal = { Size = 0 }
		
		local saturationTween = tweenService:Create(colorCorrection, removeInfo, saturationGoal)
		local blurTween = tweenService:Create(blur, removeInfo, blurGoal)
		saturationTween:Play()
		blurTween:Play()
		
		saturationTween.Completed:Connect(function()
			colorCorrection.Enabled = false
		end)
		blurTween.Completed:Connect(function()
			blur.Enabled = false
		end)
	end
end

return main