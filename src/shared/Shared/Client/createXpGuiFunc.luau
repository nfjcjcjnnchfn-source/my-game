local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local EffectGuiStorage = ReplicatedStorage:WaitForChild("EffectGuiStorage")

local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local LABELS = {
	EarnFame = "Fame",
	LoseFame = "Fame",
	Bloodline_Frame = "Bloodline",
}

local NO_SIGN = {
	LoseFame = true,
}

local FADE_STEPS = 10
local FADE_STEP_TIME = 0.1
local HOLD_TIME = 2
local LIFETIME = 3

return function (XpName : string, amount : number, parent : Player?)
	if not parent then
		if RunService:IsClient() then
			parent = Players.LocalPlayer
		else
			return
		end
	end

	local template = EffectGuiStorage:FindFirstChild(XpName)
	if not template then
		return
	end

	local playerGui = parent:FindFirstChild("PlayerGui")
	local holder = playerGui and playerGui:FindFirstChild("Debris")
	if not holder then
		return
	end

	task.spawn(function()
		local XpFrame = template:Clone()

		local txt = XpFrame:FindFirstChild("Txt")
		local img = XpFrame:FindFirstChild("Img")
		if not txt or not img then
			XpFrame:Destroy()
			return
		end

		local sign = NO_SIGN[XpName] and "" or "+"
		txt.Text = sign .. ClientDataStorage_Module.AddComas(amount) .. " " .. (LABELS[XpName] or XpName)

		XpFrame.Parent = holder
		XpFrame.Position = UDim2.new(math.random(2, 6) / 10, 0, math.random(2, 7) / 10, 0)
		XpFrame:TweenSize(UDim2.new(0.06, 0, 0.102, 0), "Out", "Back", 0.25, true)

		Debris:AddItem(XpFrame, LIFETIME)

		task.wait(HOLD_TIME)

		for _ = 1, FADE_STEPS do
			if not XpFrame.Parent then
				return
			end
			img.ImageTransparency += 0.1
			txt.TextTransparency += 0.1
			txt.TextStrokeTransparency += 0.1
			task.wait(FADE_STEP_TIME)
		end
	end)
end