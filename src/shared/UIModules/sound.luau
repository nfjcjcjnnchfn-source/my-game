local UserInputService = game:GetService("UserInputService")

local config = require(script.Parent.config)

local sound = {}

sound.hoverEnabled = UserInputService.MouseEnabled

local function make(button, id)
	local instance = Instance.new("Sound")
	instance.SoundId = id
	instance.Volume = config.soundVolume
	instance.Parent = button
	return instance
end

function sound.attach(button)
	local hoverSound = make(button, config.hoverSoundId)
	local clickSound = make(button, config.clickSoundId)
	return {
		playHover = function()
			if not sound.hoverEnabled then
				return
			end
			hoverSound.TimePosition = 0
			hoverSound:Play()
		end,
		playClick = function()
			clickSound.TimePosition = 0
			clickSound:Play()
		end,
	}
end

return sound