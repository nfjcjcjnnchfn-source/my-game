local run = game:GetService("RunService")
local gear = {}
local count = 116
local models = {}
local localModel,localTravel
local stations = {9.82384,6.77030,4.28818,1.23463,-1.24744,-4.30103,-6.78315,-9.83670}
local cameraControl = require(script.Parent:WaitForChild("CameraController"))
local tau = math.pi * 2

function gear.layout(rig,points,height)
	for side,index in ipairs({"L","R"}) do
		local mesh = rig["chassis"..index]
		local root = mesh and mesh:FindFirstChild("Chassis"..index.."_Root")
		for i=1,8 do
			local joint = root and root:FindFirstChild("Suspension_"..index..(i-1))
			local z = joint and joint.CFrame.Position.Y or stations[i]
			points[#points+1] = Vector3.new(side == 1 and -5.53924 or 5.53924,height - 3,-z)
		end
	end
	return 5.53924,9.837
end

function gear.setDriver(model,travel)
	localModel,localTravel = model,travel
end

local function wheel(side,bone,radius)
	if not bone then return false end
	table.insert(side.wheels,{bone=bone,radius=radius})
	return true
end

local function build(model,name)
	local belt = model:FindFirstChild("Track"..name)
	local frame = model:FindFirstChild("Chassis"..name)
	local chain = belt and belt:FindFirstChild("Track"..name.."_Root")
	local base = frame and frame:FindFirstChild("Chassis"..name.."_Root")
	if not chain or not base then return end
	local side = {
		belt=belt,frame=frame,chain=chain,base=base,wheels={},arms={},levels={},targets={},
		links={},rest={},path={},linear={},quadratic={},cubic={},lengths={},angles={},offsets={},travel=0,phase=0,
		x=name=="L" and -5.53924 or 5.53924,first=name=="L" and 0 or 8,
		attribute="Track"..name.."Broken",indexKey="Track"..name.."BreakIndex"
	}
	for i=1,8 do
		local key = name..(i-1)
		local joint = base:FindFirstChild("Suspension_"..key)
		if not joint or not wheel(side,joint:FindFirstChild("Wheel_"..key),1.048) then return end
		side.arms[i],side.levels[i],side.targets[i] = joint,0,0
	end
	for i=0,5 do
		local label = (i==0 or i==5) and "End_" or "Roller_"
		if not wheel(side,base:FindFirstChild(label..name..i),i==0 and 1.35 or (i==5 and 1.46 or 0.539)) then return end
	end
	local length = 0
	for i=1,count do
		local link = chain:FindFirstChild(string.format("Link_%s_%03d",name,i-1))
		if not link then return end
		local p = link.CFrame.Position
		side.links[i],side.rest[i],side.path[i] = link,p,p
		if i>1 then length = length + (p-side.rest[i-1]).Magnitude end
		side.offsets[i] = length
	end
	for i=1,count do
		local tangent = side.rest[i%count+1]-side.rest[(i-2)%count+1]
		side.angles[i] = math.atan2(tangent.Z,tangent.Y)
	end
	side.length = length + (side.rest[1]-side.rest[count]).Magnitude
	return side
end

local function sampleGround(side,item)
	local cf = item.root.CFrame
	local ray = -cf.UpVector * 4.1
	local y = Vector3.new(side.x,-0.25,0)
	for i=1,8 do
		local origin = cf:PointToWorldSpace(y-Vector3.new(0,0,stations[i]))
		local hit = workspace:Raycast(origin,ray,item.params)
		side.targets[i] = hit and math.clamp(2.75-hit.Distance,-0.55,0.65) or -0.55
	end
end

local function lift(side,y)
	local values = side.levels
	if y >= stations[1] then return values[1]*math.clamp((12.6-y)/2.77616,0,1) end
	if y <= stations[8] then return values[8]*math.clamp((y+12.15)/2.3133,0,1) end
	for i=2,8 do
		if y >= stations[i] then
			local t = (stations[i-1]-y)/(stations[i-1]-stations[i])
			t = t*t*(3-2*t)
			return values[i-1]+(values[i]-values[i-1])*t
		end
	end
	return 0
end

local function shape(side,sag)
	local path = side.path
	local length = 0
	for i=1,count do
		local p = side.rest[i]
		local h = -p.Z
		local shift = 0
		if h < 2.4 then
			shift = lift(side,p.Y)
		elseif h > 4.1 and math.abs(p.Y)<11.95 then
			local s = math.sin((p.Y+8.312)*math.pi/5.536)
			shift = -sag*s*s*math.clamp((11.95-math.abs(p.Y))*0.6,0,1)
		end
		local q = p-Vector3.new(0,0,shift)
		path[i] = q
		if i>1 then length=length+(q-path[i-1]).Magnitude end
		side.lengths[i] = length
	end
	side.total = length+(path[1]-path[count]).Magnitude
	side.lengths[count+1] = side.total
	for i=1,count do
		local a,b = path[(i-2)%count+1],path[i]
		local c,d = path[i%count+1],path[(i+1)%count+1]
		local m,n = (c-a)*0.5,(d-b)*0.5
		local q = c-b
		side.linear[i],side.quadratic[i],side.cubic[i] = m,q*3-m*2-n,m+n-q*2
	end
end

local function place(side,i,p,dir)
	local angle = math.atan2(dir.Z,dir.Y)-side.angles[i]
	side.links[i].Transform = CFrame.new(p-side.rest[i])*CFrame.Angles(angle,0,0)
end

local function beltPose(side)
	local cursor = 1
	local points,lengths = side.path,side.lengths
	local ratio = side.total/side.length
	for i=1,count do
		local s = ((side.phase+side.offsets[i])%side.length)*ratio
		if s<lengths[cursor] then cursor=1 end
		while cursor<count and lengths[cursor+1]<=s do cursor=cursor+1 end
		local t = (s-lengths[cursor])/math.max(0.0001,lengths[cursor+1]-lengths[cursor])
		local b = points[cursor]
		local m,u,v = side.linear[cursor],side.quadratic[cursor],side.cubic[cursor]
		local p = b+(m+(u+v*t)*t)*t
		place(side,i,p,m+u*(2*t)+v*(3*t*t))
	end
end

local function brokenPose(side,item,dt)
	local requested = tonumber(item.model:GetAttribute(side.indexKey))
	local gap = requested and math.clamp(math.floor(requested),0,count-1) or (side.free and side.gap)
	if not gap then
		local front = -math.huge
		for i=1,count do
			local y = side.rest[i].Y+side.links[i].Transform.Position.Y
			if y>front then front,gap=y,i-1 end
		end
	end
	local chain = side.free
	if not chain or side.gap ~= gap then
		chain = {}
		side.free,side.gap,side.fall = chain,gap,0
		for j=1,count do
			local i=(gap+j-1)%count+1
			local p=side.rest[i]+side.links[i].Transform.Position
			chain[j]={p=p,prev=p,index=i,base=p}
		end
	end
	side.fall = side.fall+dt
	local speed = item.root.AssemblyLinearVelocity.Magnitude
	if side.fall>3 and speed<0.08 and not side.wake then return end
	side.wake=false
	local cf = item.root.CFrame
	local step = math.min(dt,1/30)
	local down = cf:VectorToObjectSpace(-Vector3.yAxis*workspace.Gravity)
	local accel = Vector3.new(0,down.Z,-down.Y)*(step*step)
	for j,node in ipairs(chain) do
		local p=node.p
		local distance=math.min(j-1,count-j)
		local bottom=-node.base.Z<0.85
		local w = math.clamp((15-distance)/6,0,1)
		node.weight=w
		if bottom then
			node.weight=0
			local split = (j<count/2 and 1 or -1)*0.45*math.max(0,1-distance/10)*(1-math.exp(-side.fall*7))
			node.p=Vector3.new(p.X,node.base.Y-split,-0.24-lift(side,node.base.Y))
		elseif w>0 then
			local velocity=(p-node.prev)*math.exp(-4*step)
			node.p=p+(velocity+accel)*w
			node.prev=p
		else
			local u = math.sin((node.base.Y+8.312)*math.pi/5.536)
			local drop = -node.base.Z>4.1 and math.abs(node.base.Y)<11.95 and 0.21*u*u*(1-math.exp(-side.fall*6)) or 0
			node.p=node.base+Vector3.new(0,0,drop)
		end
	end
	local pitch=side.length/count
	for pass=1,6 do
		for j=1,count-1 do
			local a,b=chain[j],chain[j+1]
			local w=a.weight+b.weight
			if w>0 then
				local delta=b.p-a.p
				local stretch=delta*(1-pitch/math.max(0.0001,delta.Magnitude))/w
				a.p=a.p+stretch*a.weight
				b.p=b.p-stretch*b.weight
			end
		end
		for j,node in ipairs(chain) do
			if node.weight>0 then
				local p=node.p
				local z=math.min(p.Z,-0.24-lift(side,p.Y))
				for _,disk in ipairs(side.wheels) do
					local center=disk.center
					local y=p.Y-center.Y
					local h=z-center.Z
					local r=disk.radius+0.006
					local sq=y*y+h*h
					if sq<r*r and sq>0.000001 then
						local k=r/math.sqrt(sq)
						p=Vector3.new(p.X,center.Y+y*k,center.Z+h*k)
						z=p.Z
					end
				end
				node.p=Vector3.new(p.X,p.Y,z)
			end
		end
	end
	for j,node in ipairs(chain) do
		place(side,node.index,node.p,chain[math.min(j+1,count)].p-chain[math.max(1,j-1)].p)
	end
end

local function updateSide(side,item,dt,previous,near,probe)
	local root=item.root
	local cf=root.CFrame
	local moved=0
	if previous then
		local offset=Vector3.new(side.x,0,0)
		local delta=cf:PointToWorldSpace(offset)-previous:PointToWorldSpace(offset)
		if delta.Magnitude<math.max(4,dt*75) then moved=delta:Dot((cf.LookVector+previous.LookVector)*0.5) end
	end
	if math.abs(moved)<0.00008 then moved=0 end
	local broken=item.model:GetAttribute(side.attribute)==true
	if broken then moved=0 end
	if probe then sampleGround(side,item) end
	local travel=item.model==localModel and localTravel
	local gain=1-math.exp(-math.min(dt,0.12)*27)
	local changed=not side.total or side.broken~=broken
	side.broken=broken
	for i=1,8 do
		local target=travel and travel[side.first+i] or side.targets[i]
		target=math.clamp(target or 0,-0.55,0.65)
		local old=side.levels[i]
		local nextValue=old+(target-old)*gain
		if math.abs(target-nextValue)<0.0004 then nextValue=target end
		if math.abs(nextValue-old)>0.0001 then
			side.levels[i]=nextValue
			side.arms[i].Transform=CFrame.new(0,0,-nextValue)
			changed=true
		end
	end
	local speed=math.abs(moved)/math.max(dt,0.001)
	side.speed=(side.speed or 0)+(speed-(side.speed or 0))*(1-math.exp(-dt*9))
	local sag=broken and 0.33 or 0.10-0.065*math.min(1,side.speed/36)
	if not side.sag or math.abs(sag-side.sag)>0.001 then side.sag=sag changed=true end
	if not changed and moved==0 and not broken and not side.dirty then return end
	side.travel=side.travel+moved
	side.phase=side.travel%side.length
	for i,disk in ipairs(side.wheels) do
		if moved~=0 then disk.bone.Transform=CFrame.Angles((side.travel/disk.radius)%tau,0,0) end
		if broken then
			disk.center=i<=8 and side.arms[i].CFrame.Position-Vector3.new(0,0,side.levels[i]) or disk.bone.CFrame.Position
		end
	end
	if not near and not broken then side.dirty=true return end
	if changed or side.dirty then shape(side,side.sag) end
	side.dirty=false
	if broken then
		side.wake=changed
		brokenPose(side,item,dt)
	else
		side.free=nil
		beltPose(side)
	end
end

local function update(dt)
	local camera=workspace.CurrentCamera
	if not camera then return end
	for model,item in pairs(models) do
		local root=item.root
		if not root or root.Parent~=model then
			item.root=model:FindFirstChild("RootPart")
			item.left,item.right,item.previous=nil,nil,nil
		else
			item.elapsed=item.elapsed+dt
			item.retry=item.retry-dt
			local distance=(camera.CFrame.Position-root.Position).Magnitude*math.clamp(camera.FieldOfView/70,0.2,1.3)
			local mine=model==localModel
			local period=mine and 0 or (distance<120 and 0 or (distance<280 and 1/30 or 1/12))
			if item.elapsed>=period then
				local _,visible=camera:WorldToViewportPoint(root.Position)
				local draw=(mine and not cameraControl.isScoped()) or (not mine and (visible or distance<50) and distance<520)
				if draw then
					if item.retry<=0 then
						if not item.left or item.left.chain.Parent~=item.left.belt or item.left.belt.Parent~=model or item.left.frame.Parent~=model then item.left=build(model,"L") end
						if not item.right or item.right.chain.Parent~=item.right.belt or item.right.belt.Parent~=model or item.right.frame.Parent~=model then item.right=build(model,"R") end
						if not item.left or not item.right then item.retry=0.4 end
					end
					local probe=not mine and distance<235 and item.probe>=0.075
					if probe then item.probe=0 end
					if item.left then updateSide(item.left,item,item.elapsed,item.previous,distance<315 or mine,probe) end
					if item.right then updateSide(item.right,item,item.elapsed,item.previous,distance<315 or mine,probe) end
				end
				item.previous=root.CFrame
				item.elapsed=0
			end
			item.probe=item.probe+dt
		end
	end
end

function gear.start()
	local vehicles=workspace:WaitForChild("Vehicles")
	local function register(model)
		if not model:IsA("Model") or model:GetAttribute("VehicleId")~="GB140_Champion" then return end
		local params=RaycastParams.new()
		params.FilterDescendantsInstances={model}
		params.IgnoreWater=true
		params.RespectCanCollide=true
		models[model]={model=model,elapsed=0,retry=0,probe=1,params=params}
	end
	vehicles.ChildAdded:Connect(register)
	vehicles.ChildRemoved:Connect(function(model)models[model]=nil end)
	for _,model in ipairs(vehicles:GetChildren())do register(model) end
	run:BindToRenderStep("ChampionRunningGear",Enum.RenderPriority.Camera.Value+5,update)
end

return gear