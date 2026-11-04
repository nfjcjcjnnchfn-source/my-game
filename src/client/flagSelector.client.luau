local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local main = playerGui:WaitForChild("Main")
local fmg = main:WaitForChild("FMG")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local flagUpdate = remotes:WaitForChild("FlagUpdate")

local function bind(button)
	button.MouseButton1Click:Connect(function()
		if button.Image ~= "" then
			flagUpdate:FireServer(button.Image)
		end
	end)
end

local preload = {}
for _, descendant in ipairs(fmg:GetDescendants()) do
	if descendant:IsA("ImageButton") and descendant.Name == "Flag" then
		preload[#preload + 1] = descendant
		bind(descendant)
	end
end

fmg.DescendantAdded:Connect(function(descendant)
	if descendant:IsA("ImageButton") and descendant.Name == "Flag" then
		bind(descendant)
	end
end)

if #preload > 0 then
	ContentProvider:PreloadAsync(preload)
end