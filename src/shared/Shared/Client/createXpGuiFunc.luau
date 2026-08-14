local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local EffectGuiStorage = ReplicatedStorage:WaitForChild("EffectGuiStorage")

local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

return function (XpName : string, amount : number, parent : Player?)
	if not parent then
		if RunService:IsClient() then
			parent = game.Players.LocalPlayer
		else
			return
		end
	end
	task.spawn(function()
		local XpNormal = EffectGuiStorage:FindFirstChild(XpName)
		if not XpNormal then
			return
		end
		local XpFrame = XpNormal:Clone()
		local txt = XpFrame:WaitForChild("Txt")
		local img = XpFrame:WaitForChild("Img")
		local TEDTADST = (XpFrame == "LoseFame" and "-" or "+") .. ClientDataStorage_Module.AddComas(amount) .. " " .. (XpName == "EarnFame" and "Fame" or XpName == "LoseFame" and "Fame" or XpName)
		txt.Text = (XpName == "LoseFame" and "" or "+") .. ClientDataStorage_Module.AddComas(amount) .. " " .. (XpName == "EarnFame" and "Fame" or XpName == "LoseFame" and "Fame" or XpName)
		XpFrame.Parent = parent:FindFirstChild("PlayerGui"):FindFirstChild("Debris")
		XpFrame.Position = UDim2.new(math.random(2, 6) / 10, 0, math.random(2, 7) / 10, 0)
		XpFrame:TweenSize(UDim2.new(0.06, 0, 0.102, 0), "Out", "Back", 0.25, true)
		Debris:AddItem(XpFrame, 3)
		task.wait(2)
		for _ = 1, 10 do
			img.ImageTransparency += 0.1
			txt.TextTransparency += 0.1
			txt.TextStrokeTransparency += 0.1
			task.wait(0.1)
		end
	end)
end