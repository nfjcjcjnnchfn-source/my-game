local roblox = require("@lune/roblox")
local fs = require("@lune/fs")

-- Папки, где все .rbxm распаковываются в скрипты, а сами .rbxm удаляются:
--   src/gui             -> StarterGui
--   src/replicatedFirst -> ReplicatedFirst
--   src/shared          -> ReplicatedStorage
-- ВНИМАНИЕ: сохраняются только скрипты и иерархия имён.
-- Свойства визуальных объектов (Frame, TextButton, ImageLabel и т.д.) теряются.
local SCAN_DIRS = {
	"src/gui",
	"src/replicatedFirst",
	"src/shared",
}

local function ext(inst)
	if inst.ClassName == "Script" then return "server"
	elseif inst.ClassName == "LocalScript" then return "client"
	else return nil end
end

-- Заменяем запрещённые в Windows символы (< > : " / \ | ? *) и управляющие,
-- а также хвостовые точки и пробелы, чтобы fs не падал на os error 123.
local function sanitize(name)
	local s = name:gsub('[<>:"/\\|?*%c]', "_")
	s = s:gsub("[ .]+$", "")
	if s == "" then s = "_" end
	return s
end

-- Гарантируем уникальное имя в пределах одной папки (регистр Windows не важен),
-- чтобы два одинаково названных объекта не затёрли друг друга.
local function uniqueName(name, used)
	local candidate = name
	local i = 2
	while used[candidate:lower()] do
		candidate = name .. "_" .. i
		i += 1
	end
	used[candidate:lower()] = true
	return candidate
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
			local used = {}
			for _, c in children do
				local nm = uniqueName(sanitize(c.Name), used)
				write(c, path .. "/" .. nm)
			end
		end
	else
		fs.writeDir(path)
		local used = {}
		for _, c in children do
			local nm = uniqueName(sanitize(c.Name), used)
			write(c, path .. "/" .. nm)
		end
	end
end

-- Рекурсивно собираем все .rbxm внутри папки
local function collectRbxm(dir, out)
	if not fs.isDir(dir) then return end
	for _, name in fs.readDir(dir) do
		local full = dir .. "/" .. name
		if fs.isDir(full) then
			collectRbxm(full, out)
		elseif name:sub(-5) == ".rbxm" then
			table.insert(out, full)
		end
	end
end

local function unpackFile(filePath)
	local roots = roblox.deserializeModel(fs.readFile(filePath))
	local base = filePath:sub(1, #filePath - 5) -- убираем ".rbxm"

	if #roots == 1 then
		write(roots[1], base)
	else
		fs.writeDir(base)
		local used = {}
		for _, root in roots do
			local nm = uniqueName(sanitize(root.Name), used)
			write(root, base .. "/" .. nm)
		end
	end

	fs.removeFile(filePath)
	print("Распаковано: " .. filePath .. " -> " .. base)
end

local total = 0
for _, dir in SCAN_DIRS do
	local files = {}
	collectRbxm(dir, files)
	for _, filePath in files do
		unpackFile(filePath)
		total += 1
	end
end

print("Готово. Распаковано файлов: " .. total)
