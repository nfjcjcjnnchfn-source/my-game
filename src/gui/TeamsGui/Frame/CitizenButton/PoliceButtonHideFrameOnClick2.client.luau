local player = game.Players.LocalPlayer
local button = script.Parent
local frame = button.Parent

-- Helper function to hide frame and set attribute
local function hideFrame()
	frame.Visible = false
	player:SetAttribute("UpdateFrameClosed", true)
end

-- Button click event
button.MouseButton1Click:Connect(function()
	hideFrame()
end)

-- Hide frame on character respawn if already closed
local function checkFrameClosed()
	if player:GetAttribute("UpdateFrameClosed") then
		frame.Visible = false
	end
end

player.CharacterAdded:Connect(function()
	checkFrameClosed()
end)

-- Initial check in case player already closed it before respawn
checkFrameClosed()