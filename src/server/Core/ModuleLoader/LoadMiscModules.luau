local ServerScriptService = game:GetService("ServerScriptService")

return function ()
	local Misc = ServerScriptService:WaitForChild("Misc")
	for _, module_itm in Misc:GetChildren() do
		if module_itm:IsA("ModuleScript") then
			if module_itm:GetAttribute("AL") then
				task.spawn(function()
					pcall(function()
						require(module_itm):Init()
					end)
				end)
			end
		end
	end
end