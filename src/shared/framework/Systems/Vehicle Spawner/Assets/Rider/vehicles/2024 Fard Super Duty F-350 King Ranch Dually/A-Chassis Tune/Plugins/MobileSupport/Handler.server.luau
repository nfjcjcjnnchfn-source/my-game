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
		if CHASSISVER == "6.21" or CHASSISVER == "6.32" or CHASSISVER == "6.33" or CHASSISVER == "6.7" or CHASSISVER == "1" then
			location = Body.Parent.DriveSeat
		else
			location = Body["#Weight"]
		end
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
	
	--//ELS//--
	
	-- Removed, delayed release too long with bugs.
	
	--//Ignition//--
	
	local IgnitionSettings = EventsFolder:WaitForChild("IgnitionSettings")
	local IgnitionPlay = EventsFolder:WaitForChild("IgnitionPlay")
	
	local function setupIgnition(_, IG_ID, IG_VOLUME, IG_SPEED, IG_MAX, IG_MIN)
	
		local Car, Body = getCarAndBody()
		local Ignition = Body:FindFirstChild("Ignition") or Instance.new("Sound")

		Ignition.Name = "Ignition"
		Ignition.Parent = location
		Ignition.SoundId = "rbxassetid://" .. IG_ID 
		Ignition.Volume = IG_VOLUME
		Ignition.PlaybackSpeed = IG_SPEED
		Ignition.RollOffMaxDistance = IG_MAX
		Ignition.RollOffMinDistance = IG_MIN
	end

	local function playIgnition()
		local _, Body = getCarAndBody()
		local Ignition = location.Ignition
		if Ignition then Ignition:Play() end
	end

	IgnitionSettings.OnServerEvent:Connect(setupIgnition)
	IgnitionPlay.OnServerEvent:Connect(playIgnition)
	
end
