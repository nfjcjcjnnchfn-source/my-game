local badges = {
	{ id = 3514566261967395, enabled = true },
	{ id = 1847590478292908, enabled = true },
}

local badgeService = game:GetService("BadgeService")
local players = game:GetService("Players")

local function giveBadge(player, badgeId)

	local success, badgeInfo = pcall(function()
		return badgeService:GetBadgeInfoAsync(badgeId)
	end)

	if not success then
		warn("Не удалось получить информацию о бейдже " .. badgeId .. ": " .. tostring(badgeInfo))
		return
	end

	if not badgeInfo.IsEnabled then
		warn("Бейдж " .. badgeId .. " отключён на сайте (Awarding disabled).")
		return
	end

	local hasBadge = false
	local ok, result = pcall(function()
		return badgeService:UserHasBadgeAsync(player.UserId, badgeId)
	end)
	if ok then
		hasBadge = result
	end

	if hasBadge then
		return
	end

	local awarded, err = pcall(function()
		return badgeService:AwardBadgeAsync(player.UserId, badgeId)
	end)

	if not awarded or not err then
		warn("Ошибка при выдаче бейджа " .. badgeId .. ": " .. tostring(err))
	end
end

local function onPlayerAdded(player)
	for _, badge in ipairs(badges) do
		if badge.enabled then
			giveBadge(player, badge.id)
		end
	end
end

players.PlayerAdded:Connect(onPlayerAdded)

for _, player in ipairs(players:GetPlayers()) do
	onPlayerAdded(player)
end
