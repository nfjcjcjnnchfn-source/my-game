local players = game:GetService("Players")
local run = game:GetService("RunService")
local player = players.LocalPlayer
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.RespectCanCollide = true
local axis = Vector3.new(1,0,0)
local gold = Color3.fromRGB(255,218,72)
local peak = Color3.fromRGB(255,241,155)
local mint = Color3.fromRGB(170,255,218)
local lit, cache = {}, {}
local character, body, root, joint, drive, lane, section
local sign, age, initial, previous = 0,0,0,nil
local function smooth(x)
    x = math.clamp(x,0,1)
    return x*x*(3-2*x)
end

local function fade(dt)
    local blend = 1-math.exp(-dt*20)
    for mesh,light in pairs(lit) do
        if not mesh.Parent then
            lit[mesh] = nil
        else
            light.level = light.level+(light.target-light.level)*blend
            if light.target==0 and light.level<0.009 then
                mesh.Color = light.base
                lit[mesh] = nil
            else
                local u = light.level
                if u<0.22 then
                    mesh.Color = light.base:Lerp(mint,u/0.22)
                elseif u<0.84 then
                    mesh.Color = mint:Lerp(gold,(u-0.22)/0.62)
                else
                    mesh.Color = gold:Lerp(peak,(u-0.84)/0.16)
                end
                light.target=0
            end
        end
    end
end

local function shine(mesh,u)
    if not mesh or not mesh.Parent or u<=0 then return end
    local light = lit[mesh]
    if not light then
        light = {base=mesh.Color,level=0}
        lit[mesh] = light
    end
    light.target=u
end

local function scan(model)
    if not model then return end
    local base = model:FindFirstChild("ConveyorMiddle") or model:FindFirstChild("ConveyorEdge")
    if not base then return end
    local item = cache[model]
    if not item or item.base~=base or not item.ready then
        local key = base.Name.."_"
        local strip = base:FindFirstChild(key.."Lights")
        local arrows = {}
        if base.Name=="ConveyorMiddle" then
            for i=1,8 do
                local mesh=base:FindFirstChild(key..string.format("Arrow%02d",i))
                if mesh then arrows[#arrows+1]=mesh end
            end
        end
        item = {base=base,strip=strip,arrows=arrows,ready=strip and (#arrows==8 or base.Name=="ConveyorEdge")}
        cache[model] = item
    end
    return item
end

local nearby = {}
local function wave(x)
    for _,model in ipairs(nearby) do
        local item=scan(model)
        if item then
            for _,mesh in ipairs(item.arrows) do
                local d=(mesh.Position.X-x)*sign
                shine(mesh,smooth((17-math.abs(d-3))/11))
            end
            local d=math.abs(item.base.Position.X-x)-item.base.Size.Z*0.5
            shine(item.strip,0.89*smooth((13-d)/16))
        end
    end
end

local function selectSection(model)
    if section==model then return end
    section=model
    table.clear(nearby)
    table.clear(cache)
    local index=model:GetAttribute("Index")
    if not index then return end
    for _,child in ipairs(lane:GetChildren()) do
        local k=child:GetAttribute("Index")
        if k and math.abs(k-index)<=1 then nearby[#nearby+1]=child end
    end
end

local function stop(brake)
    if drive then
        drive:Destroy()
        joint:Destroy()
        drive,joint=nil,nil
        if brake and root and root.Parent and not root.Anchored and body and body.Health>0 and not body.Sit then
            local v=root.AssemblyLinearVelocity
            local desired=body.MoveDirection.X*body.WalkSpeed
            if v.X*sign>math.max(0,desired*sign) then
                root.AssemblyLinearVelocity=v+axis*(desired-v.X)
            end
        end
    end
    lane,section,previous=nil,nil,nil
    table.clear(nearby)
    table.clear(cache)
end

local function start(track,dir)
    lane,sign,age=track,dir,0
    initial=math.clamp(root.AssemblyLinearVelocity.X*dir,-body.WalkSpeed,body.WalkSpeed)
    joint=Instance.new("Attachment")
    joint.Name="ValleyRide"
    joint.Parent=root
    drive=Instance.new("LinearVelocity")
    drive.Name="ValleyDrive"
    drive.Attachment0=joint
    drive.RelativeTo=Enum.ActuatorRelativeTo.World
    drive.VelocityConstraintMode=Enum.VelocityConstraintMode.Line
    drive.LineDirection=axis*dir
    drive.LineVelocity=initial
    drive.ForceLimitsEnabled=true
    drive.MaxForce=root.AssemblyMass*2400
    drive.Parent=root
end

local function contact()
    if not body or not root or not root.Parent or not body.Parent or root.Anchored or body.Health<=0 or body.Sit or body.PlatformStand then return end
    local pos=root.Position
    if pos.X<285 or pos.X>1312 or pos.Z < -145 or pos.Z > -121 or pos.Y<5 or pos.Y>22 then return end
    local state=body:GetState()
    if state~=Enum.HumanoidStateType.Running and state~=Enum.HumanoidStateType.Landed and state~=Enum.HumanoidStateType.RunningNoPhysics then return end
    if body.FloorMaterial==Enum.Material.Air then return end
    local folder=workspace:FindFirstChild("World1Conveyors")
    if not folder then return end
    local h=body.HipHeight+root.Size.Y*0.5
    if body.RigType==Enum.HumanoidRigType.R6 then
        local leg=character:FindFirstChild("Left Leg")
        h=h+(leg and leg.Size.Y or 2)
    end
    ray.CollisionGroup=root.CollisionGroup
    local hit=workspace:Raycast(root.Position,Vector3.new(0,-h-0.48,0),ray)
    if not hit or hit.Normal.Y<0.7 or hit.Distance<h-0.55 then return end
    local base=hit.Instance
    if base.Name:sub(-5)=="_Belt" then base=base.Parent end
    if not base or (base.Name~="ConveyorMiddle" and base.Name~="ConveyorEdge") then return end
    local model=base.Parent
    local track=model and model.Parent
    if not track or track.Parent~=folder then return end
    if track.Name~="Forward" and track.Name~="Return" then return end
    local p=base.CFrame:PointToObjectSpace(hit.Position)
    local radius=base.Size.X*0.402
    if math.abs(p.X)>radius or math.abs(p.Z)>base.Size.Z*0.5+0.01 then return end
    local dir=track.Name=="Forward" and 1 or -1
    local along=(root.Position.X-base.Position.X)*dir
    local remaining=base.Size.Z*0.5-along
    if model.Name~="End" then
        remaining=model:GetAttribute("Index")==24 and remaining+base.Size.X or 40
    end
    return track,model,dir,radius-math.abs(p.X),remaining
end

local function step(dt)
    if character~=player.Character then
        stop(false)
        character=player.Character
        body,root=nil,nil
        ray.FilterDescendantsInstances=character and {character} or {}
    end
    if not character or not character.Parent then
        if drive then stop(false) end
        return
    end
    if not root or not root.Parent or not body or not body.Parent then
        if drive then stop(false) end
        root=character:FindFirstChild("HumanoidRootPart")
        body=character:FindFirstChildOfClass("Humanoid")
    end
    local track,model,dir,margin,remaining=contact()
    if previous and root and (root.Position-previous).Magnitude>math.max(24,dt*260) then stop(true) end
    if not track then
        if drive then stop(true) end
        return
    end
    if lane~=track or not drive or drive.Parent~=root then
        if drive then stop(true) end
        start(track,dir)
    end
    selectSection(model)
    previous=root.Position
    age=age+math.min(dt,0.05)
    local speed=body.WalkSpeed>=69.9 and 190 or 150
    local cross=math.abs(body.MoveDirection.Z)
    local ease=math.min(smooth(remaining/15),1-cross*(1-smooth(margin/2.7)))
    local target=body.WalkSpeed+(speed-body.WalkSpeed)*ease
    drive.LineVelocity=initial+(target-initial)*smooth(age/0.35)
    wave(root.Position.X)
end

local connection=run.PreSimulation:Connect(function(dt)
    step(dt)
    if next(lit) then fade(dt) end
end)
local removing=player.CharacterRemoving:Connect(function(char)
    if character==char then stop(false) body,root=nil,nil end
end)
script.Destroying:Connect(function()
    connection:Disconnect()
    removing:Disconnect()
    stop(true)
    for mesh,light in pairs(lit) do
        if mesh.Parent then mesh.Color=light.base end
    end
end)