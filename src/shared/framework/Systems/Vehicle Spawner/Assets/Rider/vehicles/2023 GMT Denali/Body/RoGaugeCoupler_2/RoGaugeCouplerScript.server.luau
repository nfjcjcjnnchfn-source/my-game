-- MADE BY NWSPACEK

local coupler = script.Parent

-- ✅ ADDING A PROXIMITY PROMPT FOR UNCOUPLING
local prompt = coupler:FindFirstChild("UncouplePrompt") or Instance.new("ProximityPrompt")
prompt.Name = "UncouplePrompt"
prompt.ActionText = "Uncouple"
prompt.ObjectText = "Coupler"
prompt.KeyboardKeyCode = Enum.KeyCode.U
prompt.RequiresLineOfSight = false
prompt.MaxActivationDistance = 10
prompt.Parent = coupler

local DCCPermissions = game:GetService("ServerScriptService"):FindFirstChild("DCCPermissions")
local function GetPermission()
	return true
end
if DCCPermissions then
	DCCPermissions = require(DCCPermissions)
	function GetPermission(player, action)
		return DCCPermissions.GetPermission(player, action)
	end
end

local Allow = coupler:FindFirstChild("Allow")
local CoupledTo = coupler:FindFirstChild("CoupledTo")
local DelayedTo = coupler:FindFirstChild("DelayedTo")
local remote = coupler:FindFirstChild("ROBLOXInteractionEvent")
local Attachment = coupler:FindFirstChild("Attachment")

if not Allow then
	Allow = Instance.new("BoolValue")
	Allow.Name = "Allow"
	Allow.Value = true
	Allow.Parent = coupler
end
if not CoupledTo then
	CoupledTo = Instance.new("ObjectValue")
	CoupledTo.Name = "CoupledTo"
	CoupledTo.Parent = coupler
end
if not DelayedTo then
	DelayedTo = Instance.new("ObjectValue")
	DelayedTo.Name = "DelayedTo"
	DelayedTo.Parent = coupler
end
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "ROBLOXInteractionEvent"
	remote.Parent = coupler
end
if not Attachment then
	Attachment = Instance.new("Attachment")
	Attachment.Axis = Vector3.new(0, 0, 0)
	Attachment.Parent = coupler
end

local Rod
local RodConnection
local TouchedConnection

local function Recolor()
	if CoupledTo.Value then
		coupler.BrickColor = BrickColor.new("Black")
	elseif DelayedTo.Value then
		coupler.BrickColor = BrickColor.new("Medium stone grey")
	elseif Allow.Value then
		coupler.BrickColor = BrickColor.new("Pearl")
	else
		coupler.BrickColor = BrickColor.new("Bright red")
	end
end
Recolor()

do -- Coupling logic
	local function GetCouplerOwner(otherCoupler)
		local owner = coupler:GetNetworkOwner()
		local otherOwner = otherCoupler:GetNetworkOwner()
		local ownerAuto = coupler:GetNetworkOwnershipAuto()
		local otherOwnerAuto = otherCoupler:GetNetworkOwnershipAuto()

		if coupler:CanSetNetworkOwnership() then
			coupler:SetNetworkOwner(nil)
		end
		if otherCoupler:CanSetNetworkOwnership() then
			coupler:SetNetworkOwner(nil)
		end

		local NewCouplerOwner
		if NewCouplerOwner and otherOwnerAuto then
			NewCouplerOwner = false
		elseif ownerAuto then
			NewCouplerOwner = otherOwner
		elseif otherOwnerAuto then
			NewCouplerOwner = owner
		else
			NewCouplerOwner = owner
		end

		return NewCouplerOwner
	end

	local function RestoreCouplerOwner(NewCouplerOwner)
		if coupler:CanSetNetworkOwnership() then
			if NewCouplerOwner == false then
				coupler:SetNetworkOwnershipAuto()
			else
				coupler:SetNetworkOwner(NewCouplerOwner)
			end
		end
	end

	function RemoveTouchedConnection()
		if TouchedConnection then
			TouchedConnection:disconnect()
			TouchedConnection = nil
		end
	end

	local function Couple(OtherCoupler)
		coupler.CanCollide = false
		OtherCoupler.CanCollide = false

		Rod = Instance.new("RopeConstraint")
		Rod.Name = "RoGaugeRod"
		Rod.Visible = false
		Rod.Length = 0.1
		Rod.Attachment0 = Attachment
		Rod.Attachment1 = OtherCoupler.Attachment
		Rod.Parent = coupler
		CreateRodConnection()

		CoupledTo.Value = OtherCoupler
		OtherCoupler.CoupledTo.Value = coupler
		if coupler:FindFirstChild("CoupleSound") then
			coupler.CoupleSound:Play()
		end
	end

	local function HandleTouched(OtherCoupler)
		if not Allow.Value or CoupledTo.Value then return end
		if OtherCoupler.Name ~= "RoGaugeCoupler" then return end

		local OtherAllow = OtherCoupler:FindFirstChild("Allow")
		local OtherCoupledTo = OtherCoupler:FindFirstChild("CoupledTo")

		if OtherCoupledTo.Value or OtherAllow.Value == false then return end

		local NewCouplerOwner = GetCouplerOwner(OtherCoupler)
		Couple(OtherCoupler)
		RemoveTouchedConnection()
		RestoreCouplerOwner(NewCouplerOwner)
	end

	function AddTouchedConnection()
		if TouchedConnection then return end
		TouchedConnection = coupler.Touched:connect(HandleTouched)
	end

	AddTouchedConnection()
end

do -- Decoupling logic
	local function DelayCouplers()
		local OtherCoupler = CoupledTo.Value
		OtherCoupler.DelayedTo.Value = coupler
		DelayedTo.Value = CoupledTo.Value

		local s = Instance.new("SpringConstraint")
		s.Name = "RoGaugeSpring"
		s.Damping = 0
		s.MaxForce = 0
		s.Stiffness = 0
		s.Visible = false
		s.Attachment0 = Attachment
		s.Attachment1 = OtherCoupler.Attachment
		s.Parent = coupler

		CoupledTo.Value = nil
		OtherCoupler.CoupledTo.Value = nil
	end

	local function Decouple()
		coupler.CanCollide = true
		Allow.Value = false
		if CoupledTo.Value then
			local OtherCoupler = CoupledTo.Value
			if OtherCoupler:FindFirstChild("RoGaugeRod") then
				OtherCoupler.RoGaugeRod:Destroy()
			end
			if OtherCoupler:FindFirstChild("Allow") then
				OtherCoupler.Allow.Value = false
			end
			if OtherCoupler:FindFirstChild("CoupledTo") then
				OtherCoupler.CoupledTo.Value = nil
			end
			if coupler:FindFirstChild("DecoupleSound") then
				coupler.DecoupleSound:Play()
			end
		end
		if RodConnection then
			RodConnection:Disconnect()
			RodConnection = nil
		end
		if Rod then
			Rod:Destroy()
		end
		Recolor()
		CoupledTo.Value = nil
		if DelayedTo.Value then
			local OtherCoupler = DelayedTo.Value
			local Halflength = OtherCoupler.Size.Z/2 + coupler.Size.Z/2
			while (OtherCoupler.Position - coupler.Position).magnitude < Halflength*1.5 and DelayedTo.Value == OtherCoupler do
				wait()
			end
			if OtherCoupler:FindFirstChild("RoGaugeSpring") then
				OtherCoupler.RoGaugeSpring:Destroy()
			end
			if coupler:FindFirstChild("RoGaugeSpring") then
				coupler.RoGaugeSpring:Destroy()
			end
			DelayedTo.Value = nil
			Allow.Value = true
			Recolor()
		end
		AddTouchedConnection()
	end

	local function HandlePlayerInput(player)
		if not GetPermission(player, "Coupling") then return end

		if CoupledTo.Value then
			DelayCouplers()
			Recolor()
		elseif DelayedTo.Value then
			if coupler:FindFirstChild("RoGaugeSpring") then
				coupler.RoGaugeSpring:Destroy()
			end
			DelayedTo.Value = nil
			Allow.Value = false
			Recolor()
		else
			Allow.Value = not Allow.Value
			if Allow.Value then
				AddTouchedConnection()
			else
				RemoveTouchedConnection()
			end
			Recolor()
		end
	end

	remote.OnServerEvent:connect(HandlePlayerInput)

	local MarketplaceService = game:GetService("MarketplaceService")
	local gamepassId = 1350929395 -- 🔁 Replace this with your actual Gamepass ID

	prompt.Triggered:Connect(function(player)
		local success, hasPass = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gamepassId)
		end)

		if success and hasPass then
			HandlePlayerInput(player)
		else
			warn(player.Name .. " tried to uncouple but doesn't own the Truck Gamepass.")
		end
	end)


	function CreateRodConnection()
		if RodConnection then return end
		RodConnection = Rod.AncestryChanged:connect(function(parent, parento)
			if not parento then
				RodConnection:Disconnect()
				RodConnection = nil
				Decouple()
			end
		end)
	end

	local function GetRod()
		if Rod then return end
		if CoupledTo.Value then
			Rod = CoupledTo.Value:FindFirstChild("RoGaugeRod")
			if Rod then
				CreateRodConnection()
			end
		end
	end

	local function CoupledToChanged()
		if CoupledTo.Value then
			GetRod()
			Recolor()
		else
			Decouple()
		end
	end

	CoupledTo.Changed:connect(CoupledToChanged)
end
