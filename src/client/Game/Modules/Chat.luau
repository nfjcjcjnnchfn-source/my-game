local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Chat = {};
Chat.IsLoaded = false

local RandomMessages = {
	"Join our community on discord or telegram to get news about the game.",
	"We have updates every week! thank us with a like",
	"You can get a free gamepasses on admin abuse"
}

local ChatEvent = ReplicatedStorage:WaitForChild("Events"):WaitForChild("Chat")
local AnnouncementEvent = ReplicatedStorage:WaitForChild("AnnouncementEvent") -- Ждем

local function GetRandomColor()
	local Colors = {
		Color3.fromRGB(85, 255, 127);
		Color3.fromRGB(85, 255, 255);
		Color3.fromRGB(85, 170, 255);
		Color3.fromRGB(255, 85, 255);
		Color3.fromRGB(255, 0, 0);
		Color3.fromRGB(0, 0, 0);
		Color3.fromRGB(170, 85, 255)
	};
	return Colors[math.random(1, #Colors)]
end

function Chat:Init()
	if Chat.IsLoaded then
		return
	end
	Chat.IsLoaded = true

	ChatEvent.OnClientEvent:Connect(function(chat_message: string, colorData, fontFace)
		local fixedColor = Color3.fromRGB(170, 85, 255)
		if colorData and colorData.r and colorData.g and colorData.b then
			fixedColor = Color3.fromRGB(colorData.r, colorData.g, colorData.b)
		end
		local font = fontFace or "GothamBold"
		local hexColor = string.format("#%02X%02X%02X", 
			fixedColor.r * 255, 
			fixedColor.g * 255, 
			fixedColor.b * 255
		)

		TextChatService.TextChannels.RBXGeneral:DisplaySystemMessage(
			'<font face="GothamBold" color="#FFFFFF">[SERVER]: </font>' ..
				'<font face="' .. font .. '" color="' .. hexColor .. '">' .. chat_message .. "</font>"
		)
	end)

	AnnouncementEvent.OnClientEvent:Connect(function(message, senderName)
		TextChatService.TextChannels.RBXGeneral:DisplaySystemMessage(
			'<font face="GothamBold" color="#FFFFFF">[' .. (senderName or "Admin") .. ']: </font>' ..
				'<font face="GothamBold" color="#FFFFFF">' .. message .. "</font>"
		)
	end)

	while task.wait(math.random(120,600)) do
		local Suffix = "[SERVER]: "
		local TexColor = Color3.fromRGB(255, 255, 255)
		local GlobalColor = Color3.fromRGB(212, 0, 255)
		local TextContent = ""
		TextContent = RandomMessages[math.random(1, #RandomMessages)]
		TexColor = GetRandomColor()

		local hexColor = string.format("#%02X%02X%02X", 
			TexColor.r * 255, 
			TexColor.g * 255, 
			TexColor.b * 255
		)

		local hex2Color = string.format("#%02X%02X%02X", 
			GlobalColor.r * 255, 
			GlobalColor.g * 255, 
			GlobalColor.b * 255
		)

		local dd = '<font face="GothamBold" color="#FFFFFF">' .. Suffix .. '</font>'

		TextChatService.TextChannels.RBXGeneral:DisplaySystemMessage(
			dd ..
				'<font face="GothamBold" color="' .. hexColor .. '">' .. TextContent .. "</font>"
		)
	end
end

function Chat:Stop()
	return nil
end

return Chat