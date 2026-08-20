local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Network = ReplicatedStorage:WaitForChild("Network")

local EquipAccessory = Network:WaitForChild("EquipAccessory")

-- 🔁 Rimuove accessori che hanno AttachmentName in comune
local function removeConflictingAccessories(character, newAccessory)
	if not character or not newAccessory then return end

	-- Otteniamo tutti gli Attachment dell'accessorio nuovo
	local newAttachmentNames = {}
	for _, desc in newAccessory:GetDescendants() do
		if desc:IsA("Attachment") then
			newAttachmentNames[desc.Name] = true
		end
	end

	-- Rimuove accessori con stesso Attachment o con HairAttachment
	for _, existingAccessory in pairs(character:GetChildren()) do
		if existingAccessory:IsA("Accessory") then
			local handle = existingAccessory:FindFirstChild("Handle")
			if handle then
				for _, att in pairs(handle:GetChildren()) do
					if att:IsA("Attachment") then
						if newAttachmentNames[att.Name] or att.Name == "HairAttachment" then
							existingAccessory:Destroy()
							break
						end
					end
				end
			end
		end
	end
end

-- 🔧 Equipaggiamento accessorio
EquipAccessory.OnServerEvent:Connect(function(player, accessoryName, category)
	local character = player.Character
	if not character then return end

	local accessoryFolder = Network:WaitForChild("Storage"):FindFirstChild(category)
	if not accessoryFolder then return end

	local accessory = accessoryFolder:FindFirstChild(accessoryName)
	if not accessory then return end

	local clone = accessory:Clone()

	-- 🧹 Rimuovi quelli in conflitto
	removeConflictingAccessories(character, clone)

	-- 🪛 Equipaggia
	clone.Parent = character
end)
