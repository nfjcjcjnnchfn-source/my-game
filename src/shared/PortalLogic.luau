local NumberSuffix = require(script.Parent:WaitForChild("NumberSuffix"))
local PortalLogic = {}

local function getStatsFolder(player, folderName)
	return player:FindFirstChild(folderName) or player:FindFirstChild("leaderstats")
end

-- Считывает требования из Preview и сравнивает со статами. Возвращает met(bool), report(string)
function PortalLogic.meets(player, previewGui, folderName)
	local stats = getStatsFolder(player, folderName)
	if not stats then
		return false, ("[Portals] У %s не найдена папка статов '%s'"):format(player.Name, folderName)
	end
	if not previewGui then return false, "[Portals] Preview отсутствует" end

	local lines, met = {}, true
	for _, label in ipairs(previewGui:GetDescendants()) do
		if label:IsA("TextLabel") then
			local stat = stats:FindFirstChild(label.Name) -- совпало имя => это требование, а не заголовок
			if stat then
				local required = NumberSuffix.parse(label.Text)
				local have = NumberSuffix.toNumber(stat.Value)
				if required == nil then
					met = false
					table.insert(lines, ("  %s: не распарсил '%s'"):format(label.Name, label.Text))
				elseif have == nil then
					met = false
					table.insert(lines, ("  %s: не прочитал стату игрока"):format(label.Name))
				else
					local ok = have >= required
					met = met and ok
					table.insert(lines, ("  %s: нужно %s, есть %s -> %s")
						:format(label.Name, tostring(required), tostring(have), ok and "OK" or "не хватает"))
				end
			end
		end
	end
	return met, ("[Portals] Требования для %s:\n%s\nИТОГ: %s")
		:format(player.Name, table.concat(lines, "\n"), met and "ДОСТУПНО" or "ЗАКРЫТО")
end

return PortalLogic