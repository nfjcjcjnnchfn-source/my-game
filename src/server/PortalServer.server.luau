local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local Config = require(RS:WaitForChild("PortalConfig"))
local PortalLogic = require(RS:WaitForChild("PortalLogic"))
local store = DataStoreService:GetDataStore("PortalData_v1")

local remotes = Instance.new("Folder"); remotes.Name = "PortalRemotes"; remotes.Parent = RS
local RequestUnlock        = Instance.new("RemoteEvent"); RequestUnlock.Name        = "RequestUnlock";        RequestUnlock.Parent        = remotes
local RequestTeleport      = Instance.new("RemoteEvent"); RequestTeleport.Name      = "RequestTeleport";      RequestTeleport.Parent      = remotes
local RequestWorldTeleport = Instance.new("RemoteEvent"); RequestWorldTeleport.Name = "RequestWorldTeleport"; RequestWorldTeleport.Parent = remotes
local SyncUnlocks          = Instance.new("RemoteEvent"); SyncUnlocks.Name          = "SyncUnlocks";          SyncUnlocks.Parent          = remotes

local dataCache = {}

local function findPortal(id) for _, p in ipairs(Config.Portals) do if p.id == id then return p end end end
local function findWorld(id) for _, w in ipairs(Config.Worlds or {}) do if w.id == id then return w end end end
local function getPreview(portal)
	local part = workspace:FindFirstChild(portal.guiPartName, true)
	return part and part:FindFirstChild(portal.previewName or Config.Defaults.previewName)
end
local function syncToClient(player)
	local d = dataCache[player]; if d then SyncUnlocks:FireClient(player, d.unlocked) end
end

-- Универсальный поиск цели: BasePart / Model / Folder
local function resolveTargetCFrame(name)
	local inst = workspace:FindFirstChild(name, true)
	if not inst then return nil end
	if inst:IsA("BasePart") then return inst.CFrame end
	if inst:IsA("Model") then
		if inst.PrimaryPart then return inst.PrimaryPart.CFrame end
		local ok, cf = pcall(function() return inst:GetPivot() end)
		if ok and cf then return cf end
	end
	local bp = inst:FindFirstChildWhichIsA("BasePart", true)
	if bp then return bp.CFrame end
	return nil
end

local function teleport(player, targetName)
	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return false end
	local cf = resolveTargetCFrame(targetName)
	if not cf then warn(("[Portals] Цель '%s' не найдена"):format(tostring(targetName))); return false end
	char:PivotTo(cf * CFrame.new(0, 3, 0))
	print(("[Portals] %s -> %s"):format(player.Name, targetName))
	return true
end

local function loadData(player)
	local ok, res = pcall(function() return store:GetAsync("u_" .. player.UserId) end)
	if ok and type(res) == "table" then
		dataCache[player] = { unlocked = res.unlocked or {} }
		print("[Portals] Данные загружены: " .. player.Name)
	else
		dataCache[player] = { unlocked = {} }
		if not ok then warn("[Portals] Ошибка загрузки: " .. tostring(res)) end
	end
end
local function saveData(player)
	local d = dataCache[player]; if not d then return end
	local ok, err = pcall(function() store:SetAsync("u_" .. player.UserId, { unlocked = d.unlocked }) end)
	if ok then print("[Portals] Сохранено: " .. player.Name) else warn("[Portals] Ошибка сохранения: " .. tostring(err)) end
end

Players.PlayerAdded:Connect(function(player) loadData(player); syncToClient(player) end)
Players.PlayerRemoving:Connect(function(player) saveData(player); dataCache[player] = nil end)
game:BindToClose(function() for _, p in ipairs(Players:GetPlayers()) do saveData(p) end end)

RequestUnlock.OnServerEvent:Connect(function(player, portalId)
	local portal = findPortal(portalId)
	if not portal or not portal.hasRequirements then return end
	local d = dataCache[player]; if not d or d.unlocked[portalId] then return end
	local met, report = PortalLogic.meets(player, getPreview(portal), Config.StatsFolderName)
	print(report)
	if met then
		d.unlocked[portalId] = true; saveData(player); syncToClient(player)
		print(("[Portals] %s разблокировал '%s'"):format(player.Name, portalId))
	end
end)

RequestTeleport.OnServerEvent:Connect(function(player, portalId)
	local portal = findPortal(portalId); if not portal then return end
	local d = dataCache[player]; if not d then return end
	local allowed = (not portal.hasRequirements) or d.unlocked[portalId]
	if not allowed then
		if select(1, PortalLogic.meets(player, getPreview(portal), Config.StatsFolderName)) then
			d.unlocked[portalId] = true; allowed = true
		end
	end
	if not allowed then warn(("[Portals] %s ТП без прав (%s)"):format(player.Name, portalId)); return end
	teleport(player, portal.targetName)
end)

RequestWorldTeleport.OnServerEvent:Connect(function(player, worldId)
	local w = findWorld(worldId); if not w then return end
	local d = dataCache[player]; if not d then return end
	local allowed = (w.unlock == nil) or d.unlocked[w.unlock]
	if not allowed then warn(("[Portals] %s ТП в '%s' без прав"):format(player.Name, tostring(worldId))); return end
	teleport(player, w.targetName)
end)

print("[Portals] Сервер запущен. Порталов: " .. #Config.Portals)