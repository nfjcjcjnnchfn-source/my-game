local ServerScriptService = game:GetService("ServerScriptService")

local tbs = {};

local Game = ServerScriptService:WaitForChild("Game")
local Services = ServerScriptService:WaitForChild("Services")

local LoadMiscModules = require(script:WaitForChild("LoadMiscModules"))

function tbs.Init()
	for _, mdl in Game:GetChildren() do
		if mdl:IsA("ModuleScript") and not mdl:GetAttribute("DisabledLoad") then
			task.spawn(function()
				pcall(function()
					local mdl = require(mdl)
					mdl:Init()
				end)
			end)
		end
	end
	for _, service in Services:GetChildren() do
		if service:IsA("ModuleScript") then
			if service:GetAttribute("auto_loads") then
				task.spawn(function()
					local scsc, resar = pcall(function()
						local mdl = require(service)
						mdl:Init()
					end)
				end)
			end
		end
	end
	
	LoadMiscModules()
end

return tbs;