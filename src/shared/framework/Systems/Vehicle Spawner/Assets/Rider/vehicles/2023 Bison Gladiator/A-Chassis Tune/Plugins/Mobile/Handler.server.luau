-- Dont touch anything here, all configurable settings are in the Settings script.

local userInputService = game:GetService("UserInputService")
local lastInput = userInputService:GetLastInputType()

if lastInput == Enum.UserInputType.Touch then

	local EventsFolder = script.Parent.Simulated.Events

	local function getCarAndBody()
		return script.Parent.Parent.Car.Value, script.Parent.Parent.Car.Value.Body
	end

	--//Ver//--
	local location = script
	local verEvent = EventsFolder:WaitForChild("ChassisVer")
	local function setupVer(_, CHASSISVER)
		local _, Body = getCarAndBody()
		location = Body["#Weight"]
	end

	verEvent.OnServerEvent:Connect(setupVer)

	--//Horn//--

	local hornSettings = EventsFolder:WaitForChild("HornSettings")
	local hornOn = EventsFolder:WaitForChild("HornOn")
	local hornOff = EventsFolder:WaitForChild("HornOff")

	local function setupHorn(_, HN_ID, HN_LOOPED, HN_VOLUME, HN_SPEED, HN_MAX, HN_MIN)
		local Car, Body = getCarAndBody()
		local Horn = Instance.new("Sound")

		Horn.Name = "MobileHorn"
		Horn.Parent = location
		Horn.SoundId = "rbxassetid://" .. HN_ID 
		Horn.Looped = HN_LOOPED
		Horn.Volume = HN_VOLUME
		Horn.PlaybackSpeed = HN_SPEED
		Horn.RollOffMaxDistance = HN_MAX
		Horn.RollOffMinDistance = HN_MIN

	end

	local function playHorn()
		local _, Body = getCarAndBody()
		local Horn = location.MobileHorn
		if Horn then Horn:Play() end
	end

	local function stopHorn()
		local _, Body = getCarAndBody()
		local Horn = location.MobileHorn
		if Horn then Horn:Stop() end
	end

	hornSettings.OnServerEvent:Connect(setupHorn)
	hornOn.OnServerEvent:Connect(playHorn)
	hornOff.OnServerEvent:Connect(stopHorn)

end
