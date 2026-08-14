local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

local TopBar = {};
TopBar.loaded = false;

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Client = Shared:WaitForChild("Client")

local Icon = require(Client:WaitForChild("Icon"))
local LocalPlayer = Players.LocalPlayer

function TopBar:IsVIPOwner()
	local placeId = game.PlaceId
	local success, result = pcall(function()
		return TeleportService:GetReservedServer(placeId)
	end)

	if not success or not result then
		return false
	end

	local vipData = result
	if vipData and vipData.OwnerId then
		return vipData.OwnerId == LocalPlayer.UserId
	end

	return false
end

function TopBar:Init()
	if TopBar.loaded or (LocalPlayer.PlayerGui:FindFirstChild("TopbarStandard") 
		and LocalPlayer.PlayerGui:FindFirstChild("TopbarStandard"):FindFirstChild("Holders")
		and LocalPlayer.PlayerGui:FindFirstChild("TopbarStandard"):FindFirstChild("Holders"):FindFirstChild("Left")
		and LocalPlayer.PlayerGui:FindFirstChild("TopbarStandard"):FindFirstChild("Holders"):FindFirstChild("Left"):FindFirstChild("Discord")) then
		return
	end
	if TopBar:IsVIPOwner() then
		local vipIcon = Icon.new()
			:setName("TopBarPlus")
			:setLabel("")
			:setImage(11860859170, "Deselected")
			:setImage(11860859170, "Selected")

		vipIcon:bindEvent("selected", function(icon)
			
		end)

		vipIcon:bindEvent("deselected", function(icon)

		end)

		TopBar.CurrentBars[1] = vipIcon;
	end
	
	local ic = Icon.new()
		:setName("Discord")
		:setLabel("Discord")
		:setImage(16086868244, "Deselected")
		:setImage(16086868447, "Selected")

	ic:bindEvent("selected", function(icon)
		LocalPlayer.PlayerGui:WaitForChild("Discord").Enabled = true
	end)

	ic:bindEvent("deselected", function(icon)
		LocalPlayer.PlayerGui:WaitForChild("Discord").Enabled = false
	end)

	TopBar.loaded = true
end

function TopBar:Stop()
	TopBar.loaded = false
	return
end

return TopBar;