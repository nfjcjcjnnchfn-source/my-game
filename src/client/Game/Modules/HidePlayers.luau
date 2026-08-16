local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local HDP = {};
HDP.Hided = false;
HDP.Cache = {};
HDP.Connections = {};

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")
local Events = ReplicatedStorage:WaitForChild("Events")
local SettingsEvents = Events:WaitForChild("Settings")
local HideRem = SettingsEvents:WaitForChild("HDRM")

local LocalData = require(Client:WaitForChild("LocalData"))

if not LocalData.IsLoaded then
	repeat 
		task.wait(.1)
	until LocalData.IsLoaded
end

local function HideAll()
	HDP.Hided = true
	for _, plr in Players:GetPlayers() do
		if plr ~= Players.LocalPlayer then
			local char = plr.Character
			if char and char:FindFirstChildOfClass("Humanoid") then
				local cach_table = {};
				local unkowns = 0;
				for _, dest in char:GetChildren() do
					if dest:IsA("BasePart") or dest:IsA("Decal") then
						cach_table[dest.Name] = dest.Transparency
						dest.Transparency = 1
					elseif dest:IsA("Accessory") or dest:IsA("Model") then
						local accessory_data = {};
						for _, itm in dest:GetChildren() do
							if itm:IsA("BasePart") or itm:IsA("Decal") then
								accessory_data[itm.Name] = itm.Transparency
								itm.Transparency = 1
							end
						end
						local id_ = dest.Name
						if cach_table[id_] then
							for i = 1, 100 do
								unkowns += 1
								id_ = tostring(unkowns)
								if not cach_table[id_] then
									break
								end
							end
						end
						dest:SetAttribute("ID", id_)
						cach_table[id_] = accessory_data
					end
				end
				HDP.Cache[plr.UserId] = cach_table
			end
		end
	end
end

local function ShowAll()
	HDP.Hided = false
	for userId, cache in pairs(HDP.Cache) do
		local plr = Players:GetPlayerByUserId(userId)
		if plr then
			local char = plr.Character
			if char then
				for id, data in pairs(cache) do
					local found = false
					for _, dest in char:GetChildren() do
						if dest:IsA("BasePart") or dest:IsA("Decal") then
							if dest.Name == id then
								dest.Transparency = data
								found = true
								break
							end
						elseif dest:IsA("Accessory") or dest:IsA("Model") then
							if dest:GetAttribute("ID") == id then
								for itmName, transparency in pairs(data) do
									local itm = dest:FindFirstChild(itmName)
									if itm and (itm:IsA("BasePart") or itm:IsA("Decal")) then
										itm.Transparency = transparency
									end
								end
								found = true
								break
							end
						end
					end
					if not found then
						for _, dest in char:GetChildren() do
							if dest:IsA("BasePart") or dest:IsA("Decal") then
								if dest.Name == id then
									dest.Transparency = data
									break
								end
							end
						end
					end
				end
			end
		end
	end
	HDP.Cache = {}
end

function HDP:Init()
	if LocalData.Data.Settings.HidePlayer then
		if HDP.Hided then
			ShowAll()
			HideAll()
		else
			HideAll()
		end
	end
	local conn
	conn = HideRem.OnClientEvent:Connect(function(val)
		if val then
			HideAll()
		else
			ShowAll()
		end
	end)
	table.insert(HDP.Connections, conn)
end

function HDP:Stop()
	for _, conn in HDP.Connections do
		conn:Disconnect()
	end
	ShowAll()
	HDP.Connections = {}
end

return HDP;