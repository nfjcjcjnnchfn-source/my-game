local ServerScriptService = game:GetService("ServerScriptService")

local Core = ServerScriptService:WaitForChild("Core")

local ModuleLoader = require(Core:WaitForChild("ModuleLoader"))

ModuleLoader.Init()