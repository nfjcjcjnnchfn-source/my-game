local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local BoostsFrame = {};
local Conns = {};
local LoadedBoosts = {};

local LocalPlayer = Players.LocalPlayer
local mouse = LocalPlayer:GetMouse()

local ClientModuleStorage = ReplicatedStorage:WaitForChild("ClientModuleStorage")
local Events = ReplicatedStorage:WaitForChild("Events")
local BoostsEvents = Events:WaitForChild("Boosts")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")
local Misc = Public:WaitForChild("Misc")

local ClientDataStorage = require(ClientModuleStorage:WaitForChild("ClientDataStorage_Module"))
local BoostsDescs = require(Misc:WaitForChild("BoostsDescs"))

function BoostsFrame:Init()
	local MainGui = LocalPlayer.PlayerGui:WaitForChild("Main_Gui")
	local BoostsFrame = MainGui:WaitForChild("Boosts")
	local boostinfoframe = MainGui:WaitForChild("BoostsHoverImage")

	local CurrentActivedBoosts = BoostsEvents:WaitForChild("Get"):InvokeServer()

	local function LoadBoostAndUpdateIt(boost_data, TableId)
		task.spawn(function()
			LoadedBoosts[boost_data.BoostType] = boost_data.EndTime
			while LoadedBoosts[boost_data.BoostType] and BoostsFrame:FindFirstChild(boost_data.BoostType) do
				BoostsFrame:FindFirstChild(boost_data.BoostType).Visible = true
				if BoostsFrame:FindFirstChild(boost_data.BoostType):FindFirstChild("Time") then
					BoostsFrame:FindFirstChild(boost_data.BoostType):FindFirstChild("Status").Text = ClientDataStorage.FormatTime(LoadedBoosts[boost_data.BoostType])
				end
				if BoostsFrame:FindFirstChild(boost_data.BoostType):FindFirstChild("Boost") then
					BoostsFrame:FindFirstChild(boost_data.BoostType):FindFirstChild("Boost").Text = "+" .. tostring((CurrentActivedBoosts[TableId].Boost or 0)) .. "%"
				end
				if LoadedBoosts[boost_data.BoostType] >= 0 then
					LoadedBoosts[boost_data.BoostType] -= 1
					if LoadedBoosts[boost_data.BoostType] == 0 then
						LoadedBoosts[boost_data.BoostType] = nil
						BoostsFrame:FindFirstChild(boost_data.BoostType).Visible = false
					end
				end
				task.wait(1)
			end
		end)
	end

	if type(CurrentActivedBoosts) == "table" and #CurrentActivedBoosts > 0 then
		for Id, boost in CurrentActivedBoosts do
			LoadBoostAndUpdateIt(boost, Id)
		end
	end

	local AcceptConn
	AcceptConn = BoostsEvents:WaitForChild("Post").OnClientEvent:Connect(function(data)
		if data then
			for id, boost_data in CurrentActivedBoosts do
				if boost_data.BoostType == data.BoostType then
					CurrentActivedBoosts[id] = data
					LoadedBoosts[boost_data.BoostType] = boost_data.EndTime
					return
				end
			end
			local id = table.insert(CurrentActivedBoosts, data)
			for Id, BoostData in CurrentActivedBoosts do
				if BoostData.BoostType == data.BoostType then
					id = Id
					break
				end
			end
			LoadBoostAndUpdateIt(data, id)
		end
	end)

	for key, val in BoostsDescs do
		local boost = BoostsFrame:FindFirstChild(key)
		if not boost then
			return
		end
		local enterconn
		local leaveconn
		enterconn = boost.MouseEnter:Connect(function()
			boostinfoframe.Visible = true
			boostinfoframe.Time.TextLabel.Text = ClientDataStorage.FormatV2Time(LoadedBoosts[key])
			boostinfoframe.Core.TextLabel.Text = val
			while boostinfoframe.Visible and boostinfoframe.Time.TextLabel == ClientDataStorage.FormatV2Time(LoadedBoosts[key]) do
				task.wait(1)
				boostinfoframe.Time.TextLabel = ClientDataStorage.FormatV2Time(LoadedBoosts[key])
			end
		end)
		leaveconn = boost.MouseLeave:Connect(function()
			boostinfoframe.Visible = false
		end)
		table.insert(Conns, enterconn)
		table.insert(Conns, leaveconn)
	end

	local runserviceconn
	runserviceconn = RunService.Heartbeat:Connect(function()
		local end_x = mouse.X - 100
		local end_y = mouse.Y - 215
		if end_x < 10 then
			end_x = 10
		end
		boostinfoframe.Position = UDim2.new(0, end_x, 0, end_y)
	end)

	table.insert(Conns, AcceptConn)
	table.insert(Conns, runserviceconn)
end

function BoostsFrame:Stop()
	if #Conns > 0 then
		for _, conn in Conns do
			conn:Disconnect()
		end
		Conns = {};
	end
end

return BoostsFrame;