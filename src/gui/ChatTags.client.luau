-- Settings

local groupId = 34330774 -- Get your Group ID from the URL of the Group Page (similar to the players)
local premiumIcon = true -- Set it to "false" if you don't want Premium Icon to be shown in chat for Premium Users
local groupTags = false -- Set it to "false" if you don't want/have any Group to get Tags from
local playerRanks = true  -- Set it to "false" if you don't want any Custom Chat Tags for certain Players

-- -- -- -- --

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local ranksToTags = {
	[255] = { Tag = "Owner", Color = Color3.fromRGB(255, 56, 49) },
	[254] = { Tag = "Owner", Color = Color3.fromRGB(255, 56, 49) },
	[250] = { Tag = "Admin", Color = Color3.fromRGB(255, 131, 49) },
	[100] = { Tag = "Moderator", Color = Color3.fromRGB(0, 0, 127) },
	[6] = { Tag = "Content Creator", Color = Color3.fromRGB(128, 0, 128) },
	[5] = { Tag = "Tester", Color = Color3.fromRGB(105, 255, 51) },
	[1] = { Tag = "Fan", Color = Color3.fromRGB(255, 255, 255) },

--	How to add a Group Rank:
--	[RankValue] = { Tag = "RankName", Color = Color3.fromRGB(value, value, value) },
-- 	For the "RankValue", get it on the Group Settings
--	For the "RankName", set it to whatever you'd like
--	For the "value, value, value", it has to be between 0 and 255 for each, it basically changes the color, clicking it should allow to select
--	Make sure there's no "--" before the line, or else it won't be enabled!
}

local playersToRank = {
	[504200815] = { Tag = "🛠️ Owner", Color = Color3.fromRGB(255, 0, 0) }, -- My ID (Moijjj56)
	[1935915267] = { Tag = "🛠️ Owner", Color = Color3.fromRGB(255, 0, 0) }, -- My ID (Moijjj56)
	[777665035] = { Tag = "🛠️ Lead Developer", Color = Color3.fromRGB(255, 0, 0) }, -- My ID (Moijjj56)
	[1983981026] = { Tag = "🛠️ Lead Developer", Color = Color3.fromRGB(255, 0, 0) }, -- My ID (Moijjj56)
	[3702426021] = { Tag = "🛠️ Developer", Color = Color3.fromRGB(255, 0, 0) }, -- My ID (Moijjj56)
	[9912903235] = { Tag = "🛠️ Developer", Color = Color3.fromRGB(255, 0, 0) }, -- My ID (Moijjj56)
	[2224092404] = { Tag = "🛠️ Developer", Color = Color3.fromRGB(255, 0, 0) }, -- My ID (Moijjj56)
	[3024098220] = { Tag = "🛠️ Developer", Color = Color3.fromRGB(255, 0, 0) }, -- My ID (Moijjj56)
	[2439224575] = { Tag = "🛠️ Developer", Color = Color3.fromRGB(255, 0, 0) }, -- My ID (Moijjj56)
	[2711175016] = { Tag = "🔰 Community Manager", Color = Color3.fromRGB(0, 251, 255) }, -- My alt's ID (FruitsOnFire)
	[12191548] = { Tag = "💫 Moderation Director", Color = Color3.fromRGB(255, 255, 0) }, -- My alt's ID (FruitsOnFire)
	[3987129801] = { Tag = "🔰 Community Manager", Color = Color3.fromRGB(0, 251, 255) }, -- My alt's ID (FruitsOnFire)
	[777665035] = { Tag = "📁 HR Operations Manager", Color = Color3.fromRGB(255, 0, 0) }, -- My alt's ID (FruitsOnFire)
	[694728011] = { Tag = "⚙️ Moderator", Color = Color3.fromRGB(0, 0, 127) }, -- My friend's ID (KingsOFspirit)
	[2669584241] = { Tag = "⚙️ Moderator", Color = Color3.fromRGB(0, 0, 127) }, -- My friend's ID (KingsOFspirit)
	[6010551330] = { Tag = "⚙️ Moderator", Color = Color3.fromRGB(0, 0, 127) }, -- My friend's ID (KingsOFspirit
	[2377307733] = { Tag = "⚙️ Moderator", Color = Color3.fromRGB(0, 0, 127) }, -- My friend's ID (KingsOFspirit
	[8281230720] = { Tag = "⚙️ Moderator", Color = Color3.fromRGB(0, 0, 127) }, -- My friend's ID (KingsOFspirit
	[1609825407] = { Tag = "🛡️ Management", Color = Color3.fromRGB(39, 136, 255) }, -- My friend's ID (KingsOFspirit
	[501804145] = { Tag = "⚙️ Moderator", Color = Color3.fromRGB(0, 0, 127) }, -- My friend's ID (KingsOFspirit
	[1167008369] = { Tag = "⚙️ Moderator", Color = Color3.fromRGB(0, 0, 127) }, -- My friend's ID (KingsOFspirit
	[3291207678] = { Tag = "📸 Content Creator", Color = Color3.fromRGB(128, 0, 128) }, -- My friend's ID (KingsOFspirit
	[117743532] = { Tag = "📸 Content Creator", Color = Color3.fromRGB(128, 0, 128) }, -- My friend's ID (KingsOFspirit
	[3186218628] = { Tag = "📸 Content Creator", Color = Color3.fromRGB(128, 0, 128) }, -- My friend's ID (KingsOFspirit
	[485716419] = { Tag = "📸 Content Creator", Color = Color3.fromRGB(128, 0, 128) }, -- My friend's ID (KingsOFspirit
	[4653510287] = { Tag = "📸 Content Creator", Color = Color3.fromRGB(128, 0, 128) }, -- My friend's ID (KingsOFspirit
--	[player's ID here] = { Tag = "ChatTagHere", Color = Color3.fromRGB(value, value, value) },

--	Get the players' ID from their Profile!

--	Why Player Id instead of Player Username?
--	Because if a player changes username, they'll lose their Chat Tag!
}

-- Chat Tag
local function getChatTag(player)
	local tags = {}

	-- Check if Player is Premium
	if premiumIcon == true then
		if player.MembershipType == Enum.MembershipType.Premium then
			table.insert(tags, { Tag = "", Color = Color3.fromRGB(203, 203, 203) }) --  "  " is actually the "Premium" icon (in-game)
		end
	end


	-- Check for Group Tags
	if groupTags == true then
		if player:IsInGroup(groupId) then
			local rank = player:GetRankInGroup(groupId)
			if ranksToTags[rank] then
				table.insert(tags, { Tag = ranksToTags[rank].Tag, Color = ranksToTags[rank].Color })
			end
		end
	end

	-- Check for Special Tags for Specific Players
	if playerRanks == true then
		if playersToRank[player.UserId] then
			table.insert(tags, { Tag = playersToRank[player.UserId].Tag, Color = playersToRank[player.UserId].Color })
		end
	end

	return tags
end

game:GetService("TextChatService").OnIncomingMessage = function(message)
	local success, result = pcall(function()
		local textSource = message.TextSource
		if not textSource then
			return Instance.new("TextChatMessageProperties")
		end

		local player = Players:GetPlayerByUserId(textSource.UserId)
		if not player then
			return Instance.new("TextChatMessageProperties")
		end

		local tags = getChatTag(player)
		if tags then
			local tagTexts = {}
			for _, tagInfo in ipairs(tags) do
				if tagInfo.Tag == "" then
					table.insert(tagTexts, string.format("<font color='rgb(%d, %d, %d)'>%s</font>",
						tagInfo.Color.R * 255, tagInfo.Color.G * 255, tagInfo.Color.B * 255, tagInfo.Tag))
				else
					table.insert(tagTexts, string.format("<font color='rgb(%d, %d, %d)'>[%s]</font>",
						tagInfo.Color.R * 255, tagInfo.Color.G * 255, tagInfo.Color.B * 255, tagInfo.Tag))
				end
			end

			local newMessageProperties = Instance.new("TextChatMessageProperties")
			newMessageProperties.PrefixText = table.concat(tagTexts, " ") .. " " .. message.PrefixText
			newMessageProperties.Text = message.Text
			return newMessageProperties
		end

		return Instance.new("TextChatMessageProperties")
	end)

	-- Handle error or success
	if not success or not result then
		warn("Failed to modify ChatTag:", result)
		local fallbackMessage = Instance.new("TextChatMessageProperties")
		fallbackMessage.Text = message.Text
		fallbackMessage.PrefixText = message.PrefixText
		return fallbackMessage
	end

	return result
end

-- Player Joining
Players.PlayerAdded:Connect(function(player)
	getChatTag(player)
end)

-- Script made by Moijjj56 (Roblox) / Moij56 Games (Youtube)