 local Players = game:GetService("Players")

local Loader = {};

local LocalPlayer = Players.LocalPlayer

local Modules = script.Parent:WaitForChild("Modules")

function Loader.Init()
	if LocalPlayer.Character then
		for _, mdl in Modules:GetChildren() do
			if mdl:IsA("ModuleScript") then
				task.spawn(function()
					pcall(function()
						require(mdl):Init()
					end)
				end)
			end
		end
	end
	LocalPlayer.CharacterAdded:Connect(function()
		for _, mdl in Modules:GetChildren() do
			if mdl:IsA("ModuleScript") then
				task.spawn(function()
					pcall(function()
						require(mdl):Stop()
						require(mdl):Init()
					end)
				end)
			end
		end
	end)
end



return Loader