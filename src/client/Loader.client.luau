local Players = game:GetService("Players")

local LocalPlayer = Players.LocalPlayer
local PlayerScripts = LocalPlayer.PlayerScripts

for _, itm in PlayerScripts:GetChildren() do
	if itm:IsA("Folder") then
		for _, it in itm:GetChildren() do
			if it:IsA("ModuleScript") then
				task.spawn(function()
					pcall(function()
						require(it).Init()
					end)
				end)
			end
		end
	end
end