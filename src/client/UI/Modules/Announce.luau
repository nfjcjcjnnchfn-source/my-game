local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local Announce = {};
Announce.loaded = false;
Announce.LastOrder = 0;

local LocalPlayer = Players.LocalPlayer

local remoteEvent = ReplicatedStorage:WaitForChild("AnnouncementEvent")

function Announce:Init()
	if Announce.loaded then
		return false
	end
	remoteEvent.OnClientEvent:Connect(function(text: string, prefix: string, sender_id: number, color)
		local PlrAnnounceGui = LocalPlayer.PlayerGui:WaitForChild("AnnounceGui")
		local CornerFrame = PlrAnnounceGui:WaitForChild("Corner")
		local Template = CornerFrame:WaitForChild("Template")
		local NewText = Template:Clone()
		NewText.Name = "___" .. tostring(os.time()) .. "___"
		NewText:WaitForChild("Txt").Text = ""
		NewText:WaitForChild("Nickname").Text = prefix .. ":"
		NewText:WaitForChild("Player").Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=420&h=420", sender_id)
		NewText.Parent = CornerFrame
		NewText.LayoutOrder = Announce.LastOrder - 1
		Announce.LastOrder -= 1
		NewText.Visible = true
		if color then
			NewText.Txt.TextColor3 = color
		end
		local EndText = text
		for i = 1, #EndText do
			NewText.Txt.Text = string.sub(EndText, 1, i)
			task.wait(0.05)
		end
		Debris:AddItem(NewText, 5)
		task.wait(3)
		TweenService:Create(NewText, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {TextTransparency = 2}):Play()
		for _, itm in Template:GetDescendants() do
			TweenService:Create(itm, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {TextTransparency = 2}):Play()
		end
	end)
	
	Announce.loaded = true
end

function Announce:Stop()
	return nil;
end

return Announce