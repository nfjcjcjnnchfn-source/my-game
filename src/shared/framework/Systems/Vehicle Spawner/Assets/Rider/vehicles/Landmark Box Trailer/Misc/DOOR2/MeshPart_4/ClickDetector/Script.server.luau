wait(0.1)

local MarketplaceService = game:GetService("MarketplaceService")
local GAMEPASS_ID = 1350929395 -- 🔁 Replace with your actual Gamepass ID

local m = script.Parent.Parent.Parent.SS.Motor

script.Parent.MouseClick:Connect(function(p)
	local success, ownsPass = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(p.UserId, GAMEPASS_ID)
	end)

	if success and ownsPass then
		if m.DesiredAngle == 0 then
			m.DesiredAngle = 1.8
			script.Parent.Parent.DoorOpen:Play()
		elseif m.DesiredAngle < 1.8 then
			m.DesiredAngle = 0
			while m.CurrentAngle > 0 do wait() end
			script.Parent.Parent.DoorClose:Play()
		end
	end
end)
