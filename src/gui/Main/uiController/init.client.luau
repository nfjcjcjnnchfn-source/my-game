local UserInputService = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")

local config = require(script.uiConfig)
local pageRouter = require(script.pageRouter)
local buttonEffects = require(script.buttonEffects)

local main = script.Parent
local fmg = main:WaitForChild("FMG")
local selection = fmg:WaitForChild(config.selectionFrame)

task.spawn(function()
	local first = fmg:FindFirstChild(config.defaultPage)
	local firstFlag = first and first:FindFirstChild("Flag")
	if firstFlag and firstFlag:IsA("ImageLabel") and firstFlag.Image ~= "" then
		ContentProvider:PreloadAsync({ firstFlag })
	end

	local rest = {}
	for _, page in ipairs(fmg:GetChildren()) do
		if page:IsA("ScrollingFrame") and page ~= first then
			local flag = page:FindFirstChild("Flag")
			if flag and flag:IsA("ImageLabel") and flag.Image ~= "" then
				rest[#rest + 1] = flag
			end
		end
	end
	if #rest > 0 then
		ContentProvider:PreloadAsync(rest)
	end
end)

local hoverSound = Instance.new("Sound")
hoverSound.SoundId = config.hoverSoundId
hoverSound.Volume = config.soundVolume
hoverSound.Parent = script

local clickSound = Instance.new("Sound")
clickSound.SoundId = config.clickSoundId
clickSound.Volume = config.soundVolume
clickSound.Parent = script

local function playHover()
	hoverSound.TimePosition = 0
	hoverSound:Play()
end

local function playClick()
	clickSound.TimePosition = 0
	clickSound:Play()
end

local function baseName(name)
	if name:sub(-1) == "2" then
		return name:sub(1, -2)
	end
	return name
end

local router = pageRouter.create(fmg, config)

for name, page in pairs(router.pages) do
	local nextButton = page:FindFirstChild("Next")
	if nextButton and nextButton:IsA("TextButton") then
		nextButton.MouseButton1Click:Connect(function()
			router.show(name .. "2")
		end)
	end

	local previousButton = page:FindFirstChild("Previous")
	if previousButton and previousButton:IsA("TextButton") then
		previousButton.MouseButton1Click:Connect(function()
			router.show(baseName(name))
		end)
	end
end

local hoverEnabled = UserInputService.MouseEnabled

for _, button in ipairs(selection:GetChildren()) do
	if button:IsA("ImageButton") then
		buttonEffects.bind(button, {
			config = config,
			playHover = playHover,
			playClick = playClick,
			hoverEnabled = hoverEnabled,
		})
		button.MouseButton1Click:Connect(function()
			router.show(button.Name)
		end)
	end
end