local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local LocalSoundStorage = SoundService:WaitForChild("LocalSoundStorage")
local ClickSound = LocalSoundStorage:WaitForChild("Click_Sound")
local Events = ReplicatedStorage:WaitForChild("Events")
local Settings = Events:WaitForChild("Settings")
local Switch = Settings:WaitForChild("Switch")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")

local Settings = {};
Settings.Connections = {};

local LoadAllVisual = require(script:WaitForChild("LoadAllVisual"))
local LoadVisual = require(script:WaitForChild("LoadVisual"))
local LocalData = require(Client:WaitForChild("LocalData"))
local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))

local function GetMaxSpeed()
	local current_stage = LocalData.Data.Equipments.CurrentStage
	local stage_data = ClientDataStorage.Stage_Item[current_stage + 1]
	local speed = 16
	if stage_data then
		speed = stage_data.WalkSpeed
	end
	if LocalData.Data.Gamepasses["FastRunner"] then
		speed *= 2
	end
	return speed
end

local function GetMinSpeed()
	return 16
end

function Settings:Init()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local SettingsFrame = MainGui:WaitForChild("Setting_Frame")
	local CloseBtn = SettingsFrame:WaitForChild("CloseBtn")

	LoadAllVisual()

	for _, frm_btn in SettingsFrame.Detail:GetChildren() do
		if frm_btn:IsA("Frame") then
			local btn = frm_btn:FindFirstChild("button")
			local slider = frm_btn:FindFirstChild("Slider")
			if btn and btn:IsA("ImageButton") then
				btn.Activated:Connect(function()
					ClickSound:Play()
					local res = Switch:InvokeServer(frm_btn.Name, {os.time(), nil, nil})
					LoadVisual(frm_btn, res)
				end)
			elseif slider and slider:IsA("Frame") then
				local DragFrameFolder = slider:FindFirstChild("SlideBar_Image")
				local Dragger = DragFrameFolder:FindFirstChild("Slider"):WaitForChild("Slider")

				local MinX = 0
				local MaxX = 1

				local Dragging = false
				local dragStartMouseX = 0
				local dragStartScaleX = 0

				local Val = 0
				local sliderName = frm_btn.Name

				local function ClampScale(rawScale)
					return math.clamp(rawScale, MinX, MaxX)
				end

				local function GetMaxValue()
					if sliderName == "MuscleReveal" then
						return LocalData.Data.Stats.CurrentMuscle
					elseif sliderName == "SpeedReveal" then
						return GetMaxSpeed()
					else
						return LocalData.Data.Stats.CurrentMuscle
					end
				end

				local function GetMinValue()
					if sliderName == "SpeedReveal" then
						return GetMinSpeed()
					else
						return 0
					end
				end

				local function ScaleToValue(scale)
					local maxValue = GetMaxValue()
					local minValue = GetMinValue()

					if maxValue <= minValue then return minValue end
					if scale <= 0 then return minValue end
					if scale >= 1 then return maxValue end

					if minValue == 0 then
						local minLog = math.log(1)
						local maxLog = math.log(maxValue)
						local logValue = minLog + (maxLog - minLog) * scale
						local rawValue = math.exp(logValue)
						return math.floor(rawValue)
					else
						local minLog = math.log(minValue)
						local maxLog = math.log(maxValue)
						local logValue = minLog + (maxLog - minLog) * scale
						local rawValue = math.exp(logValue)
						return math.floor(rawValue)
					end
				end

				local function ValueToScale(value)
					local maxValue = GetMaxValue()
					local minValue = GetMinValue()

					if maxValue <= minValue then return 0 end
					if value <= minValue then return 0 end
					if value >= maxValue then return 1 end

					if minValue == 0 then
						local minLog = math.log(1)
						local maxLog = math.log(maxValue)
						local logValue = math.log(value)
						local scale = (logValue - minLog) / (maxLog - minLog)
						return ClampScale(scale)
					else
						local minLog = math.log(minValue)
						local maxLog = math.log(maxValue)
						local logValue = math.log(value)
						local scale = (logValue - minLog) / (maxLog - minLog)
						return ClampScale(scale)
					end
				end

				local function UpdateSlider(value)
					local maxValue = GetMaxValue()
					local minValue = GetMinValue()

					if value > maxValue then
						value = maxValue
					elseif value < minValue then
						value = minValue
					end

					Val = value
					if Dragger and Dragger.Parent and Dragger.Parent:FindFirstChild("Label") then
						Dragger.Parent.Label.Text = ClientDataStorage.AddComas(Val)
					else
						return
					end

					local newScale = ValueToScale(Val)
					Dragger.Position = UDim2.new(
						newScale, 0,
						Dragger.Parent.Position.Y.Scale,
						0
					)
				end

				local connInput = Dragger.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1
						or input.UserInputType == Enum.UserInputType.Touch then
						Dragging = true

						local mousePos = UserInputService:GetMouseLocation()
						local folderPos = DragFrameFolder.AbsolutePosition
						local localMouseX = mousePos.X - folderPos.X

						dragStartMouseX = localMouseX
						dragStartScaleX = Dragger.Position.X.Scale
					end
				end)

				local ConnChanged = UserInputService.InputChanged:Connect(function(input)   
					if not Dragging then return end
					if input.UserInputType ~= Enum.UserInputType.MouseMovement
						and input.UserInputType ~= Enum.UserInputType.Touch then return end

					local parentWidth = DragFrameFolder.AbsoluteSize.X
					if parentWidth <= 0 then return end

					local mousePos = UserInputService:GetMouseLocation()
					local folderPos = DragFrameFolder.AbsolutePosition
					local localMouseX = mousePos.X - folderPos.X

					local deltaPixels = localMouseX - dragStartMouseX
					local deltaScale = deltaPixels / parentWidth

					local newScale = ClampScale(dragStartScaleX + deltaScale)

					Val = ScaleToValue(newScale)

					Dragger.Parent.Label.Text = ClientDataStorage.AddComas(Val)

					Dragger.Position = UDim2.new(
						newScale, 0,
						Dragger.Parent.Position.Y.Scale,
						0
					)
				end)

				local connEnded = UserInputService.InputEnded:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1
						or input.UserInputType == Enum.UserInputType.Touch then
						Dragging = false
						Switch:InvokeServer(frm_btn.Name, {os.time(), nil, Val})
					end
				end)

				local connEnded2 = nil
				local powerInput = Dragger.Parent:FindFirstChild("Label")
				if powerInput then
					connEnded2 = powerInput.InputEnded:Connect(function()
						local inputText = Dragger.Parent.Label.Text
						local cleanText = inputText:gsub(",", "")
						local inputValue = tonumber(cleanText)

						if inputValue then
							UpdateSlider(inputValue)
						end
					end)
				end

				local function SetInitialPosition()
					local maxValue = GetMaxValue()
					local minValue
					if sliderName == "MuscleReveal" then
						minValue = LocalData.Data.Settings.ConcealPower or 0
					elseif sliderName == "SpeedReveal" then
						minValue = LocalData.Data.Settings.ConcealSpeed or GetMinSpeed()
					else
						minValue = 0
					end

					if minValue < GetMinValue() then minValue = GetMinValue() end
					if minValue > maxValue then minValue = maxValue end

					UpdateSlider(minValue)
				end

				task.wait(0.1)
				SetInitialPosition()

				table.insert(Settings.Connections, connInput)
				table.insert(Settings.Connections, ConnChanged)
				table.insert(Settings.Connections, connEnded)
				if connEnded2 then
					table.insert(Settings.Connections, connEnded2)
				end
			end
		end
	end

	CloseBtn.Activated:Connect(function()
		ClickSound:Play()
		SettingsFrame.Visible = false
	end)
end

function Settings:Stop()
	for _, conn in Settings.Connections do
		conn:Disconnect()
		conn = nil
	end
	Settings.Connections = {};
end

return Settings;