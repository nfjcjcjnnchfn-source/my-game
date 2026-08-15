local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local Warned = false;

local function GetTemplate(): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets");
	local ui = assets and assets:FindFirstChild("UI");
	local fightUi = ui and ui:FindFirstChild("FightUI");

	if not fightUi and not Warned then
		Warned = true;
		warn("[SpawnDmgEffect] ReplicatedStorage.Assets.UI.FightUI not found");
	end

	return fightUi
end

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

return function(Dmger, Dmg: number, SpawnCenter: Vector3, ReciverChar: Model)
	if not SpawnCenter or not ReciverChar then return end

	local template = GetTemplate();
	if not template then return end

	task.spawn(function()
		local DmgerChar = ResolveChar(Dmger);

		local MaxApmpl = GetScale(ReciverChar, "BodyWidthScale");
		local RandomRange = math.max(1, math.floor(MaxApmpl));

		local PosAmpl_X = (math.random() < 0.5 and -1 or 1) * math.random(0, RandomRange);
		local PosAmpl_Y = (math.random() < 0.5 and -1 or 1) * math.random(0, RandomRange);
		local PosAmpl_Z = (math.random() < 0.5 and -1 or 1) * math.random(0, RandomRange);

		local DmgPart = Instance.new("Part");
		DmgPart.Anchored = true;
		DmgPart.CanCollide = false;
		DmgPart.CanQuery = false;
		DmgPart.CanTouch = false;
		DmgPart.Transparency = 1;
		DmgPart.Size = Vector3.new(1, 1, 1);
		DmgPart.Position = SpawnCenter + Vector3.new(PosAmpl_X, PosAmpl_Y, PosAmpl_Z);
		DmgPart.Parent = workspace;

		local DmgUI = template:Clone();
		DmgUI.Parent = DmgPart;
		DmgUI.Dmg.Text = "-" .. ClientDataStorage_Module.AddComas(math.floor(Dmg));
		DmgUI.Size = UDim2.new(0, 0, 0, 0);

		local ScaleAmpl = GetScale(DmgerChar, "BodyHeightScale");
		if ScaleAmpl == 1 then
			ScaleAmpl = GetScale(ReciverChar, "BodyHeightScale");
		end

		local ScaleTween = TweenService:Create(
			DmgUI,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, true),
			{ Size = UDim2.new((1.5 * ScaleAmpl) * 2, 0, 2 * ScaleAmpl, 0) }
		);

		ScaleTween:Play();
		ScaleTween.Completed:Wait();
		DmgPart:Destroy();
	end)
end