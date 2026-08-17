local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

local Title = {};

local ServerBBStorage = ServerStorage:WaitForChild("ServerBBGuiStorage")
local DataModule = require(ServerScriptService:WaitForChild("Services"):WaitForChild("DataManager"))
local GetRank = require(ServerScriptService:WaitForChild("Utils"):WaitForChild("GetRank"))
local GetFame = require(ServerScriptService:WaitForChild("Utils"):WaitForChild("GetFame"))

local function SafeNumber(value: any): number
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge or number < 0 then
		return 0
	end
	return number
end

local function GetTitleGui(Char: Model?)
	if not Char then
		return nil
	end

	local Head = Char:FindFirstChild("Head")
	if not Head then
		return nil
	end

	return Head:FindFirstChild("TitleGui")
end

local function GetHeadScale(Char: Model?): number
	if not Char then
		return 1
	end

	local Humanoid = Char:FindFirstChildOfClass("Humanoid")
	if not Humanoid then
		return 1
	end

	local scale = Humanoid:FindFirstChild("HeadScale")
	if not scale then
		return 1
	end

	return scale.Value
end

local function ApplyData(Plr: Player, PlrTitle)
	local PlrData = DataModule:GetPlayerData(Plr)
	if not PlrData then
		return
	end

	local nameLabel = PlrTitle:FindFirstChild("tlName")
	if nameLabel then
		nameLabel.Text = Plr.Name
	end

	local settings = PlrData.Settings
	local Conceal = settings and settings.Conceal
	local RankReveal = settings and settings.RankReveal

	local rank_data
	if Conceal and not RankReveal then
		rank_data = GetRank(SafeNumber(settings.ConcealPower))
	else
		rank_data = GetRank(SafeNumber(PlrData.Stats.TotalMuscle))
	end

	local fame_data = GetFame(SafeNumber(PlrData.Stats.CurrentFame))

	local rankLabel = PlrTitle:FindFirstChild("tlRank")
	if rankLabel and rank_data then
		rankLabel.Text = rank_data.Name
		rankLabel.TextColor3 = rank_data.Color or Color3.fromRGB(255, 255, 255)
	end

	local fameLabel = PlrTitle:FindFirstChild("FameTxt")
	if fameLabel and fame_data then
		fameLabel.Text = fame_data.Title
		fameLabel.TextColor3 = fame_data.Color or Color3.fromRGB(255, 255, 255)
		fameLabel.TextStrokeColor3 = fame_data.StrokeColor or Color3.fromRGB(0, 0, 0)
		fameLabel.TextStrokeTransparency = fame_data.Title == "Neutral" and 1 or 0
	end

	local rebornLabel = PlrTitle:FindFirstChild("RebornTxt")
	if rebornLabel then
		local reborns = SafeNumber(PlrData.Stats.Reborns)
		if reborns > 0 then
			local pref = (reborns == 1 and "St") or (reborns == 2 and "Nd") or (reborns == 3 and "Rd") or "Th"
			rebornLabel.Text = reborns .. pref .. " Reborn"
			rebornLabel.Visible = true
		else
			rebornLabel.Visible = false
		end
	end
end

function Title:Create(Plr: Player, Char: Model)
	task.spawn(function()
		if not Plr or not Char then
			return
		end

		local Head = Char:FindFirstChild("Head") or Char:WaitForChild("Head", 5)
		if not Head then
			return
		end

		if GetTitleGui(Char) then
			self:Update(Plr, Char)
			return
		end

		local template = ServerBBStorage:FindFirstChild("TitleGui")
		if not template then
			return
		end

		local PlrTitle = template:Clone()
		PlrTitle.Parent = Head

		local Attach = Head:FindFirstChild("TitleAttachment")
		if not Attach then
			Attach = Instance.new("Attachment")
			Attach.Name = "TitleAttachment"
			Attach.Parent = Head
		end
		Attach.Position = Vector3.new(0, Head.Size.Y, 0)

		local DefS = GetHeadScale(Char)
		PlrTitle.Size = UDim2.new(DefS * 3.2, 0, DefS, 0)
		PlrTitle.StudsOffset = Vector3.new(0, DefS, 0)
		PlrTitle.Adornee = Attach

		self:Update(Plr, Char, DefS)
	end)
end

function Title:Update(Plr: Player, Char: Model?, local_DefS: number?)
	task.spawn(function()
		if not Plr then
			return
		end

		local character = Char or Plr.Character
		local PlrTitle = GetTitleGui(character)
		if not PlrTitle then
			return
		end

		local Head = character:FindFirstChild("Head")
		local Attach = PlrTitle.Adornee
		if Attach and Head then
			Attach.Position = Vector3.new(0, Head.Size.Y, 0)
		end

		local DefS = local_DefS or GetHeadScale(character)

		TweenService:Create(PlrTitle, TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
			Size = UDim2.new(DefS * 3.2, 0, DefS, 0),
			StudsOffset = Vector3.new(0, DefS, 0)
		}):Play()

		ApplyData(Plr, PlrTitle)
	end)
end

function Title:Refresh(Plr: Player)
	if not Plr then
		return
	end

	local PlrTitle = GetTitleGui(Plr.Character)
	if not PlrTitle then
		return
	end

	ApplyData(Plr, PlrTitle)
end

return Title;