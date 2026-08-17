local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Public = Shared:WaitForChild("Public")

local BigNumbers = require(Public:WaitForChild("BigNumbers"))

local ADMINS = {
	[10415314234] = true,
}

local COMMAND = "!vt"
local EVENTS_FOLDER = "Events"
local FOLDER_NAME = "Admin"
local OPEN_REMOTE = "Open"
local APPLY_REMOTE = "Apply"

local COIN_ATTRIBUTE = "AdminCoinMultiplier"
local MUSCLE_ATTRIBUTE = "AdminMuscleMultiplier"

local MIN_INTERVAL = 0.25
local MAX_MULTIPLIER = 1e30

local AdminPanel = {}

AdminPanel.Started = false
AdminPanel.CoinAttribute = COIN_ATTRIBUTE
AdminPanel.MuscleAttribute = MUSCLE_ATTRIBUTE

local LastRequest = {}

local function EnsureFolder(parent: Instance, name: string): Folder
	local folder = parent:FindFirstChild(name)

	if folder and folder:IsA("Folder") then
		return folder
	end

	if folder then
		folder:Destroy()
	end

	folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent

	return folder
end

local function EnsureRemote(parent: Instance, name: string, className: string)
	local remote = parent:FindFirstChild(name)

	if remote and remote.ClassName == className then
		return remote
	end

	if remote then
		remote:Destroy()
	end

	remote = Instance.new(className)
	remote.Name = name
	remote.Parent = parent

	return remote
end

function AdminPanel.IsAdmin(plr: Player?): boolean
	if not plr then
		return false
	end
	return ADMINS[plr.UserId] == true
end

function AdminPanel.GetMultiplier(plr: Player?, kind: string): number
	if not plr then
		return 1
	end

	local attribute = kind == "Coin" and COIN_ATTRIBUTE or MUSCLE_ATTRIBUTE
	local value = tonumber(plr:GetAttribute(attribute))

	if not value or value <= 0 then
		return 1
	end

	return value
end

function AdminPanel:Init()
	if self.Started then
		return
	end
	self.Started = true

	local events = EnsureFolder(ReplicatedStorage, EVENTS_FOLDER)
	local folder = EnsureFolder(events, FOLDER_NAME)
	local openRemote = EnsureRemote(folder, OPEN_REMOTE, "RemoteEvent")
	local applyRemote = EnsureRemote(folder, APPLY_REMOTE, "RemoteFunction")

	applyRemote.OnServerInvoke = function(plr: Player, kind: any, text: any)
		if not AdminPanel.IsAdmin(plr) then
			return false
		end

		if kind ~= "Coin" and kind ~= "Muscle" then
			return false
		end

		local now = os.clock()
		local last = LastRequest[plr.UserId]

		if last and (now - last) < MIN_INTERVAL then
			return false
		end
		LastRequest[plr.UserId] = now

		local value = BigNumbers.Parse(text)
		if not value then
			return false
		end

		value = math.clamp(value, 1, MAX_MULTIPLIER)
		plr:SetAttribute(kind == "Coin" and COIN_ATTRIBUTE or MUSCLE_ATTRIBUTE, value)

		return value
	end

	local function Bind(plr: Player)
		if not AdminPanel.IsAdmin(plr) then
			return
		end

		plr.Chatted:Connect(function(message)
			if type(message) ~= "string" then
				return
			end

			local clean = message:gsub("%s", "")
			if clean:lower() ~= COMMAND then
				return
			end

			openRemote:FireClient(plr)
		end)
	end

	for _, plr in Players:GetPlayers() do
		Bind(plr)
	end

	Players.PlayerAdded:Connect(Bind)

	Players.PlayerRemoving:Connect(function(plr)
		LastRequest[plr.UserId] = nil
	end)
end

return AdminPanel