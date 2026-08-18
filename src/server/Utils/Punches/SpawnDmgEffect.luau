local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local ClientDataStorage_Module = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local POPUP = {
	BaseWidth = 7,
	BaseHeight = 7,
	PopScale = 1.45,
	GrowTime = 0.16,
	HoldTime = 0.12,
	FadeTime = 0.6,
	RiseStuds = 6,
	SpreadRadius = 2.5,
	MaxDistance = 320,
	DistancePerScale = 220,
	MaxDistanceLimit = 20000,
	BigDamage = 100000000,
	BigMultiplier = 1.5,
	MinScale = 1,
	MaxScale = 9,
	SizeReference = 2,
	MaxActive = 45,
};

local Active = 0;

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

local function GetScaleValue(char: Model?, valueName: string): number
	if not char then return 0 end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local value = hum:FindFirstChild(valueName)
	if value and value:IsA("NumberValue") and value.Value > 0 then
		return value.Value
	end
	return 0
end

local function GetBodyScale(char: Model?): number
	if not char then return 1 end

	local scaled = GetScaleValue(char, "BodyHeightScale");
	if scaled > 0 then
		return scaled
	end

	local root = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart");
	if root and root:IsA("BasePart") and root.Size.Y > 0 then
		return root.Size.Y / POPUP.SizeReference;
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

	if Active >= POPUP.MaxActive then return end

	local final = math.floor(tonumber(Dmg) or 0);
	if final <= 0 then return end

	Active += 1;

	task.spawn(function()
		local DmgPart = nil;

		local ok = pcall(function()
			local DmgerChar = ResolveChar(Dmger);

			local widthScale = GetScaleValue(ReciverChar, "BodyWidthScale");
			if widthScale <= 0 then
				widthScale = 1;
			end

			local spread = POPUP.SpreadRadius * widthScale;
			local angle = math.random() * math.pi * 2;

			local offset = Vector3.new(
				math.cos(angle) * math.random() * spread,
				(math.random() - 0.5) * spread,
				math.sin(angle) * math.random() * spread
			);

			DmgPart = Instance.new("Part");
			DmgPart.Name = "DmgPopup";
			DmgPart.Anchored = true;
			DmgPart.CanCollide = false;
			DmgPart.CanQuery = false;
			DmgPart.CanTouch = false;
			DmgPart.CastShadow = false;
			DmgPart.Transparency = 1;
			DmgPart.Size = Vector3.new(1, 1, 1);
			DmgPart.Position = SpawnCenter + offset;
			DmgPart.Parent = workspace;

			local DmgUI = template:Clone();
			DmgUI.Parent = DmgPart;

			if DmgUI:FindFirstChild("Dmg") then
				DmgUI.Dmg.Text = "-" .. ClientDataStorage_Module.AddComas(final);
			end

			local scale = math.max(GetBodyScale(ReciverChar), GetBodyScale(DmgerChar));

			if final >= POPUP.BigDamage then
				scale *= POPUP.BigMultiplier;
			end

			scale = math.clamp(scale, POPUP.MinScale, POPUP.MaxScale);

			local targetWidth = POPUP.BaseWidth * scale;
			local targetHeight = POPUP.BaseHeight * scale;

			if DmgUI:IsA("BillboardGui") then
				DmgUI.AlwaysOnTop = true;
				DmgUI.LightInfluence = 0;
				DmgUI.StudsOffsetWorldSpace = Vector3.zero;
				DmgUI.MaxDistance = math.clamp(
					POPUP.MaxDistance + (scale * POPUP.DistancePerScale),
					POPUP.MaxDistance,
					POPUP.MaxDistanceLimit
				);
			end

			DmgUI.Size = UDim2.new(0, 0, 0, 0);

			local popTween = TweenService:Create(
				DmgUI,
				TweenInfo.new(POPUP.GrowTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Size = UDim2.new(targetWidth * POPUP.PopScale, 0, targetHeight * POPUP.PopScale, 0) }
			);

			popTween:Play();
			popTween.Completed:Wait();

			TweenService:Create(
				DmgUI,
				TweenInfo.new(POPUP.HoldTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Size = UDim2.new(targetWidth, 0, targetHeight, 0) }
			):Play();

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
		end)

		if DmgPart and DmgPart.Parent then
			DmgPart:Destroy();
		end

		Active -= 1;

		if Active < 0 then
			Active = 0;
		end

		if not ok then
			return
		end
	end)
end