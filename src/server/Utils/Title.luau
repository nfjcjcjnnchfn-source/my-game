local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Title = {};

local ServerBBStorage = ServerStorage:WaitForChild("ServerBBGuiStorage")
local DataModule = require(ServerScriptService:WaitForChild("Services"):WaitForChild("DataManager"))
local GetRank = require(ServerScriptService:WaitForChild("Utils"):WaitForChild("GetRank"))
local GetFame = require(ServerScriptService:WaitForChild("Utils"):WaitForChild("GetFame"))
local Remote = ReplicatedStorage:WaitForChild("RemoteEvent")

function Title:Create(Plr, Char)
	coroutine.wrap(function()
		if Char:FindFirstChild("Head"):FindFirstChild("TitleGui") then
			self:Update()
			return
		end
		local PlrTitle = ServerBBStorage:FindFirstChild("TitleGui"):Clone()

		PlrTitle.Parent = Char:FindFirstChild("Head")
		local Attach = Instance.new("Attachment")
		Attach.Name = "TitleAttachment"
		Attach.Position = Vector3.new(0, Char.Head.Size.Y, 0)
		Attach.Parent = Char:FindFirstChild("Head")
		
		local DefS = Char.Humanoid.HeadScale.Value
		PlrTitle.Size = UDim2.new(DefS * 3.2, 0, DefS, 0)
		PlrTitle.StudsOffset = Vector3.new(0, DefS, 0)

		PlrTitle.Adornee = Attach
		
		self:Update(Plr, Char)
	end)()
end

function Title:Update(Plr, Char, local_DefS : number?)
	coroutine.wrap(function()
		local PlrTitle = Char:FindFirstChild("Head"):FindFirstChild("TitleGui")
		PlrTitle:FindFirstChild("tlName").Text = Plr.Name
		
		local Attach = PlrTitle.Adornee
		Attach.Position = Vector3.new(0, Char.Head.Size.Y, 0)
		
		local DefS = local_DefS and local_DefS or Char.Humanoid.HeadScale.Value
		local Tween = TweenService:Create(PlrTitle, TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut), {
			Size = UDim2.new(DefS * 3.2, 0, DefS, 0),
			StudsOffset = Vector3.new(0, DefS, 0)
		});
		Tween:Play()
		
		local PlrData = DataModule:GetPlayerData(Plr)
		
		if PlrData then
			local Conceal = PlrData.Settings.Conceal
			local RankReveal = PlrData.Settings.RankReveal
			local rank_data
			local rank_v2 = GetRank(PlrData.Stats.TotalMuscle)
			if Conceal and not RankReveal then
				rank_data = GetRank(PlrData.Settings.ConcealPower)
			else
				rank_data = GetRank(PlrData.Stats.TotalMuscle)
			end
			local fame_data = GetFame(PlrData.Stats.CurrentFame)
			local OldRankStr = PlrData.Stats.BestRank
			if OldRankStr < rank_v2.Muscle then
				PlrData.Stats.BestRank = rank_v2.Muscle
				Remote:FireClient(Plr, "RankUpMuscle")
			end
			PlrTitle:FindFirstChild("tlRank").Text = rank_data.Name
			PlrTitle:FindFirstChild("tlRank").TextColor3 = rank_data.Color
			PlrTitle:FindFirstChild("FameTxt").Text = fame_data.Title
			PlrTitle:FindFirstChild("FameTxt").TextColor3 = fame_data.Color or Color3.fromRGB(255, 255, 255)
			PlrTitle:FindFirstChild("FameTxt").TextStrokeColor3 =  fame_data.StrokeColor or Color3.fromRGB(0, 0, 0)
			if PlrData.Stats.Reborns > 0 then
				PlrTitle:FindFirstChild("RebornTxt").Visible = true
				local  pref = (PlrData.Stats.Reborns == 1 and "St") or (PlrData.Stats.Reborns == 2 and "Nd") or (PlrData.Stats.Reborns == 3 and "Rd") or "Th"
				PlrTitle:FindFirstChild("RebornTxt").Text = PlrData.Stats.Reborns .. pref .. " Reborn"
			else
				PlrTitle:FindFirstChild("RebornTxt").Visible = false
			end
			if fame_data.Title == "Neutral" then
				PlrTitle:FindFirstChild("FameTxt").TextStrokeTransparency = 1
			else
				PlrTitle:FindFirstChild("FameTxt").TextStrokeTransparency = 0
			end
		end
	end)()
end

return Title;