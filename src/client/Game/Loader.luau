local Players = game:GetService("Players")

local Loader = {}

local LocalPlayer = Players.LocalPlayer
local Modules = script.Parent:WaitForChild("Modules")

local Booted = false
local Registry = {}
local SpawnBond = nil

local function build()
	table.clear(Registry)

	for _, mdl in Modules:GetChildren() do
		if mdl:IsA("ModuleScript") then
			local ok, api = pcall(require, mdl)
			if ok and type(api) == "table" then
				Registry[#Registry + 1] = api
			end
		end
	end
end

local function boot(api)
	if type(api.Init) ~= "function" then
		return
	end
	task.spawn(function()
		pcall(function()
			api:Init()
		end)
	end)
end

local function respawn(api, char)
	task.spawn(function()
		if type(api.OnCharacterAdded) == "function" then
			pcall(function()
				api:OnCharacterAdded(char)
			end)
			return
		end

		if api.RestartOnSpawn == false then
			return
		end

		pcall(function()
			if type(api.Stop) == "function" then
				api:Stop()
			end
			if type(api.Init) == "function" then
				api:Init()
			end
		end)
	end)
end

function Loader.Init()
	if Booted then
		return
	end
	Booted = true

	build()

	for _, api in Registry do
		boot(api)
	end

	if SpawnBond then
		SpawnBond:Disconnect()
	end

	SpawnBond = LocalPlayer.CharacterAdded:Connect(function(char)
		for _, api in Registry do
			respawn(api, char)
		end
	end)
end

function Loader.Stop()
	if SpawnBond then
		SpawnBond:Disconnect()
		SpawnBond = nil
	end

	for _, api in Registry do
		if type(api.Stop) == "function" then
			task.spawn(function()
				pcall(function()
					api:Stop()
				end)
			end)
		end
	end

	table.clear(Registry)
	Booted = false
end

return Loader