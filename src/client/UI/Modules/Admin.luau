local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")

local Admin = {};

local GUI_NAME = "Main_Gui"
local ROOT_FRAME = "Admin_Frame"
local PANEL_FRAME = "Panel"
local MAIN_FRAME = "Main"
local COIN_BOX = "Coin"
local MUSCLE_BOX = "Muscle"
local COIN_HOLDER = "ReedemC"
local MUSCLE_HOLDER = "ReedemM"
local BUTTON_NAME = "Reedem"
local CLOSE_BUTTON = "Close"
local SOUND_FOLDER = "LocalSoundStorage"
local CLICK_SOUND = "Click_Sound"
local ERROR_SOUND = "Error_Sound"
local EVENTS_FOLDER = "Events"
local REMOTE_FOLDER = "Admin"
local OPEN_REMOTE = "Open"
local APPLY_REMOTE = "Apply"
local STEP_TIMEOUT = 15
local RETRY_DELAY = 1
local MAX_RETRIES = 5
local CLICK_COOLDOWN = 0.3

local Player = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")
local BigNumbers = require(Public:WaitForChild("BigNumbers"))

local State = {
	Connections = {},
	Root = nil,
	ApplyRemote = nil,
	LastClick = 0,
	Running = false,
};

local function Track(connection: RBXScriptConnection?)
	if connection then
		table.insert(State.Connections, connection)
	end
end

local function Step(parent: Instance?, name: string): Instance?
	if not parent then return nil end
	return parent:WaitForChild(name, STEP_TIMEOUT)
end

local function PlayLocal(name: string)
	local folder = SoundService:FindFirstChild(SOUND_FOLDER)
	local sound = folder and folder:FindFirstChild(name)
	if sound and sound:IsA("Sound") then
		sound:Play()
	end
end

local function Trim(text: string?): string
	if type(text) ~= "string" then
		return ""
	end
	local trimmed = string.gsub(text, "%s", "")
	return trimmed
end

local function ResolveRoot(): Frame?
	local playerGui = Player:WaitForChild("PlayerGui", STEP_TIMEOUT)
	local gui = Step(playerGui, GUI_NAME)
	local root = Step(gui, ROOT_FRAME)
	if root and root:IsA("GuiObject") then
		return root
	end
	return nil
end

local function ResolveMain(root: Instance): Instance?
	local panel = Step(root, PANEL_FRAME)
	return Step(panel, MAIN_FRAME)
end

local function ResolveButton(main: Instance, holderName: string): TextButton?
	local holder = Step(main, holderName)
	local inner = Step(holder, MAIN_FRAME)
	local button = Step(inner, BUTTON_NAME)
	if button and button:IsA("TextButton") then
		return button
	end
	return nil
end

local function ResolveBox(main: Instance, boxName: string): TextBox?
	local box = Step(main, boxName)
	if box and box:IsA("TextBox") then
		return box
	end
	return nil
end

local function GetRemotes()
	local events = ReplicatedStorage:WaitForChild(EVENTS_FOLDER, STEP_TIMEOUT)
	local folder = events and events:WaitForChild(REMOTE_FOLDER, STEP_TIMEOUT)
	if not folder then
		return nil, nil
	end

	local openRemote = folder:WaitForChild(OPEN_REMOTE, STEP_TIMEOUT)
	local applyRemote = folder:WaitForChild(APPLY_REMOTE, STEP_TIMEOUT)

	if openRemote and not openRemote:IsA("RemoteEvent") then
		openRemote = nil
	end
	if applyRemote and not applyRemote:IsA("RemoteFunction") then
		applyRemote = nil
	end

	return openRemote, applyRemote
end

local function Redeem(kind: string, box: TextBox)
	local now = os.clock()
	if now - State.LastClick < CLICK_COOLDOWN then
		return
	end
	State.LastClick = now

	PlayLocal(CLICK_SOUND)

	local raw = box.Text
	if Trim(raw) == "" then
		PlayLocal(ERROR_SOUND)
		return
	end

	local parsed = BigNumbers.Parse(raw)
	if not parsed then
		PlayLocal(ERROR_SOUND)
		return
	end

	local remote = State.ApplyRemote
	if not remote then
		PlayLocal(ERROR_SOUND)
		return
	end

	local ok, result = pcall(function()
		return remote:InvokeServer(kind, raw)
	end)

	if not ok or type(result) ~= "number" then
		PlayLocal(ERROR_SOUND)
		return
	end

	box.Text = BigNumbers.Format(result)
end

local function ConnectClose(root: Instance)
	local button = root:WaitForChild(CLOSE_BUTTON, STEP_TIMEOUT)
	if not button or not button:IsA("GuiButton") then
		return
	end

	Track(button.Activated:Connect(function()
		PlayLocal(CLICK_SOUND)
		if State.Root then
			State.Root.Visible = false
		end
	end))
end

local function ConnectPanel()
	for attempt = 1, MAX_RETRIES do
		if not State.Running then
			return
		end

		local root = State.Root or ResolveRoot()
		if root then
			State.Root = root

			local main = ResolveMain(root)
			if main then
				local coinBox = ResolveBox(main, COIN_BOX)
				local muscleBox = ResolveBox(main, MUSCLE_BOX)
				local coinButton = ResolveButton(main, COIN_HOLDER)
				local muscleButton = ResolveButton(main, MUSCLE_HOLDER)

				if coinBox and muscleBox and coinButton and muscleButton then
					Track(coinButton.Activated:Connect(function()
						Redeem(COIN_BOX, coinBox)
					end))

					Track(muscleButton.Activated:Connect(function()
						Redeem(MUSCLE_BOX, muscleBox)
					end))

					ConnectClose(root)
					return
				end
			end
		end

		task.wait(RETRY_DELAY)
	end
end

local function ConnectOpen()
	local openRemote, applyRemote = GetRemotes()
	State.ApplyRemote = applyRemote

	if not openRemote then
		return
	end

	Track(openRemote.OnClientEvent:Connect(function()
		local root = State.Root or ResolveRoot()
		if not root then
			return
		end
		State.Root = root
		root.Visible = not root.Visible
	end))
end

function Admin:Init()
	if State.Running then
		return
	end
	State.Running = true

	local root = ResolveRoot()
	if root then
		State.Root = root
		root.Visible = false
	end

	task.spawn(ConnectOpen)
	task.spawn(ConnectPanel)
end

function Admin:Stop()
	State.Running = false

	for _, connection in State.Connections do
		if connection.Connected then
			connection:Disconnect()
		end
	end

	State.Connections = {};
	State.Root = nil
	State.ApplyRemote = nil
	State.LastClick = 0
end

return Admin;