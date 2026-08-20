--[[
Created by topgear3356
Created during:
October 23rd & 24th, 2020
June 4th & 5th, 2021
**DO NOT MODIFY OR CLAIM OWNERSHIP OF THIS SCRIPT**
]]
--ANGLE OF VIEW (IN DEGREES) = 2 ARCTAN( SENSOR WIDTH / (2 X FOCAL LENGTH)) * (180/Π)
--FOV = 2*math.atan(1/(2*FocalLength)) * (180/math.pi)
local RunService = game:GetService('RunService')
local UserInputService = game:GetService('UserInputService')
local LocalPlayer = game.Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local Camera = game.Workspace.CurrentCamera
local GuiEnabledTable = {}
local IsRunning = false
local IsSelectingTracker = false
local TrackerObject = nil
local TrackerOffset = CFrame.new()
local DoTrack = false
local HideGui = false
local ShowLabelAfterInputTimeout = 1
local LastValueChange = 0
local LastDoTrackChange = 0
local LastFishEyeEnabledChange = 0
local SetScrollKeybindValue = 'FocalLength'
local CurrentScrollKeybindNameIndex = 1
local ScrollKeybindNames = {
	'FocalLength';
	'SmoothingAmount';
	'Sensitivity';
	'MoveSpeed';
}
local ScrollKeybindValues = {
	FocalLength = 0;
	SmoothingAmount = 0.9;
	Sensitivity = 0.5;
	MoveSpeed = 30;
}
local ScrollKeybindValueIncrements = {
	FocalLength = 0; -- leave blank
	SmoothingAmount = 0.05;
	Sensitivity = 0.05;
	MoveSpeed = 2;
}
local ScrollKeybindValueClamps = {
	FocalLength = {0.1; 56};
	SmoothingAmount = {0; 0.95};
	Sensitivity = {0.1; 3};
	MoveSpeed = {0; 80};
}
local CameraTargetPosition = Vector3.new(0,0,0)
local CameraCurrentPosition = Vector3.new(0,0,0)
local CameraTargetRotation = Vector3.new(0,0,0)
local LastCameraTargetRotation = CameraTargetRotation
local CameraCurrentRotation = Vector3.new(0,0,0)
local FishEyeLens = script:WaitForChild('FishEye')
local Blackout = script:WaitForChild('Blackout')
local FishEyeEnabled = false
local SavedCharCFrame = nil
local function FindKeyCode(KeysPressed,KeyCode)
	local Found = false
	for _,v in pairs(KeysPressed) do
		if v.KeyCode == KeyCode then
			Found = true
		end
	end
	return Found
end
local function LerpNumber(a,b,t)
	return (Vector2.new(a,0):Lerp(Vector2.new(b,0),t)).X
end
RunService:BindToRenderStep('CinematicCamera',Enum.RenderPriority.Camera.Value,function(DeltaTime)
	ScrollKeybindValueIncrements.FocalLength = (10/Camera.FieldOfView)
	script.Parent.Cursor.Position = UDim2.fromOffset(Mouse.X,Mouse.Y)
	if IsRunning then
		ScrollKeybindValues.FocalLength = math.clamp(ScrollKeybindValues.FocalLength, ScrollKeybindValueClamps.FocalLength[1], ScrollKeybindValueClamps.FocalLength[2])
		ScrollKeybindValues.SmoothingAmount = math.clamp(ScrollKeybindValues.SmoothingAmount, ScrollKeybindValueClamps.SmoothingAmount[1], ScrollKeybindValueClamps.SmoothingAmount[2])
		ScrollKeybindValues.Sensitivity = math.clamp(ScrollKeybindValues.Sensitivity, ScrollKeybindValueClamps.Sensitivity[1], ScrollKeybindValueClamps.Sensitivity[2])
		ScrollKeybindValues.MoveSpeed = math.clamp(ScrollKeybindValues.MoveSpeed, ScrollKeybindValueClamps.MoveSpeed[1], ScrollKeybindValueClamps.MoveSpeed[2])
		local TargetFieldOfView = 2*math.atan(1/(2*ScrollKeybindValues.FocalLength)) * (180/math.pi)
		Camera.FieldOfView = LerpNumber(Camera.FieldOfView,TargetFieldOfView,.1)
		local TargetCameraPositionOffset = Vector3.new(0,0,0)
		local TargetCameraRotationOffset = Vector3.new(0,0,0)
		if UserInputService:IsKeyDown(Enum.KeyCode.W) and (UserInputService:GetFocusedTextBox() == nil) then
			TargetCameraPositionOffset += Vector3.new(0,0,-ScrollKeybindValues.MoveSpeed * DeltaTime)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) and (UserInputService:GetFocusedTextBox() == nil) then
			TargetCameraPositionOffset += Vector3.new(0,0,ScrollKeybindValues.MoveSpeed * DeltaTime)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) and (UserInputService:GetFocusedTextBox() == nil) then
			TargetCameraPositionOffset += Vector3.new(-ScrollKeybindValues.MoveSpeed * DeltaTime,0,0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) and (UserInputService:GetFocusedTextBox() == nil) then
			TargetCameraPositionOffset += Vector3.new(ScrollKeybindValues.MoveSpeed * DeltaTime,0,0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.E) and (UserInputService:GetFocusedTextBox() == nil) then
			TargetCameraPositionOffset += Vector3.new(0,ScrollKeybindValues.MoveSpeed * DeltaTime,0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Q) and (UserInputService:GetFocusedTextBox() == nil) then
			TargetCameraPositionOffset += Vector3.new(0,-ScrollKeybindValues.MoveSpeed * DeltaTime,0)
		end
		if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
			TargetCameraPositionOffset *= 0.4
		end
		local MouseDelta = UserInputService:GetMouseDelta() * Vector2.new(ScrollKeybindValues.Sensitivity,0.4 * ScrollKeybindValues.Sensitivity) * (0.71/(((ScrollKeybindValues.FocalLength-0.71)*0.2)+0.71))
		TargetCameraRotationOffset = Vector3.new(-MouseDelta.Y,-MouseDelta.X,0)
		CameraTargetPosition += (CFrame.Angles(0,math.rad(CameraTargetRotation.Y),0) * CFrame.Angles(math.rad(CameraTargetRotation.X),0,0) * CFrame.new(TargetCameraPositionOffset)).Position
		if TrackerObject ~= nil and DoTrack then
			local Angle = CFrame.new(CameraTargetPosition,(TrackerObject.CFrame * TrackerOffset).Position) - CameraTargetPosition
			CameraTargetRotation = Vector3.new(Angle:ToOrientation()) * (180/math.pi)
		else
			CameraTargetRotation += TargetCameraRotationOffset
		end
		CameraTargetRotation = Vector3.new(math.clamp(CameraTargetRotation.X,-89,89),CameraTargetRotation.Y,CameraTargetRotation.Z)
		if math.abs(LastCameraTargetRotation.Y - CameraTargetRotation.Y) >= 340 and DoTrack then
			if LastCameraTargetRotation.Y < CameraTargetRotation.Y then
				repeat
					CameraTargetRotation += (Vector3.new(0,-360,0))
				until not (math.abs(LastCameraTargetRotation.Y - CameraTargetRotation.Y) >= 340)
			elseif LastCameraTargetRotation.Y > CameraTargetRotation.Y then
				repeat
					CameraTargetRotation += (Vector3.new(0,360,0))
				until not (math.abs(LastCameraTargetRotation.Y - CameraTargetRotation.Y) >= 340)
			end
		end
		CameraCurrentPosition = CameraCurrentPosition:Lerp(CameraTargetPosition,1-ScrollKeybindValues.SmoothingAmount)
		CameraCurrentRotation = CameraCurrentRotation:Lerp(CameraTargetRotation,1-ScrollKeybindValues.SmoothingAmount)
		Camera.CFrame = CFrame.new(CameraCurrentPosition) * CFrame.Angles(0,math.rad(CameraCurrentRotation.Y),0) * CFrame.Angles(math.rad(CameraCurrentRotation.X),0,0)
		script.Parent.FancyAdjustmentFrame.Lines.StartLabel.Text = tostring(math.round(ScrollKeybindValueClamps[SetScrollKeybindValue][1]*100)/100)
		script.Parent.FancyAdjustmentFrame.Lines.EndLabel.Text = tostring(math.round(ScrollKeybindValueClamps[SetScrollKeybindValue][2]*100)/100)
		script.Parent.FancyAdjustmentFrame.Lines.Position = script.Parent.FancyAdjustmentFrame.Lines.Position:Lerp(UDim2.new(
			((
				(ScrollKeybindValues[SetScrollKeybindValue] - ScrollKeybindValueClamps[SetScrollKeybindValue][1])
					/
					(ScrollKeybindValueClamps[SetScrollKeybindValue][2] - ScrollKeybindValueClamps[SetScrollKeybindValue][1])
				) - 0.5) * -1,
			0,
			0,
			0
			), 0.1)
		script.Parent.FancyAdjustmentFrame.Wheel.Rotation = script.Parent.FancyAdjustmentFrame.Lines.Position.X.Scale * -180
		LastCameraTargetRotation = CameraTargetRotation
	end
	if IsRunning and FishEyeEnabled then
		FishEyeLens.Parent = Camera
		FishEyeLens.CFrame = Camera.CFrame * CFrame.new(0,0,-25.11) * CFrame.Angles(0,math.rad(90),0)
		Blackout.Parent = Camera
		Blackout.SurfaceGui.Enabled = true
		Blackout.CFrame = Camera.CFrame * CFrame.new(0,0,-1)
	else
		FishEyeLens.Parent = script
		Blackout.Parent = script
		Blackout.SurfaceGui.Enabled = false
	end
	DoTrack = DoTrack and (TrackerObject ~= nil)
	script.Parent.DoTrack.Text = 'DoTrack: ' .. (DoTrack and '<font color="rgb(100,255,100)">true</font>' or '<font color="rgb(255,100,100)">false</font>')
	script.Parent.FishEyeEnabled.Text = 'FishEyeEnabled: ' .. (FishEyeEnabled and '<font color="rgb(100,255,100)">true</font>' or '<font color="rgb(255,100,100)">false</font>')
	script.Parent.TrackerObject.Text = 'TrackerObject: ' .. (TrackerObject and TrackerObject:GetFullName() or 'None')
	IsSelectingTracker = (UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and (UserInputService:GetFocusedTextBox() == nil)) and IsRunning
	script.Parent.ControlsFrame.Visible = not HideGui
	script.Parent.Creator.Visible = not HideGui
	script.Parent.DoTrack.Visible = not HideGui
	script.Parent.SetValue.Visible = not HideGui
	script.Parent.TrackerObject.Visible = not HideGui
	script.Parent.Version.Visible = not HideGui
	script.Parent.FishEyeEnabled.Visible = not HideGui
	script.Parent.FancyAdjustmentFrame.Visible = not HideGui
	if HideGui then
		if (tick() - LastDoTrackChange) <= ShowLabelAfterInputTimeout then
			script.Parent.DoTrack.Visible = true
		end
		if (tick() - LastValueChange) <= ShowLabelAfterInputTimeout then
			script.Parent.SetValue.Visible = true
			script.Parent.FancyAdjustmentFrame.Visible = true
		end
		if (tick() - LastFishEyeEnabledChange) <= ShowLabelAfterInputTimeout then
			script.Parent.FishEyeEnabled.Visible = true
		end
	end
	script.Parent.Cursor.Visible = IsSelectingTracker
	script.Parent.TrackerObject.Visible = IsSelectingTracker or (not HideGui)
	script.Parent.SetValue.Text = SetScrollKeybindValue .. ' = ' .. tostring(math.round(ScrollKeybindValues[SetScrollKeybindValue]*100)/100)
	script.Parent.Enabled = IsRunning
	script.Parent.FancyAdjustmentFrame.StationaryLine.Label.Text = SetScrollKeybindValue .. ' = ' .. tostring(math.round(ScrollKeybindValues[SetScrollKeybindValue]*100)/100)
end)
local WheelForwardConnection = Mouse.WheelForward:connect(function()
	if IsRunning then
		LastValueChange = tick()
		ScrollKeybindValues[SetScrollKeybindValue] += ScrollKeybindValueIncrements[SetScrollKeybindValue]
	end
end)
local WheelBackwardConnection = Mouse.WheelBackward:connect(function()
	if IsRunning then
		LastValueChange = tick()
		ScrollKeybindValues[SetScrollKeybindValue] -= ScrollKeybindValueIncrements[SetScrollKeybindValue]
	end
end)
local Button1DownConnection = Mouse.Button1Down:connect(function()
	if IsSelectingTracker then
		if Mouse.Target ~= nil then
			TrackerObject = Mouse.Target
			TrackerOffset = TrackerObject.CFrame:ToObjectSpace(Mouse.Hit)
		end
	end
end)
local InputBeganConnection = UserInputService.InputBegan:connect(function(Input)
	if UserInputService:GetFocusedTextBox() == nil then
		local KeysPressed = UserInputService:GetKeysPressed()
		if IsRunning then
			for _,v in pairs(script.Parent.Parent:GetChildren()) do
				if (not (string.find(string.lower(v.Name),'chat') or v == script.Parent)) and v.ClassName == 'ScreenGui' then
					v.Enabled = false
				end
			end
			if Input.KeyCode == Enum.KeyCode.T then
				DoTrack = not DoTrack
				LastDoTrackChange = tick()
			end
			if Input.KeyCode == Enum.KeyCode.F then
				FishEyeEnabled = not FishEyeEnabled
				LastFishEyeEnabledChange = tick()
			end
			if Input.KeyCode == Enum.KeyCode.H then
				HideGui = not HideGui
			end
			if Input.KeyCode == Enum.KeyCode.C and not FindKeyCode(KeysPressed,Enum.KeyCode.LeftShift) then
				game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, not game.StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat))
			end
			if Input.KeyCode == Enum.KeyCode.Space then
				LastValueChange = tick()
				CurrentScrollKeybindNameIndex += 1
				if CurrentScrollKeybindNameIndex == 5 then
					CurrentScrollKeybindNameIndex = 1
				end
				SetScrollKeybindValue = ScrollKeybindNames[CurrentScrollKeybindNameIndex]
				script.Parent.FancyAdjustmentFrame.Lines.Position = UDim2.new(
					(
						(
							(ScrollKeybindValues[SetScrollKeybindValue] - ScrollKeybindValueClamps[SetScrollKeybindValue][1])
								/
								(ScrollKeybindValueClamps[SetScrollKeybindValue][2] - ScrollKeybindValueClamps[SetScrollKeybindValue][1]
								)
						) - 0.5) * -1,
					0,
					0,
					0
				)
			end
		end
		if #KeysPressed == 2 then
			if FindKeyCode(KeysPressed,Enum.KeyCode.LeftShift) and FindKeyCode(KeysPressed,Enum.KeyCode.C) then
				if not IsRunning == true then
					GuiEnabledTable = {}
					for _,v in pairs(script.Parent.Parent:GetChildren()) do
						if (not (string.find(string.lower(v.Name),'chat') or v == script.Parent)) and v.ClassName == 'ScreenGui' then
							GuiEnabledTable[v] = v.Enabled
							v.Enabled = false
						end
					end
					local char = game.Players.LocalPlayer.Character
					SavedCharCFrame = char.HumanoidRootPart.CFrame
					for _, part in ipairs(char:GetDescendants()) do
						if part:IsA("BasePart") then
							part.Anchored = true
						end
					end
					CameraTargetPosition = Camera.CFrame.Position
					CameraCurrentPosition = Camera.CFrame.Position
					CameraTargetRotation = Vector3.new(Camera.CFrame:ToOrientation()) * (180/math.rad(180))
					CameraCurrentRotation = CameraTargetRotation
					Camera.CameraType = Enum.CameraType.Scriptable
					UserInputService.MouseIconEnabled = false
					UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
					LocalPlayer:SetAttribute("CinematicCameraActive", true)
					game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All,false)
				else
					for i,v in pairs(GuiEnabledTable) do
						i.Enabled = v
					end
					local char = game.Players.LocalPlayer.Character
					--
					if SavedCharCFrame then  -- Removed to prevent ragdoll flinging
					--    
					char.HumanoidRootPart.CFrame = SavedCharCFrame	
				end
					for _, part in ipairs(char:GetDescendants()) do
						if part:IsA("BasePart") then
							part.Anchored = false
							part.Velocity = Vector3.zero  -- Zero out velocities to prevent residual flinging
							part.RotVelocity = Vector3.zero
						end
					end
					task.wait(0.05)  -- Brief delay for physics to settle after unanchoring
					Camera.CameraType = Enum.CameraType.Custom
					UserInputService.MouseIconEnabled = true
					UserInputService.MouseBehavior = Enum.MouseBehavior.Default
					LocalPlayer:SetAttribute("CinematicCameraActive", false)
					game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All,true)
				end
				IsRunning = not IsRunning
				local FocalLength = (1/(math.tan((70/(180/math.pi))/2)))/2
				ScrollKeybindValues.FocalLength = FocalLength
				Camera.FieldOfView = 70
			end
		end
	end
end)
Mouse.TargetFilter = Camera
script.Parent.Stop.OnClientEvent:Connect(function()
	IsRunning = false
	RunService:UnbindFromRenderStep('CinematicCamera')
	WheelForwardConnection:Disconnect()
	WheelBackwardConnection:Disconnect()
	Button1DownConnection:Disconnect()
	InputBeganConnection:Disconnect()
	delay(0.04,function()
		for i,v in pairs(GuiEnabledTable) do
			i.Enabled = v
		end
		local char = game.Players.LocalPlayer.Character
		if SavedCharCFrame then  
		char.HumanoidRootPart.CFrame = SavedCharCFrame
	end
		
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Anchored = false
				part.Velocity = Vector3.zero  -- Zero out velocities to prevent residual flinging
				part.RotVelocity = Vector3.zero
			end
		end
		task.wait(0.05)  -- Brief delay for physics to settle after unanchoring
		Camera.CameraType = Enum.CameraType.Custom
		UserInputService.MouseIconEnabled = true
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		LocalPlayer:SetAttribute("CinematicCameraActive", false)
		game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All,true)
		Camera.FieldOfView = 70
	end)
end)