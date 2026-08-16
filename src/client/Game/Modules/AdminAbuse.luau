local AdminAbuse = {};
AdminAbuse.Inited = false

function AdminAbuse:Init()
	if AdminAbuse.Inited then
		return
	end

	local AdminAbuseFolder
	for _, child in script.Parent:GetChildren() do
		if child.Name == "AdminAbuse" and child:IsA("Folder") then
			AdminAbuseFolder = child
			break
		end
	end

	if not AdminAbuseFolder then
		AdminAbuse.Inited = true
		return
	end

	for _, mdl in AdminAbuseFolder:GetChildren() do
		if mdl:IsA("ModuleScript") then
			task.spawn(function()
				local ok, result = pcall(require, mdl)
				if ok and type(result) == "table" and type(result.Init) == "function" then
					pcall(function()
						result:Init()
					end)
				end
			end)
		end
	end
	AdminAbuse.Inited = true
end

function AdminAbuse:Stop()
	return nil
end

return AdminAbuse;