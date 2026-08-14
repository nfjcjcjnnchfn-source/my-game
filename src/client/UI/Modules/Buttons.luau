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

if not moduledata.IsLoaded then
	repeat task.wait(.1) until moduledata.IsLoaded == true
end

local function TpOnSell()
	local Char = LocalPlayer.Character
	local Sell = workspace:WaitForChild("SellShop"):WaitForChild("Mark01")
	local HipH = Char:WaitForChild("Humanoid").HipHeight
	if Char:WaitForChild("Humanoid").Health < 0 then
		return
	end
	Char:PivotTo(CFrame.new() + Sell.Position + Vector3.new(0, HipH, 0))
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
	
	local Sellbtnconn
	local Concealconn
	local v2_conn
	local v3_conn
	
	Sellbtnconn = SellBtn.Activated:Connect(function()
		SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound"):Play()
		TpOnSell()
	end)
	
	v2_conn = ConcealBtn.MouseEnter:Connect(function()
		local enter_size = ConcealBtn:GetAttribute("EnterSize")
		local CurrentImage = nil
		for _, itm in ConcealBtn:GetChildren() do
			if itm:IsA("ImageLabel") and itm.Visible then
				CurrentImage = itm
				break	
			end
		end
		if not CurrentImage then
			return
		end
		if enter_size then
			local twn = TweenService:Create(CurrentImage, TweenInfo.new(
				.1,
				Enum.EasingStyle.Linear,
				Enum.EasingDirection.InOut
				),
				{Size = enter_size}
			);
			twn:Play()
		end
	end)
	v3_conn = ConcealBtn.MouseLeave:Connect(function()
		local default_size = ConcealBtn:GetAttribute("DefaultSize")
		local CurrentImage = nil
		for _, itm in ConcealBtn:GetChildren() do
			if itm:IsA("ImageLabel") and itm.Visible then
				CurrentImage = itm
				break	
			end
		end
		if not CurrentImage then
			return
		end
		if default_size then
			local twn = TweenService:Create(CurrentImage, TweenInfo.new(
				.1,
				Enum.EasingStyle.Linear,
				Enum.EasingDirection.InOut
				),
				{Size = default_size}
			);
			twn:Play()
		end
	end)

	table.insert(Buttons.connections, v3_conn)
	table.insert(Buttons.connections, v2_conn)
	
	Concealconn = ConcealBtn.Activated:Connect(function()
		SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound"):Play()
		if not moduledata.Data.Gamepasses["ConcealPower"] then
			MarketplaceEvents:FindFirstChild("NativePurchase"):FireServer("ConcealPower")
			return
		end
		local conceal_result = RemoteFunc:InvokeServer("ChangeConceal")
		if conceal_result then
			ConcealBtn:FindFirstChild("Conceal_Icon").Visible = true
			ConcealBtn:FindFirstChild("Conceal_Text").Visible = true	
			ConcealBtn:FindFirstChild("Reveal_Icon").Visible = false
			ConcealBtn:FindFirstChild("Reveal_Text").Visible = false
		else
			ConcealBtn:FindFirstChild("Conceal_Icon").Visible = false
			ConcealBtn:FindFirstChild("Conceal_Text").Visible = false	
			ConcealBtn:FindFirstChild("Reveal_Icon").Visible = true
			ConcealBtn:FindFirstChild("Reveal_Text").Visible = true
		end
	end)
	
	for _, AnotherButton in OptionMenuFrame:GetChildren() do
		if AnotherButton:IsA("ImageButton") and AnotherButton ~= SellBtn and AnotherButton ~= ConcealBtn then
			local new_another_conn
			local v2_conn
			local v3_conn
			v2_conn = AnotherButton.MouseEnter:Connect(function()
				local enter_size = AnotherButton:GetAttribute("EnterSize")
				local CurrentImage = nil
				for _, itm in AnotherButton:GetChildren() do
					if itm:IsA("ImageLabel") and itm.Visible then
						CurrentImage = itm
						break	
					end
				end
				if not CurrentImage then
					return
				end
				if enter_size then
					local twn = TweenService:Create(CurrentImage, TweenInfo.new(
						.1,
						Enum.EasingStyle.Linear,
						Enum.EasingDirection.InOut
						),
						{Size = enter_size}
					);
					twn:Play()
				end
			end)
			v3_conn = AnotherButton.MouseLeave:Connect(function()
				local default_size = AnotherButton:GetAttribute("DefaultSize")
				local CurrentImage = nil
				for _, itm in AnotherButton:GetChildren() do
					if itm:IsA("ImageLabel") and itm.Visible then
						CurrentImage = itm
						break	
					end
				end
				if not CurrentImage then
					return
				end
				if default_size then
					local twn = TweenService:Create(CurrentImage, TweenInfo.new(
						.1,
						Enum.EasingStyle.Linear,
						Enum.EasingDirection.InOut
						),
						{Size = default_size}
					);
					twn:Play()
				end
			end)
			new_another_conn = AnotherButton.Activated:Connect(function()
				if AnotherButton:FindFirstChildOfClass("ImageLabel") then
					local default_size = AnotherButton:GetAttribute("DefaultSize")
					if default_size then
						local CurrentImage = nil
						for _, itm in AnotherButton:GetChildren() do
							if itm:IsA("ImageLabel") and itm.Visible then
								CurrentImage = itm
								break	
							end
						end
						if not CurrentImage then
							return
						end
						CurrentImage.Size = UDim2.new(default_size.X.Scale, 0, default_size.Y.Scale, 0)
					end
				end
				SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound"):Play()
				local Frame = MainGui:FindFirstChild(AnotherButton.Name .. "_Frame")
				if Frame then
					Frame.Visible = not Frame.Visible
					FramesMdl:HideAll(Frame.Name)
				end
				if Frame.Name == "Shop_Frame" then
					ShopMenuHanlder.UpdateAllCoins()
				end
			end)
			table.insert(Buttons.connections, new_another_conn)
			table.insert(Buttons.connections, v3_conn)
			table.insert(Buttons.connections, v2_conn)
		end
	end
	
	for _, v2_button in DataMenuFrame:GetChildren() do
		if v2_button:IsA("ImageButton") then
			if MainGui:FindFirstChild(v2_button.Name .. "_Frame") then
				local new_v2_conn
				new_v2_conn = v2_button.Activated:Connect(function()
					local Frame = MainGui:FindFirstChild(v2_button.Name .. "_Frame")
					if Frame then
						SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound"):Play()
						Frame.Visible = not Frame.Visible
						FramesMdl:HideAll(Frame.Name)
					end
				end)
				table.insert(Buttons.connections, new_v2_conn)
			end
		end
	end
	
	MusclePlus.Activated:Connect(function()
		SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound"):Play()
		MainGui:FindFirstChild("Shop_Frame").Visible = true
		FramesMdl:HideAll("Shop_Frame")
		for _, page in MainGui:FindFirstChild("Shop_Frame").PageList:GetChildren() do
			if page:IsA("ScrollingFrame") and page.Name ~= "Shop" then
				page.Visible = false
			elseif page.Name == "Shop" then
				page.Visible = true
			end
		end
	end)

	CashPlus.Activated:Connect(function()
		SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound"):Play()
		MainGui:FindFirstChild("Shop_Frame").Visible = true
		FramesMdl:HideAll("Shop_Frame")
		for _, page in MainGui:FindFirstChild("Shop_Frame").PageList:GetChildren() do
			if page:IsA("ScrollingFrame") and page.Name ~= "Coin" then
				page.Visible = false
			elseif page.Name == "Coin" then
				page.Visible = true
			end
		end
		ShopMenuHanlder.UpdateAllCoins()
	end)
	
	local CurrentAutoProp = GetAutoProp()
	AutoclickerBtn.ImageColor3 = CurrentAutoProp.Collor
	AutoclickerBtn:WaitForChild("Stats_Text").Text = CurrentAutoProp.Text
	
	AutoclickerBtn.Activated:Connect(function()
		SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound"):Play()
		if LocalPlayer:GetAttribute("HasAutoClicker") then
			local AutoReslut = Events:WaitForChild("Auto"):InvokeServer()
			if AutoReslut then
				CurrentAutoProp = self.AutoclickerUI_Settings.Enabled
				AutoclickerBtn.ImageColor3 = CurrentAutoProp.Collor
				AutoclickerBtn:WaitForChild("Stats_Text").Text = CurrentAutoProp.Text
			else
				CurrentAutoProp = self.AutoclickerUI_Settings.Disabled
				AutoclickerBtn.ImageColor3 = CurrentAutoProp.Collor
				AutoclickerBtn:WaitForChild("Stats_Text").Text = CurrentAutoProp.Text
			end
		else
			if not LocalPlayer:IsInGroupAsync(34674811) then
				local AutoclickerTutorial = MainGui:WaitForChild("AutoclickerTutor_Frame")
				AutoclickerTutorial.Visible = true
				FramesMdl:HideAll(AutoclickerTutorial.Name)
				local cscs, res = pcall(function()
					GroupService:PromptJoinAsync(34674811)
				end)
				if cscs then
					local AutoReslut = Events:WaitForChild("Auto"):InvokeServer()
					if AutoReslut then
						CurrentAutoProp = self.AutoclickerUI_Settings.Enabled
						AutoclickerBtn.ImageColor3 = CurrentAutoProp.Collor
						AutoclickerBtn:WaitForChild("Stats_Text").Text = CurrentAutoProp.Text
					else
						CurrentAutoProp = self.AutoclickerUI_Settings.Disabled
						AutoclickerBtn.ImageColor3 = CurrentAutoProp.Collor
						AutoclickerBtn:WaitForChild("Stats_Text").Text = CurrentAutoProp.Text
					end
				end
			else
				local AutoReslut = Events:WaitForChild("Auto"):InvokeServer()
				if AutoReslut then
					CurrentAutoProp = self.AutoclickerUI_Settings.Enabled
					AutoclickerBtn.ImageColor3 = CurrentAutoProp.Collor
					AutoclickerBtn:WaitForChild("Stats_Text").Text = CurrentAutoProp.Text
				else
					CurrentAutoProp = self.AutoclickerUI_Settings.Disabled
					AutoclickerBtn.ImageColor3 = CurrentAutoProp.Collor
					AutoclickerBtn:WaitForChild("Stats_Text").Text = CurrentAutoProp.Text
				end
			end
		end
	end)
	
	local trans_conn
	
	trans_conn = TransformBtn.Activated:Connect(function()
		SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Click_Sound"):Play()
		local res = TransformEvents:WaitForChild("Request"):InvokeServer()
		if res then
			SoundService:WaitForChild("LocalSoundStorage"):WaitForChild("Transformation_Sound"):Play()
			TransformBtn.Visible = false
			task.wait(2)
			TransformBtn.Visible = true
		end
	end)
	
	table.insert(Buttons.connections, Sellbtnconn)
	table.insert(Buttons.connections, Concealconn)
end

function Buttons:Stop()
	for _, connection in Buttons.connections do
		connection:Disconnect()
		connection = nil
	end
end

return Buttons;
