local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local sin,cos,pi=math.sin,math.cos,math.pi
local up=V(0,1,0)
local terrain=workspace.Terrain
local function smooth(x)
    x=math.clamp(x,0,1)
    return x*x*(3-2*x)
end
local function basis(a,p,s)
    local d=V(cos(a)*cos(p),-sin(p),s*sin(a)*cos(p))
    local u=d:Cross(up).Unit
    return CF.fromMatrix(Vector3.zero,d,u,d:Cross(u))
end
local restA=math.atan(.344)
local restP=math.atan(.27/math.sqrt(1+.344^2))
local function motion(state,t)
    if state=="Away" then return Vector3.zero,pi,0,1 end
    if state=="Depart" then
        local x=math.min(t,8)
        local steer=smooth(x/2.3)
        local power=smooth((x-.64)/1.45)
        local distance=x*x*1.46
        return V(distance,0,-6*steer),pi+.38*sin(pi*steer),power,smooth((x-5.3)/2.7)
    end
    if state=="Return" then
        local x=math.min(t,11)
        local a=pi*smooth((x-5)/6)
        local forward=72*(1-smooth(x/5))
        return V(forward-9*sin(a),0,-9*(1+cos(a))),a,1-smooth((x-8.28)/1.45),1-smooth(x/1.7)
    end
    return Vector3.zero,pi,0,0
end
local function mark(p,offset)
    local a=Instance.new("Attachment")
    a.Position=offset
    a.Parent=p
    return a
end
local function effect(folder,pos)
    for j=1,6 do
        local drop=Instance.new("Part")
        drop.Shape=Enum.PartType.Ball
        drop.Size=V(.071,.1,.071)
        drop.Color=Color3.fromRGB(208,248,255)
        drop.Material=Enum.Material.SmoothPlastic
        drop.Anchored=true
        drop.CanTouch=false
        drop.CanCollide=false
        drop.CanQuery=false
        drop.CastShadow=false
        drop.Transparency=.2
        drop.Position=pos
        drop.Parent=folder
        local d=V(sin(j*2.4)*.45,.16+.27*math.random(),cos(j*2.4)*.45)
        Tween:Create(drop,TweenInfo.new(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=pos+d}):Play()
        task.delay(.18,function()
            if drop.Parent then
                Tween:Create(drop,TweenInfo.new(.2,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=pos+V(d.X*1.6,-.05,d.Z*1.6),Transparency=1}):Play()
            end
        end)
        Debris:AddItem(drop,.42)
    end
    local ring=Instance.new("Part")
    ring.Anchored=true
    ring.CanCollide=false
    ring.CanQuery=false
    ring.CanTouch=false
    ring.Transparency=1
    ring.Size=V(.4,.02,.4)
    ring.Position=pos+V(0,.045,0)
    ring.Parent=folder
    local gui=Instance.new("SurfaceGui")
    gui.Face=Enum.NormalId.Top
    gui.CanvasSize=Vector2.new(96,96)
    gui.Parent=ring
    local circle=Instance.new("Frame")
    circle.Size=UDim2.fromScale(.9,.9)
    circle.Position=UDim2.fromScale(.05,.05)
    circle.BackgroundTransparency=1
    circle.Parent=gui
    Instance.new("UICorner",circle).CornerRadius=UDim.new(1,0)
    local edge=Instance.new("UIStroke",circle)
    edge.Color=Color3.fromRGB(212,251,255)
    edge.Thickness=2
    edge.Transparency=.31
    Tween:Create(ring,TweenInfo.new(.74),{Size=V(2.5,.02,2.5)}):Play()
    Tween:Create(edge,TweenInfo.new(.74),{Transparency=1}):Play()
    Debris:AddItem(ring,.8)
end
local function bind(boat)
    local hull=boat.PrimaryPart
    local home=boat:GetAttribute("Home")
    local folder=Instance.new("Folder")
    folder.Name="SkiffSpray"
    folder.Parent=workspace
    local pieces,arms,trails={},{},{}
    for _,s in ipairs({-1,1}) do
        local lock=boat:FindFirstChild(s==1 and "OarlockLeft" or "OarlockRight",true)
        local pivot=home:PointToObjectSpace(lock.Position)
        arms[s]={pivot=pivot,inv=basis(restA,restP,s):Inverse(),lock=lock}
        local tr=Instance.new("Trail")
        tr.Attachment0=mark(hull,V(2.7,-.29,s*1.47))
        tr.Attachment1=mark(hull,V(3.58,-.29,s*1.87))
        tr.Color=ColorSequence.new(Color3.fromRGB(203,245,248))
        tr.Transparency=NumberSequence.new(.58,1)
        tr.Lifetime=1.05
        tr.MinLength=.14
        tr.Enabled=false
        tr.Parent=hull
        table.insert(trails,tr)
    end
    for _,p in ipairs(boat:GetDescendants()) do
        if p:IsA("MeshPart") then
            local side
            for s,arm in pairs(arms) do
                if p==arm.lock or p:IsDescendantOf(arm.lock) then side=s end
            end
            table.insert(pieces,{p=p,rest=home:ToObjectSpace(p.CFrame),side=side})
        end
    end
    local state,epoch="Docked",time()
    local testing=false
    local function set(nextState)
        if nextState=="Depart" or nextState=="Return" or nextState=="Docked" or nextState=="Away" then
            state,epoch=nextState,time()
            for _,a in pairs(arms) do a.wet=false end
            for _,tr in ipairs(trails) do tr:Clear() end
        end
    end
    local event=boat:GetAttributeChangedSignal("Voyage"):Connect(function()
        testing=false
        set(boat:GetAttribute("Voyage"))
    end)
    set(boat:GetAttribute("Voyage"))
    local prompt
    if Run:IsStudio() then
        local handle=mark(hull,V(0,1,-1.55))
        prompt=Instance.new("ProximityPrompt")
        prompt.ActionText="Проверить греблю"
        prompt.ObjectText="Skiff V3"
        prompt.MaxActivationDistance=15
        prompt.RequiresLineOfSight=false
        prompt.Parent=handle
        prompt.Triggered:Connect(function()
            if state=="Docked" then testing=true set("Depart") end
        end)
    end
    local last=0
    local hidden=false
    local frame=Run.RenderStepped:Connect(function()
        local now=time()
        local t=now-epoch
        if state=="Depart" and t>=8 then set("Away") t=0
        elseif testing and state=="Away" and t>=1 then set("Return") t=0
        elseif state=="Return" and t>=11 then testing=false set("Docked") t=0 end
        if prompt then prompt.Enabled=state=="Docked" end
        if hidden and state=="Away" then return end
        local camera=workspace.CurrentCamera
        if not camera then return end
        local distance=(camera.CFrame.Position-home.Position).Magnitude
        if distance>220 and now-last<.35 or distance>95 and now-last<.05 then return end
        last=now
        local offset,heading,w,fade=motion(state,t)
        hidden=fade>=1
        local phase=(t-.9)*2*pi/1.4
        local wave=math.min(terrain.WaterWaveSize,.24)
        local clock=now*math.clamp(terrain.WaterWaveSpeed/7,.4,2)
        local bob=wave*(.54*sin(1.64*clock)+.23*sin(2.67*clock+.5))-.045*w*sin(phase)
        local pos=home.Position+offset+V(0,bob,0)
        local cf=CF(pos)*A(0,heading,0)*A(wave*.21*sin(1.83*clock),0,wave*.14*sin(1.6*clock)+.017*w*sin(phase))
        for _,tr in ipairs(trails) do tr.Enabled=w>.55 and fade<.75 and distance<150 end
        for s,arm in pairs(arms) do
            local a=restA+w*(1.46+.56*cos(phase)-restA)
            local p=restP+w*(.37+.16*sin(phase)-restP)
            local b=basis(a,p,s)
            local turn=b*A(-s*w*(.25+.56*sin(phase)),0,0)*arm.inv
            arm.cf=cf*CF(arm.pivot)*turn*CF(-arm.pivot)
            local tip=cf:PointToWorldSpace(arm.pivot+b.RightVector*4.35)
            local wet=tip.Y<home.Position.Y
            if wet and not arm.wet and w>.65 and fade<.42 and distance<100 then
                effect(folder,V(tip.X,home.Position.Y,tip.Z))
                if s==1 then
                    local sound=hull:FindFirstChild("Stroke")
                    if sound and sound.SoundId~="" then sound:Play() end
                end
            end
            arm.wet=wet
        end
        for _,item in ipairs(pieces) do
            item.p.LocalTransparencyModifier=fade
            if fade<1 then item.p.CFrame=(item.side and arms[item.side].cf or cf)*item.rest end
        end
    end)
    boat.AncestryChanged:Wait()
    frame:Disconnect()
    event:Disconnect()
    folder:Destroy()
end
while true do
    local decor=workspace:FindFirstChild("Decor")
    local w=decor and decor:FindFirstChild("DecorW2")
    local pier=w and w:FindFirstChild("SunsetPier")
    local boat=pier and pier:FindFirstChild("SkiffV3Display",true)
    if boat and boat.PrimaryPart and boat:GetAttribute("Home") and #boat:GetDescendants()>=15 then
        bind(boat)
    end
    task.wait(.5)
end
