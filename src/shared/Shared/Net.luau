local runService = game:GetService("RunService")

local net = {}

local isServer = runService:IsServer()
local container: Instance? = nil

net.names = table.freeze({
	aimUpdate = "AimUpdate",
	fire = "Fire",
	shotEffect = "ShotEffect",
})

local function getContainer(): Instance
	if container then
		return container
	end

	local parent = script.Parent :: Instance
	local found = parent:FindFirstChild("Remotes")
	if not found then
		if isServer then
			local folder = Instance.new("Folder")
			folder.Name = "Remotes"
			folder.Parent = parent
			found = folder
		else
			found = parent:WaitForChild("Remotes")
		end
	end

	container = found
	return found :: Instance
end

local function getRemote(className: string, name: string): Instance
	local parent = getContainer()
	local remote = parent:FindFirstChild(name)
	if remote then
		return remote
	end

	if isServer then
		local created = Instance.new(className)
		created.Name = name
		created.Parent = parent
		return created
	end

	return parent:WaitForChild(name)
end

function net.remoteEvent(name: string): RemoteEvent
	return getRemote("RemoteEvent", name) :: RemoteEvent
end

function net.unreliableEvent(name: string): UnreliableRemoteEvent
	return getRemote("UnreliableRemoteEvent", name) :: UnreliableRemoteEvent
end

return table.freeze(net)