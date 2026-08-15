local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local GroupService = game:GetService("GroupService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer

local Buttons = {};
Buttons.connections = {};
Buttons.AutoclickerUI_Settings = {
	Enabled = {
		Collor = Color3.fromRGB(0, 255, 0);
		Text = "Auto Clicker"
	};
	Disabled = {
		Collor = Color3.fromRGB(255, 0, 0);
		Text = "Auto Clicker"
	};
	Locked = {
		Collor = Color3.fromRGB(255, 0, 0);
		Text = "LOCKED"
	}
};

local moduledata = require(game:GetService("ReplicatedStorage").Shared.Client.LocalData)
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Events = ReplicatedStorage:WaitForChild("Events")
local TransformEvents = Events:WaitForChild("Transform")
local MarketplaceEvents = Events:WaitForChild("Marketplace")
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local Remote = ReplicatedStorage:WaitForChild("RemoteEvent")
local RemoteFunc = ReplicatedStorage:WaitForChild("RemoteFunction")
local FramesMdl = require("./Frames")

local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")
local TransformSound = LocalSoundStorage:WaitForChild("Transformation_Sound")

local HOVER_TWEEN = TweenInfo.new(.1, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut)


local FRAME_OVERRIDES = {

};


local DATA_MENU_SPECIAL = {
	AutoClicker = true,
	TransformationBtn = true,
	Add = true,
};


local CLOSE_BUTTON_NAMES = { "CloseBtn", "Close" };


local CLOSE_HANDLED_ELSEWHERE = {
	TeleportSell_Frame = true,
};

if not moduledata.IsLoaded then
	repeat task.wait(.1) until moduledata.IsLoaded == true
end

local function Track(conn: RBXScriptConnection?)
	if conn then
		table.insert(Buttons.connections, conn);
	end
end

local function PlayClick()
	ClickSound:Play();
end

local function TpOnSell()
	local Char = LocalPlayer.Character
	if not Char then return end

	local Humanoid = Char:FindFirstChildOfClass("Humanoid")
	if not Humanoid or Humanoid.Health <= 0 then return end

	local Sell = workspace:WaitForChild("SellShop"):WaitForChild("Mark01")
	Char:PivotTo(CFrame.new() + Sell.Position + Vector3.new(0, Humanoid.HipHeight, 0))
end

local function GetAutoProp()
	local HasAutoclicker = LocalPlayer:GetAttribute("HasAutoClicker")
	if HasAutoclicker then
		if moduledata.Data.AutoclickerEnabled then
			return Buttons.AutoclickerUI_Settings.Enabled
		else
			return Buttons.AutoclickerUI_Settings.Disabled
		end
	else
		return Buttons.AutoclickerUI_Settings.Locked
	end
end

local function GetVisibleImage(button: GuiObject): ImageLabel?
	for _, itm in button:GetChildren() do
		if itm:IsA("ImageLabel") and itm.Visible then
			return itm
		end
	end
	return nil
end

local function TweenImageTo(button: GuiObject, attributeName: string)
	local image = GetVisibleImage(button);
	if not image then return end

	local size = button:GetAttribute(attributeName);
	if not size then return end

	TweenService:Create(image, HOVER_TWEEN, { Size = size }):Play();
end

local function BindHover(button: GuiObject)
	Track(button.MouseEnter:Connect(function()
		TweenImageTo(button, "EnterSize");
	end))

	Track(button.MouseLeave:Connect(function()
		TweenImageTo(button, "DefaultSize");
	end))
end

local function SnapImageToDefault(button: GuiObject)
	if not button:FindFirstChildOfClass("ImageLabel") then return end

	local default_size = button:GetAttribute("DefaultSize");
	if not default_size then return end

	local image = GetVisibleImage(button);
	if not image then return end

	image.Size = UDim2.new(default_size.X.Scale, 0, default_size.Y.Scale, 0);
end


local function ResolveFrame(MainGui: ScreenGui, button: GuiObject): Frame?
	local name = button.Name;

	local override = FRAME_OVERRIDES[name];
	if override then
		return MainGui:FindFirstChild(override)
	end

	local direct = MainGui:FindFirstChild(name .. "_Frame");
	if direct then
		return direct
	end

	local base = name:match("^(.-)_?[Bb]tn$");
	if base and base ~= "" then
		return MainGui:FindFirstChild(base .. "_Frame")
	end

	return nil
end

local function ToggleFrame(Frame: Frame)
	Frame.Visible = not Frame.Visible;
	FramesMdl:HideAll(Frame.Name);
end

local function OpenShopPage(MainGui: ScreenGui, pageName: string)
	local ShopFrame = MainGui:FindFirstChild("Shop_Frame");
	if not ShopFrame then return end

	ShopFrame.Visible = true;
	FramesMdl:HideAll("Shop_Frame");

	local PageList = ShopFrame:FindFirstChild("PageList");
	if not PageList then return end

	for _, page in PageList:GetChildren() do
		if page:IsA("ScrollingFrame") then
			page.Visible = (page.Name == pageName);
		end
	end
end


local function BindCloseButtons(MainGui: ScreenGui)
	for _, frameName in FramesMdl.Default do
		if CLOSE_HANDLED_ELSEWHERE[frameName] then continue end

		local Frame = MainGui:FindFirstChild(frameName);
		if not Frame then continue end

		for _, closeName in CLOSE_BUTTON_NAMES do
			local CloseBtn = Frame:FindFirstChild(closeName, true);
			if not CloseBtn or not CloseBtn:IsA("ImageButton") then continue end

			BindHover(CloseBtn);

			Track(CloseBtn.Activated:Connect(function()
				SnapImageToDefault(CloseBtn);
				PlayClick();
				Frame.Visible = false;
			end))

			break
		end
	end
end

function Buttons:Init()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local OptionMenuFrame = MainGui:WaitForChild("OptionMenu_Frame")
	local DataMenuFrame = MainGui:WaitForChild("DataMenu_Frame")
	local SellBtn = OptionMenuFrame:WaitForChild("Sell")
	local ConcealBtn = OptionMenuFrame:WaitForChild("Conceal")
	local AutoclickerBtn = DataMenuFrame:WaitForChild("AutoClicker")
	local TransformBtn = DataMenuFrame:WaitForChild("TransformationBtn")
	local MusclePlus = DataMenuFrame:WaitForChild("Muscle"):WaitForChild("Add")
	local CashPlus = DataMenuFrame:WaitForChild("Cash"):WaitForChild("Add")
	local ShopMenuHanlder = require(script.Parent.Frames:WaitForChild("ShopMenu"))

	Track(SellBtn.Activated:Connect(function()
		PlayClick();
		TpOnSell();
	end))

	BindHover(ConcealBtn);

	Track(ConcealBtn.Activated:Connect(function()
		PlayClick();

		if not moduledata.Data.Gamepasses["ConcealPower"] then
			local purchase = MarketplaceEvents:FindFirstChild("NativePurchase");
			if purchase then
				purchase:FireServer("ConcealPower");
			end
			return
		end

		local conceal_result = RemoteFunc:InvokeServer("ChangeConceal");

		local ConcealIcon = ConcealBtn:FindFirstChild("Conceal_Icon");
		local ConcealText = ConcealBtn:FindFirstChild("Conceal_Text");
		local RevealIcon = ConcealBtn:FindFirstChild("Reveal_Icon");
		local RevealText = ConcealBtn:FindFirstChild("Reveal_Text");

		if ConcealIcon then ConcealIcon.Visible = conceal_result and true or false end
		if ConcealText then ConcealText.Visible = conceal_result and true or false end
		if RevealIcon then RevealIcon.Visible = not conceal_result end
		if RevealText then RevealText.Visible = not conceal_result end
	end))


	for _, AnotherButton in OptionMenuFrame:GetChildren() do
		if not AnotherButton:IsA("ImageButton") then continue end
		if AnotherButton == SellBtn or AnotherButton == ConcealBtn then continue end

		BindHover(AnotherButton);

		Track(AnotherButton.Activated:Connect(function()
			SnapImageToDefault(AnotherButton);
			PlayClick();

			local Frame = ResolveFrame(MainGui, AnotherButton);
			if not Frame then return end

			ToggleFrame(Frame);

			if Frame.Name == "Shop_Frame" then
				ShopMenuHanlder.UpdateAllCoins();
			end
		end))
	end


	for _, v2_button in DataMenuFrame:GetDescendants() do
		if not v2_button:IsA("ImageButton") then continue end
		if DATA_MENU_SPECIAL[v2_button.Name] then continue end

		local Frame = ResolveFrame(MainGui, v2_button);
		if not Frame then continue end

		Track(v2_button.Activated:Connect(function()
			PlayClick();
			ToggleFrame(Frame);
		end))
	end


	BindCloseButtons(MainGui);

	Track(MusclePlus.Activated:Connect(function()
		PlayClick();
		OpenShopPage(MainGui, "Shop");
	end))

	Track(CashPlus.Activated:Connect(function()
		PlayClick();
		OpenShopPage(MainGui, "Coin");
		ShopMenuHanlder.UpdateAllCoins();
	end))

	local function ApplyAutoProp(prop)
		AutoclickerBtn.ImageColor3 = prop.Collor;
		local label = AutoclickerBtn:FindFirstChild("Stats_Text");
		if label then
			label.Text = prop.Text;
		end
	end

	local function RefreshAutoclicker()
		local AutoReslut = Events:WaitForChild("Auto"):InvokeServer();
		ApplyAutoProp(AutoReslut
			and Buttons.AutoclickerUI_Settings.Enabled
			or Buttons.AutoclickerUI_Settings.Disabled);
	end

	ApplyAutoProp(GetAutoProp());

	Track(AutoclickerBtn.Activated:Connect(function()
		PlayClick();

		if LocalPlayer:GetAttribute("HasAutoClicker") then
			RefreshAutoclicker();
			return
		end

		local inGroup = false;
		pcall(function()
			inGroup = LocalPlayer:IsInGroupAsync(34674811);
		end)

		if inGroup then
			RefreshAutoclicker();
			return
		end

		local AutoclickerTutorial = MainGui:WaitForChild("AutoclickerTutor_Frame");
		AutoclickerTutorial.Visible = true;
		FramesMdl:HideAll(AutoclickerTutorial.Name);

		local prompted = pcall(function()
			GroupService:PromptJoinAsync(34674811);
		end)

		if prompted then
			RefreshAutoclicker();
		end
	end))

	Track(TransformBtn.Activated:Connect(function()
		PlayClick();

		local res = TransformEvents:WaitForChild("Request"):InvokeServer();
		if not res then return end

		TransformSound:Play();
		TransformBtn.Visible = false;
		task.wait(2);
		TransformBtn.Visible = true;
	end))
end

function Buttons:Stop()
	for _, connection in Buttons.connections do
		if connection.Connected then
			connection:Disconnect();
		end
	end
	Buttons.connections = {};
end

return Buttons;