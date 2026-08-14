local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")

local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))


local function ResolveChar(source): Model?
	if typeof(source) ~= "Instance" then return nil end
	if source:IsA("Player") then
		return source.Character
	end
	if source:IsA("Model") then
		return source
	end
	return nil
end

local function GetScale(char: Model?, valueName: string): number
	if not char then return 1 end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 1 end
	local value = hum:FindFirstChild(valueName)
	if value and value:IsA("NumberValue") and value.Value > 0 then
		return value.Value
	end
	return 1
end

return function(Dmger, Dmg : number, SpawnCenter : Vector3, ReciverChar : Model)
	coroutine.wrap(function()
		if not SpawnCenter or not ReciverChar then return end

		local DmgerChar = ResolveChar(Dmger)

		local MaxApmpl = GetScale(ReciverChar, "BodyWidthScale")
		local RandomRange = math.max(1, math.floor(MaxApmpl))

		local X_Math = math.random()
		local Y_Math = math.random()
		local Z_Math = math.random()
		local PosAmpl_X = (X_Math == 0 and -1 or 1) * math.random(0, RandomRange)
		local PosAmpl_Y = (Y_Math == 0 and -1 or 1) * math.random(0, RandomRange)
		local PosAmpl_Z = (Z_Math == 0 and -1 or 1) * math.random(0, RandomRange)

		local DmgPart = Instance.new("Part", workspace)
		DmgPart.Anchored = true
		DmgPart.CanCollide = false
		DmgPart.CanQuery = false
		DmgPart.CanTouch = false
		DmgPart.Transparency = 1
		DmgPart.Size = Vector3.new(1, 1, 1)
		DmgPart.Position = Vector3.new(SpawnCenter.X + PosAmpl_X, SpawnCenter.Y + PosAmpl_Y, SpawnCenter.Z + PosAmpl_Z)

		local DmgUI = ReplicatedStorage:FindFirstChild("Assets"):FindFirstChild("UI"):FindFirstChild("FightUI"):Clone()
		DmgUI.Parent = DmgPart
		DmgUI.Dmg.Text = "-" .. ClientDataStorage_Module.AddComas(math.floor(Dmg))
		DmgUI.Size = UDim2.new(0, 0, 0, 0)


		local ScaleAmpl = GetScale(DmgerChar, "BodyHeightScale")
		if ScaleAmpl == 1 then
			ScaleAmpl = GetScale(ReciverChar, "BodyHeightScale")
		end

		local ScaleTween = TweenService:Create(DmgUI, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, true), {Size = UDim2.new((1.5*ScaleAmpl)*2, 0, 2*ScaleAmpl, 0)})
		ScaleTween:Play()
		ScaleTween.Completed:Wait()
		DmgPart:Destroy()
	end)()
end