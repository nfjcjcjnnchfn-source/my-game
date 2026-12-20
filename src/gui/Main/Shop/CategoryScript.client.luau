local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")




local NAMES = { "Gamepasses", "Codes", "Deals", "Potions", "Stats" }

local HOVER_COLOR   = Color3.fromRGB(255, 255, 255)
local HOVER_TIME    = 0.15
local RESET_TIME    = 0.10
local DARKEN_FACTOR = 0.80

local HOVER_SOUND_ID = "rbxassetid://139800881181209"
local CLICK_SOUND_ID = "rbxassetid://88442833509532"

local POP_SCALE = 0.85
local POP_TIME  = 0.10




local hoverSound = Instance.new("Sound")
hoverSound.SoundId = HOVER_SOUND_ID
hoverSound.Volume = 1.5
hoverSound.Parent = SoundService

local clickSound = Instance.new("Sound")
clickSound.SoundId = CLICK_SOUND_ID
clickSound.Volume = 1.5
clickSound.Parent = SoundService

local function playSound(sound: Sound)
	sound.TimePosition = 0
	sound:Play()
end




local function norm(s: string): string
	return (string.gsub(s, "%s", "")):lower()
end
local function isButton(o: Instance): boolean
	return o:IsA("GuiButton")
end
local function isFrameLike(o: Instance): boolean
	return o:IsA("GuiObject") and not o:IsA("GuiButton")
end

local function resolve(name: string, predicate: (Instance) -> boolean): Instance?
	local target = norm(name)
	local node: Instance? = script.Parent
	while node do
		for _, d in ipairs(node:GetDescendants()) do
			if predicate(d) and norm(d.Name) == target then
				return d
			end
		end
		if node:IsA("ScreenGui") or node:IsA("PlayerGui") then break end
		node = node.Parent
	end
	return nil
end


local function centerAnchor(gui: GuiObject)
	local target = Vector2.new(0.5, 0.5)
	local old = gui.AnchorPoint
	if old == target then return end
	local size = gui.AbsoluteSize
	if size.X > 0 or size.Y > 0 then
		local dx = (target.X - old.X) * size.X
		local dy = (target.Y - old.Y) * size.Y
		local p = gui.Position
		gui.Position = UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset + dy)
	end
	gui.AnchorPoint = target
end




local mainFrame = resolve("Main", isFrameLike)
if not mainFrame then
	warn("[Каталог] Не найден Frame 'Main' рядом со скриптом (" .. script.Parent:GetFullName() .. ")")
	return
end




local hoverInfo = TweenInfo.new(HOVER_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local resetInfo = TweenInfo.new(RESET_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local popInfo   = TweenInfo.new(POP_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true)




type Entry = {
	button: GuiButton,
	stroke: UIStroke,
	frame: GuiObject,
	uiScale: UIScale,
	baseBtnColor: Color3,
	baseStrokeColor: Color3,
}

local entries: { [string]: Entry } = {}
local selectedName: string? = nil

local strokeTweens: { [string]: Tween } = {}
local colorTweens:  { [string]: Tween } = {}
local scaleTweens:  { [string]: Tween } = {}

local function tweenStroke(name: string, info: TweenInfo, color: Color3)
	local e = entries[name]
	local old = strokeTweens[name]
	if old then old:Cancel() end
	local t = TweenService:Create(e.stroke, info, { Color = color })
	strokeTweens[name] = t
	t:Play()
end

local function tweenButtonColor(name: string, info: TweenInfo, color: Color3)
	local e = entries[name]
	local old = colorTweens[name]
	if old then old:Cancel() end
	local t = TweenService:Create(e.button, info, { BackgroundColor3 = color })
	colorTweens[name] = t
	t:Play()
end

local function popButton(name: string)
	local e = entries[name]
	local old = scaleTweens[name]
	if old then old:Cancel() end
	e.uiScale.Scale = 1
	local t = TweenService:Create(e.uiScale, popInfo, { Scale = POP_SCALE })
	scaleTweens[name] = t
	t:Play()
end

local function darken(c: Color3): Color3
	return Color3.new(c.R * DARKEN_FACTOR, c.G * DARKEN_FACTOR, c.B * DARKEN_FACTOR)
end




local function applySelected(name: string)
	local e = entries[name]
	tweenButtonColor(name, hoverInfo, darken(e.baseBtnColor))
	tweenStroke(name, hoverInfo, HOVER_COLOR)
	e.frame.Visible = true
	selectedName = name
end

local function clearSelected(name: string, fast: boolean?)
	local e = entries[name]
	local info = fast and resetInfo or hoverInfo
	tweenButtonColor(name, info, e.baseBtnColor)
	tweenStroke(name, info, e.baseStrokeColor)
	e.frame.Visible = false
	if selectedName == name then selectedName = nil end
end




for _, name in ipairs(NAMES) do
	local button = resolve(name, isButton)
	local frame  = resolve(name, isFrameLike)

	if not button then
		warn("[Каталог] Не найдена кнопка (TextButton) '" .. name .. "'")
	elseif not frame then
		warn("[Каталог] Не найден Frame категории '" .. name .. "'")
	else
		local stroke = button:FindFirstChildWhichIsA("UIStroke")
		if not stroke then
			warn("[Каталог] У кнопки '" .. name .. "' нет UIStroke")
		else
			local btn = button :: GuiButton
			centerAnchor(btn)

			local uiScale = btn:FindFirstChildWhichIsA("UIScale")
			if not uiScale then
				uiScale = Instance.new("UIScale")
				uiScale.Scale = 1
				uiScale.Parent = btn
			end

			frame.Visible = false
			entries[name] = {
				button = btn,
				stroke = stroke,
				frame = frame :: GuiObject,
				uiScale = uiScale :: UIScale,
				baseBtnColor = btn.BackgroundColor3,
				baseStrokeColor = stroke.Color,
			}
		end
	end
end

mainFrame.Visible = true




for name, e in pairs(entries) do
	e.button.MouseEnter:Connect(function()
		playSound(hoverSound)
		if selectedName == name then return end
		tweenStroke(name, hoverInfo, HOVER_COLOR)
	end)

	e.button.MouseLeave:Connect(function()
		if selectedName == name then return end
		tweenStroke(name, hoverInfo, e.baseStrokeColor)
	end)

	e.button.MouseButton1Click:Connect(function()
		playSound(clickSound)
		popButton(name)

		if selectedName == name then
			clearSelected(name, true)
			mainFrame.Visible = true
		else
			if selectedName then
				clearSelected(selectedName, false)
			else
				mainFrame.Visible = false
			end
			applySelected(name)
		end
	end)
end

local count = 0
for _ in pairs(entries) do count += 1 end
print("[Каталог] Готово. Категорий подключено: " .. count)