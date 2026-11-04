local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local template = ServerStorage:WaitForChild("MainG"):WaitForChild("Flag")

local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
end

local flagUpdate = remotes:FindFirstChild("FlagUpdate")
if not flagUpdate then
	flagUpdate = Instance.new("RemoteEvent")
	flagUpdate.Name = "FlagUpdate"
	flagUpdate.Parent = remotes
end

local selectedFlags = {}

local function getImageLabel(billboard)
	return billboard:FindFirstChildWhichIsA("ImageLabel", true)
end

local function setupCharacter(player, character)
	local head = character:WaitForChild("Head", 10)
	if not head then
		return
	end
	local existing = head:FindFirstChild("Flag")
	if existing then
		existing:Destroy()
	end
	local billboard = template:Clone()
	billboard.Name = "Flag"
	billboard.Parent = head
	local imageLabel = getImageLabel(billboard)
	if imageLabel and selectedFlags[player] then
		imageLabel.Image = selectedFlags[player]
	end
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)
	if player.Character then
		setupCharacter(player, player.Character)
	end
end

flagUpdate.OnServerEvent:Connect(function(player, image)
	if typeof(image) ~= "string" or image == "" then
		return
	end
	selectedFlags[player] = image
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local billboard = head and head:FindFirstChild("Flag")
	if billboard then
		local imageLabel = getImageLabel(billboard)
		if imageLabel then
			imageLabel.Image = image
		end
	end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player)
	selectedFlags[player] = nil
end)