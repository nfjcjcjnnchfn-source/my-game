local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local POPUP = {
	BaseWidth = 3.2,
	BaseHeight = 3.2,
	PopScale = 1.35,
	GrowTime = 0.18,
	HoldTime = 0.12,
	FadeTime = 0.55,
	RiseStuds = 4,
	SpreadRadius = 2.5,
	MaxDistance = 220,
	BigDamage = 100000000,
	BigMultiplier = 1.3,
	MinScale = 1,
	MaxScale = 6,
};

local function GetTemplate(): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets");
	local ui = assets and assets:FindFirstChild("UI");
	return ui and ui:FindFirstChild("FightUI")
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

local function CollectFadeTargets(gui: Instance)
	local list = {};

	for _, item in gui:GetDescendants() do
		if item:IsA("TextLabel") or item:IsA("TextButton") then
			table.insert(list, { obj = item, kind = "text" });
		elseif item:IsA("ImageLabel") or item:IsA("ImageButton") then
			table.insert(list, { obj = item, kind = "image" });
		end
	end

	return list
end

return function(Dmger, Dmg: number, SpawnCenter: Vector3, ReciverChar: Model)
	if not SpawnCenter or not ReciverChar then return end

	local template = GetTemplate();
	if not template then return end

	task.spawn(function()
		local DmgerChar = ResolveChar(Dmger);

		local spread = POPUP.SpreadRadius * GetScale(ReciverChar, "BodyWidthScale");
		local angle = math.random() * math.pi * 2;

		local offset = Vector3.new(
			math.cos(angle) * math.random() * spread,
			(math.random() - 0.5) * spread,
			math.sin(angle) * math.random() * spread
		);

		local DmgPart = Instance.new("Part");
		DmgPart.Name = "DmgPopup";
		DmgPart.Anchored = true;
		DmgPart.CanCollide = false;
		DmgPart.CanQuery = false;
		DmgPart.CanTouch = false;
		DmgPart.Transparency = 1;
		DmgPart.Size = Vector3.new(1, 1, 1);
		DmgPart.Position = SpawnCenter + offset;
		DmgPart.Parent = workspace;

		local DmgUI = template:Clone();
		DmgUI.Parent = DmgPart;

		local final = math.floor(Dmg);
		if DmgUI:FindFirstChild("Dmg") then
			DmgUI.Dmg.Text = "-" .. ClientDataStorage_Module.AddComas(final);
		end

		local scale = GetScale(DmgerChar, "BodyHeightScale");
		if scale == 1 then
			scale = GetScale(ReciverChar, "BodyHeightScale");
		end

		if final >= POPUP.BigDamage then
			scale *= POPUP.BigMultiplier;
		end

		scale = math.clamp(scale, POPUP.MinScale, POPUP.MaxScale);

		local targetWidth = POPUP.BaseWidth * scale;
		local targetHeight = POPUP.BaseHeight * scale;

		if DmgUI:IsA("BillboardGui") then
			DmgUI.AlwaysOnTop = true;
			DmgUI.MaxDistance = POPUP.MaxDistance;
			DmgUI.LightInfluence = 0;
			DmgUI.StudsOffsetWorldSpace = Vector3.zero;
		end

		DmgUI.Size = UDim2.new(0, 0, 0, 0);

		local popTween = TweenService:Create(
			DmgUI,
			TweenInfo.new(POPUP.GrowTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.new(targetWidth * POPUP.PopScale, 0, targetHeight * POPUP.PopScale, 0) }
		);

		popTween:Play();
		popTween.Completed:Wait();

		local settleTween = TweenService:Create(
			DmgUI,
			TweenInfo.new(POPUP.HoldTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.new(targetWidth, 0, targetHeight, 0) }
		);

		settleTween:Play();

		local riseInfo = TweenInfo.new(POPUP.FadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out);

		if DmgUI:IsA("BillboardGui") then
			TweenService:Create(DmgUI, riseInfo, {
				StudsOffset = DmgUI.StudsOffset + Vector3.new(0, POPUP.RiseStuds * scale, 0),
			}):Play();
		else
			TweenService:Create(DmgPart, riseInfo, {
				Position = DmgPart.Position + Vector3.new(0, POPUP.RiseStuds * scale, 0),
			}):Play();
		end

		local last = nil;

		for _, entry in CollectFadeTargets(DmgUI) do
			if entry.kind == "text" then
				last = TweenService:Create(entry.obj, riseInfo, {
					TextTransparency = 1,
					TextStrokeTransparency = 1,
				});
			else
				last = TweenService:Create(entry.obj, riseInfo, {
					ImageTransparency = 1,
				});
			end
			last:Play();
		end

		if last then
			last.Completed:Wait();
		else
			task.wait(POPUP.FadeTime);
		end

		DmgPart:Destroy();
	end)
end