local roblox = require("@lune/roblox")
local fs = require("@lune/fs")

local INPUT = "src/client/Game/Modules.rbxm"
local OUTPUT = "src/client/Game/Modules"

local function ext(inst)
	if inst.ClassName == "Script" then return "server"
	elseif inst.ClassName == "LocalScript" then return "client"
	else return nil end
end

local function write(inst, path)
	local children = inst:GetChildren()
	if inst:IsA("LuaSourceContainer") then
		local e = ext(inst)
		if #children == 0 then
			local file = e and (path .. "." .. e .. ".luau") or (path .. ".luau")
			fs.writeFile(file, inst.Source)
		else
			fs.writeDir(path)
			local initName = e and ("init." .. e .. ".luau") or "init.luau"
			fs.writeFile(path .. "/" .. initName, inst.Source)
			for _, c in children do write(c, path .. "/" .. c.Name) end
		end
	else
		fs.writeDir(path)
		for _, c in children do write(c, path .. "/" .. c.Name) end
	end
end

local roots = roblox.deserializeModel(fs.readFile(INPUT))
local modules = roots[1]
fs.writeDir(OUTPUT)
for _, child in modules:GetChildren() do
	write(child, OUTPUT .. "/" .. child.Name)
end

print("Готово: распаковано в " .. OUTPUT)