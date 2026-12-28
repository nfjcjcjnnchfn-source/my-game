local Player=game:GetService("Players").LocalPlayer
local Shared=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Market=game:GetService("MarketplaceService")
local UIS=game:GetService("UserInputService")
local H=Shared:WaitForChild("Harbor")
local net=H:WaitForChild("Channel")
local C=require(H:WaitForChild("Config"))
local animate=(function()
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local V=Vector3.new
local sin,cos,pi=math.sin,math.cos,math.pi
local up=V(0,1,0)
local terrain=workspace.Terrain
local function smooth(x)
    x=math.clamp(x,0,1)
    return x*x*(3-2*x)
end
local function fadeCurve(x)
    x=math.clamp(x,0,1)
    return x*x*x*(x*(x*6-15)+10)
end
local function basis(a,p,s)
    local d=V(cos(a)*cos(p),-sin(p),s*sin(a)*cos(p))
    local u=d:Cross(up).Unit
    return CFrame.fromMatrix(Vector3.zero,d,u,d:Cross(u))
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
        return V(distance,0,-6*steer),pi+.38*sin(pi*steer),power,fadeCurve((x-4.6)/3.4)
    end
    if state=="Return" then
        local x=math.min(t,11)
        local a=pi*smooth((x-5)/6)
        local forward=72*(1-smooth(x/5))
        return V(forward-9*sin(a),0,-9*(1+cos(a))),a,1-smooth((x-8.28)/1.45),1-fadeCurve(x/2.85)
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
return function(template,base,level,getTrip)
    local boat=template:Clone()
    local hull=boat.PrimaryPart
    local home=base*CFrame.new(0,0,level==1 and 0 or 1.75)
    boat:PivotTo(home)
    boat.Name="PersonalShip"
    local born=workspace:GetServerTimeNow()
    local folder=Instance.new("Folder")
    folder.Name="SkiffSpray"
    folder.Parent=workspace
    local pieces,arms,trails={},{},{}
    local owned={folder}
    local function own(obj)
        table.insert(owned,obj)
        return obj
    end
    for _,s in ipairs({-1,1}) do
        local lock=boat:FindFirstChild(s==1 and "OarlockLeft" or "OarlockRight",true)
        if lock then
            local pivot=home:PointToObjectSpace(lock.Position)
            arms[s]={pivot=pivot,inv=basis(restA,restP,s):Inverse(),lock=lock}
        end
        local tr=own(Instance.new("Trail"))
        tr.Attachment0=own(mark(hull,hull.CFrame:PointToObjectSpace(home:PointToWorldSpace(V(hull.Size.X*.28,.09,s*hull.Size.Z*.33)))))
        tr.Attachment1=own(mark(hull,hull.CFrame:PointToObjectSpace(home:PointToWorldSpace(V(hull.Size.X*.36,.12,s*hull.Size.Z*.44)))))
        tr.Color=ColorSequence.new(Color3.fromRGB(203,245,248))
        tr.Transparency=NumberSequence.new(.58,1)
        tr.Lifetime=1.05
        tr.MinLength=.14
        tr.Enabled=false
        tr.Parent=hull
        table.insert(trails,tr)
    end
    for _,p in ipairs(boat:GetDescendants()) do
        if p:IsA("BasePart") then
            p.LocalTransparencyModifier=1
            local side
            for s,arm in pairs(arms) do
                if p==arm.lock or p:IsDescendantOf(arm.lock) then side=s end
            end
            table.insert(pieces,{p=p,rest=home:ToObjectSpace(p.CFrame),side=side})
        end
    end
    boat.Parent=workspace
    local lastFade=1
    local leaving
    local last=-10
    local hidden=false
    local frame
    local function release()
        if not frame then return end
        frame:Disconnect()
        frame=nil
        folder:Destroy()
        boat:Destroy()
    end
    frame=Run.RenderStepped:Connect(function()
        local now=workspace:GetServerTimeNow()
        if leaving and now-leaving>=.34 then release() return end
        local state,t="Docked",0
        local trip=getTrip()
        if trip and now<trip.finish then
            if now<trip.start+8 then state,t="Depart",math.max(0,now-trip.start)
            elseif now>=trip.finish-11 then state,t="Return",now-trip.finish+11
            else state="Away" end
        end
        if hidden and state=="Away" then if leaving then release() end return end
        local camera=workspace.CurrentCamera
        if not camera then return end
        local distance=(camera.CFrame.Position-home.Position).Magnitude
        if not leaving and distance>95 and now-last<(distance>220 and .16 or .045) then return end
        last=now
        local offset,heading,w,fade=motion(state,t)
        local opacity=fadeCurve((now-born)/.61)
        if leaving then opacity=opacity*(1-fadeCurve((now-leaving)/.34)) end
        fade=1-(1-fade)*opacity
        hidden=fade>=1
        local phase=(t-.9)*2*pi/1.4
        local wave=math.clamp(terrain.WaterWaveSize,.115,.24)/(1+(level-1)*.18)
        local clock=now*math.clamp(terrain.WaterWaveSpeed/7,.4,2)
        local bob=wave*(.73*sin(1.64*clock)+.24*sin(2.67*clock+.5))-.045*w*sin(phase)/level
        local pos=home.Position+offset+V(0,bob,0)
        local cf=CFrame.new(pos)*CFrame.Angles(0,heading,0)*CFrame.Angles(wave*.26*sin(1.83*clock),0,wave*.17*sin(1.6*clock)+.017*w*sin(phase)/level)
        for _,tr in ipairs(trails) do
            local want=not leaving and w>.55 and fade<.65 and distance<150
            if tr.Enabled~=want then tr.Enabled=want end
        end
        for s,arm in pairs(arms) do
            local a=restA+w*(1.46+.56*cos(phase)-restA)
            local p=restP+w*(.37+.16*sin(phase)-restP)
            local b=basis(a,p,s)
            local turn=b*CFrame.Angles(-s*w*(.25+.56*sin(phase)),0,0)*arm.inv
            arm.cf=cf*CFrame.new(arm.pivot)*turn*CFrame.new(-arm.pivot)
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
            if fade~=lastFade then item.p.LocalTransparencyModifier=fade end
            if fade<1 then item.p.CFrame=(item.side and arms[item.side].cf or cf)*item.rest end
        end
        lastFade=fade
    end)
    return function(immediate)
        if not frame then return end
        if immediate or hidden then release() return end
        leaving=leaving or workspace:GetServerTimeNow()
        task.delay(.46,release)
    end
end
end)()
local gui=Player:WaitForChild("PlayerGui"):WaitForChild("HarborUI")
local art=gui:WaitForChild("Images")
local rgb=Color3.fromRGB
local ink,navy,card,teal,gold,ice,white,red=rgb(8,21,39),rgb(14,41,68),rgb(27,64,91),rgb(32,213,191),rgb(255,201,92),rgb(193,220,238),rgb(250,253,255),rgb(255,92,100)
local bold,heavy=Enum.Font.GothamBold,Enum.Font.GothamBlack
local function make(kind,parent,props)
    local o=Instance.new(kind)
    for k,v in pairs(props) do o[k]=v end
    o.Parent=parent
    return o
end
local function round(o,r)
    make("UICorner",o,{CornerRadius=UDim.new(0,r)})
end
local function outline(o,c,w)
    make("UIStroke",o,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=c,Thickness=w or 2})
end
local function box(p,x,y,w,h,c,r)
    local o=make("Frame",p,{Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),BackgroundColor3=c,BorderSizePixel=0})
    if r then round(o,r) end
    return o
end
local function label(p,text,x,y,w,h,color,max,align,font)
    local o=make("TextLabel",p,{Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),BackgroundTransparency=1,Text=text,TextColor3=color or white,TextScaled=true,TextWrapped=true,Font=font or bold,TextXAlignment=align or Enum.TextXAlignment.Center})
    make("UIStroke",o,{Color=ink,Thickness=(max or 24)>=23 and 2.55 or 1.85,Transparency=.13,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual})
    make("UITextSizeConstraint",o,{MaxTextSize=max or 24,MinTextSize=7})
    return o
end
local left=Enum.TextXAlignment.Left
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local tide={
    Map="135065905434369",
    Chest="132048584295496",
    Tick="112874400683217",
    Unavailable="126664858290001",
    Target="137234941105280",
    Shop="135114690862119",
    Row="97116910468518",
    Next="75372607325314",
    Picked="128156225537650",
    MenuRow="75150596766452",
    Go="109987074912776",
    Frame="134161859009119",
    Disabled="104584924343619",
    Earned="133795099237707",
    Cash="119425777129248",
    Close="125789075180619",
    Charge="140728011734253",
    Bonus="87745911390408",
    Boat="73324193859499",
    Boost="84799714803758",
    Blessing="98670000612129",
    TimerBase="90056777059065",
    TimerHand="114313724000073",
    Plate="134488254360844",
    Voyage="87464635865029",
    Down="87239432364726",
}
local surf={Blessing=true,TimerBase=true,TimerHand=true,Target=true,Plate=true,Frame=true,Voyage=true,Bonus=true,Earned=true,Down=true}
local function texture(key)
    return "rbxassetid://"..tide[key]
end
local function assetName(k)
    return (surf[k] and "Surf" or "Tide")..k
end
local function preloadTide()
    local provider=game:GetService("ContentProvider")
    local names={"Frame","Row","Picked","Unavailable","MenuRow","Go","Close","Map","Boat","Boost","Shop","Disabled","Chest","Bonus","Earned","Down","Charge","Cash","TimerBase","TimerHand","Target","Tick","Next","Voyage","Plate","Blessing"}
    local total=0
    for j=1,#names,6 do
        local group={}
        for i=j,math.min(j+5,#names) do
            local k=names[i]
            local o=Instance.new("ImageLabel")
            o.Name=assetName(k)
            o.Image=texture(k)
            table.insert(group,o)
        end
        local results={}
        local function load(items)
            local ok,err=pcall(function()
                provider:PreloadAsync(items,function(uri,status)
                    local id=uri:match("[?&]id=(%d+)") or uri:match("%d+$")
                    if id then results[id]=status end
                end)
            end)
            if not ok then warn("Tide preload",err) end
        end
        load(group)
        local retry={}
        local function loaded(o)
            return results[o.Image:match("%d+$")]==Enum.AssetFetchStatus.Success
        end
        for _,o in ipairs(group) do if not loaded(o) then table.insert(retry,o) end end
        if #retry>0 then task.wait(.35) load(retry) end
        for _,o in ipairs(group) do
            if loaded(o) then total=total+1 else warn("Surf 8.2 | CHECK",o.Name,o.Image,tostring(results[o.Image:match("%d+$")] or "no status")) end
            o:Destroy()
        end
    end
    print("Surf 8.2 | "..total.."/"..#names.." images preloaded")
end
task.spawn(preloadTide)
local function image(p,name,x,y,w,h)
    local key=name:match("^Tide(.+)") or name:match("^Surf(.+)")
    local uri=key and texture(key) or art:WaitForChild(name).Image
    return make(key=="Close" and "ImageButton" or "ImageLabel",p,{
        Name=key and assetName(key) or name,Image=uri,BackgroundTransparency=1,
        BorderSizePixel=0,ImageTransparency=0,ImageColor3=Color3.new(1,1,1),
        ScaleType=Enum.ScaleType.Fit,Active=false,Selectable=false,
        Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h)})
end
local playerGui=gui.Parent
print("Surf 8.2 | Direct images")
local function ease(o,t,props)
    local tw=Tween:Create(o,TweenInfo.new(t,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props)
    tw:Play()
    return tw
end
local function sound(name,id,volume)
    return make("Sound",gui,{Name=name,SoundId="rbxassetid://"..id,Volume=volume})
end
local typing=sound("CaptainType","130979951587367",.46)
local hover=sound("HarborHover","111174530730534",.23)
local click=sound("HarborClick","133216848606395",.38)
local alert=sound("HarborNotice","110217765141398",.47)
local provider=game:GetService("ContentProvider")
local function warm(list)
    local ok,err=pcall(function()
        provider:PreloadAsync(list,function(id,status)
            if status~=Enum.AssetFetchStatus.Success then warn("Harbor asset",id,status) end
        end)
    end)
    if not ok then warn("Harbor preload",err) end
end
task.spawn(function()
    local seen,first,rest={},{},{}
    local unused={Map=true,Selected=true,Charge=true,Close=true,Chest=true,Frame=true,Card=true,CardLocked=true,CardSelected=true,Primary=true,Secondary=true,Upgrade=true,Premium=true,Pressed=true,Action=true,Locked=true,Earned=true,Bonus=true,Chevron=true,Badge=true,BadgeGold=true,BadgeViolet=true}
    for _,slot in ipairs(art:GetChildren()) do
        if not unused[slot.Name] and (slot:IsA("ImageLabel") or slot:IsA("ImageButton")) and slot.Image~="" and not seen[slot.Image] then
            seen[slot.Image]=true
            local main=slot.Name:match("^Route") or slot.Name:match("^Boat") or slot.Name=="Shop" or slot.Name=="Shell" or slot.Name=="GoldenShell"
            table.insert(main and first or rest,slot)
        end
    end
    warm(first)
    for i=1,#rest,8 do
        local batch={}
        for j=i,math.min(i+7,#rest) do table.insert(batch,rest[j]) end
        warm(batch)
    end
end)
task.spawn(warm,{typing,hover,click,alert})
local function gradient(o,a,b,angle)
    return make("UIGradient",o,{Color=ColorSequence.new(a,b),Rotation=angle or 90})
end
local function fadeEdges(o)
    return make("UIGradient",o,{Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.08,.38),
        NumberSequenceKeypoint.new(.2,.025),NumberSequenceKeypoint.new(.5,0),
        NumberSequenceKeypoint.new(.8,.025),NumberSequenceKeypoint.new(.92,.38),
        NumberSequenceKeypoint.new(1,1)
    })})
end
local function play(s)
    s:Stop()
    s.TimePosition=0
    s:Play()
end
local lastHover=-1
local function bind(o,fn,paint)
    local hot,down=false,false
    local function enter()
        if hot or not o.Active then return end
        hot=true
        paint(true,down)
        if time()-lastHover>.075 then lastHover=time() play(hover) end
    end
    local function leave()
        hot,down=false,false
        paint(false,false)
    end
    o.MouseEnter:Connect(enter)
    o.SelectionGained:Connect(enter)
    o.MouseLeave:Connect(leave)
    o.SelectionLost:Connect(leave)
    o.MouseButton1Down:Connect(function()
        if o.Active then down=true paint(hot,true) end
    end)
    o.MouseButton1Up:Connect(function() down=false paint(hot,false) end)
    o.Activated:Connect(function()
        if not o.Active then return end
        down=false
        paint(hot,false)
        play(click)
        fn()
    end)
end
local mint=rgb(66,242,198)
local soft=rgb(193,215,238)
local function text(p,str,x,y,w,h,tone,max,align,font)
    local t=label(p,str,x,y,w,h,tone,max,align,font)
    local edge=t.UIStroke
    edge.Transparency=.02
    local function weight()
        if not t.TextScaled then return end
        local px=math.min(max or 24,t.AbsoluteSize.Y*.85, t.TextBounds.Y>0 and t.TextBounds.Y or 48)
        edge.Thickness=math.clamp(px*(font==heavy and .105 or .085),1.2,4.8)
    end
    weight()
    t:GetPropertyChangedSignal("AbsoluteSize"):Connect(weight)
    t:GetPropertyChangedSignal("TextBounds"):Connect(weight)
    return t
end
local function icon(p,key,x,y,w,h)
    local o=image(p,key=="Charge" and "TideCharge" or key,x,y,w,h)
    o.Active=false
    o.Selectable=false
    o.ScaleType=Enum.ScaleType.Fit
    return o
end
local function source(key) return key=="Selected" and texture("Tick") or art:WaitForChild(key).Image end

local skins={Plate="Plate",Voyage="Voyage",Frame="Frame",Card="Row",MenuRow="MenuRow",CardLocked="Unavailable",CardSelected="Picked",Earned="Earned",Bonus="Bonus",Primary="Go",Secondary="Boat",Premium="Shop",Upgrade="Boost",Locked="Disabled"}
local function paint(o,key,hidden)
    local uri=texture(skins[key])
    if o.Image~=uri then o.Image=uri end
    o.ImageTransparency=hidden and 1 or 0
end
local function plate(parent,key,x,y,w,h)
    local o=image(parent,assetName(skins[key]),x,y,w,h)
    if key=="Frame" then
        o.ScaleType=Enum.ScaleType.Stretch
        return o
    end
    local ref,inset
    if key=="Card" or key=="CardLocked" or key=="CardSelected" or key=="Voyage" then
        ref,inset=104,30
        o.SliceCenter=Rect.new(30,30,930,74)
    elseif key=="MenuRow" then
        ref,inset=160,38
        o.SliceCenter=Rect.new(38,38,922,122)
    elseif key=="Earned" or key=="Bonus" then
        ref,inset=120,36
        o.SliceCenter=Rect.new(36,36,436,84)
    elseif key=="Plate" then
        ref,inset=80,32
        o.SliceCenter=Rect.new(32,32,440,48)
    else
        ref,inset=144,76
        o.SliceCenter=Rect.new(76,48,404,88)
    end
    o.ScaleType=Enum.ScaleType.Slice
    local function layout()
        local v=o.AbsoluteSize
        if v.X>0 and v.Y>0 then
            o.SliceScale=math.clamp(math.min(v.Y/ref,v.X/(2*inset+4)),.04,1.5)
        end
    end
    layout()
    o:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    return o
end
local measureButton=game:GetService("TextService")
local function fitCaption(l,limit)
    l.TextScaled=false
    l.TextWrapped=false
    local function fit()
        local area=l.AbsoluteSize
        if area.X<2 or area.Y<2 then return end
        local width=measureButton:GetTextSize(l.Text,limit,heavy,Vector2.new(8192,512)).X
        local size=math.floor(math.min(limit,area.Y*.79,limit*(area.X-5)/math.max(1,width)))
        l.TextSize=math.clamp(size,11,limit)
        l.UIStroke.Thickness=math.clamp(l.TextSize*.108,1.45,4)
    end
    l:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    l:GetPropertyChangedSignal("Text"):Connect(fit)
    fit()
end
local function button(p,str,x,y,w,h,key,callback,dropdown)
    local hit=make("TextButton",p,{Name="Hit",Text="",Size=UDim2.fromScale(w,h),Position=UDim2.fromScale(x,y),BackgroundTransparency=1,AutoButtonColor=false})
    local skin=plate(hit,key,.5,.5,1,1)
    skin.Active=false
    skin.Selectable=false
    skin.AnchorPoint=Vector2.new(.5,.5)
    local size=make("UIScale",skin,{Scale=1})
    local cap=dropdown and 37 or 33
    local l=text(skin,str,.032,.038,.936,.823,white,cap,nil,heavy)
    fitCaption(l,cap)
    local arrow=dropdown and icon(skin,"SurfDown",.735,.171,.225,.56)
    local mark=icon(skin,"Lock",.078,.153,.211,.611)
    local padlock=icon(skin,"Lock",.754,.211,.156,.48)
    local tint
    local current=key
    local function set(name,caption,symbol)
        if tint then tint:Cancel() tint=nil end
        skin.ImageColor3=Color3.new(1,1,1)
        current=name
        paint(skin,name)
        l.Text=caption
        local flat=name=="Locked"
        l.TextColor3=flat and soft or white
        local cost=symbol=="Shell" or symbol=="GoldenShell"
        padlock.Visible=flat and cost and caption~="At sea"
        l.Position=UDim2.fromScale(cost and .29 or symbol and .255 or .032,.035)
        l.Size=UDim2.fromScale(cost and (padlock.Visible and .46 or .628) or symbol and .697 or dropdown and .69 or .936,.823)
        mark.Visible=symbol~=nil
        if symbol then mark.Image=source(symbol) end
        if flat then size.Scale=1 end
    end
    set(key,str)
    bind(hit,callback,function(hot,down)
        local flat=current=="Locked"
        if arrow then ease(arrow,.09,{Position=UDim2.fromScale(.735,down and .247 or hot and .206 or .171)}) end
        ease(size,down and .045 or .107,{Scale=flat and 1 or down and .93 or hot and 1.068 or 1})
        tint=ease(skin,.08,{ImageColor3=down and not flat and ice or Color3.new(1,1,1)})
    end)
    return set,l
end
local hands,spin={},nil
local function stopHands()
    if spin then spin:Disconnect() spin=nil end
    table.clear(hands)
end
local function dialAngle(now)
    local whole=math.floor(now)
    local f=now-whole
    local angle=((whole-1)%8)*45
    if f<.12 then
        return angle+49.5*(.5-.5*math.cos(math.pi*f/.12))
    elseif f<.2 then
        return angle+45+4.5*(1-(f-.12)/.08)^2
    end
    return angle+45
end
local function dial(p,x,y,w,h,running)
    local host=box(p,x,y,w,h,ink)
    host.BackgroundTransparency=1
    host.Name="ClockSlot"
    local base=make("ImageLabel",host,{Name="SurfTimerBase",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Image=texture("TimerBase")})
    local hand=make("ImageLabel",base,{Name="SurfTimerHand",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Image=texture("TimerHand"),Rotation=45})
    
    local function fit()
        local size=math.floor(math.min(host.AbsoluteSize.X,host.AbsoluteSize.Y)/2)*2
        base.Size=UDim2.fromOffset(size,size)
    end
    host:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    fit()
    if running then
        table.insert(hands,{host,hand})
        hand.Rotation=dialAngle(workspace:GetServerTimeNow())
        if not spin then
            local last
            spin=Run.RenderStepped:Connect(function()
                local angle=dialAngle(workspace:GetServerTimeNow())
                if last==angle then return end
                last=angle
                for _,pair in ipairs(hands) do
                    if pair[1].Visible and pair[2].Parent then pair[2].Rotation=angle end
                end
            end)
        end
    end
    return host
end
local function clock()
    return math.floor(workspace:GetServerTimeNow())
end
local function duration(s)
    s=math.max(0,math.floor(s))
    if s>=3600 then return string.format("%d:%02d:%02d",math.floor(s/3600),math.floor(s/60)%60,s%60) end
    return string.format("%02d:%02d",math.floor(s/60),s%60)
end
local d,top,temporary=nil,{},false

local page,station,focus,serial=nil,nil,nil,0
local toast=box(gui,.5,.08,1,.08,Color3.new(0,0,0))
toast.Name="HarborNotice"
toast.Size=UDim2.new(1,0,0,60)
toast.AnchorPoint=Vector2.new(.5,0)

toast.ZIndex=20
toast.Visible=false
fadeEdges(toast)
local message=label(toast,"",.055,.065,.89,.87,white,28,nil,heavy)
message.UIStroke.Thickness=2.4
local note,lastNote=0,-1
local function notify(text)
    local str=tostring(text):gsub("%s*•%s*","    "):gsub("%s*·%s*","    ")
    if message.Text==str and time()-lastNote<.75 then return end
    lastNote=time()
    note=note+1
    local id=note
    message.Text=str
    toast.Visible=true
    toast.Position=UDim2.new(.5,0,.065,16)
    toast.BackgroundTransparency=1
    message.TextTransparency=1
    message.UIStroke.Transparency=1
    play(alert)
    ease(toast,.21,{Position=UDim2.new(.5,0,.065,0),BackgroundTransparency=.18})
    ease(message,.17,{TextTransparency=0})
    ease(message.UIStroke,.17,{Transparency=.1})
    task.delay(math.clamp(1.25+#str*.023,1.75,3.25),function()
        if id~=note then return end
        ease(toast,.32,{Position=UDim2.new(.5,0,.065,-44),BackgroundTransparency=1})
        ease(message,.26,{TextTransparency=1})
        ease(message.UIStroke,.26,{Transparency=1})
        task.delay(.33,function() if id==note then toast.Visible=false end end)
    end)
end
local balance=require(Shared:WaitForChild("AscensionBalance"))
local mult=label(gui,"",0,0,1,1,rgb(158,255,200),23,Enum.TextXAlignment.Right,heavy)
mult.Name="CashMultiplier"
mult.AnchorPoint=Vector2.new(1,1)
mult.Size=UDim2.new(.38,0,0,34)
mult.Position=UDim2.new(1,-18,1,UIS.TouchEnabled and -167 or -16)
mult.TextTransparency=.12
mult.UIStroke.Transparency=.24
mult.Visible=false
local stats,keys={},{"Prestige","MegaPrestige","SuperPrestige","UltraPrestige"}
local passKey,revision
local function updateTotal()
    local data=Player:GetAttribute("EconomyReady") and Player:FindFirstChild("PlayerData")
    if not data or page then mult.Visible=false return end
    local pass=balance.pass(Player)
    local rev=Player:GetAttribute("OceanRevision")
    local dirty=pass~=passKey or rev~=revision or not mult.Visible
    for _,key in ipairs(keys) do
        local stat=data:FindFirstChild(key)
        local val=stat and stat:GetAttribute("Exact")
        if not val then mult.Visible=false return end
        if val~=stats[key] then stats[key]=val dirty=true end
    end
    if dirty then
        local f=balance.boosts(stats,pass,Player)[1]
        local n=f[1]*2^f[2]/10000
        local formatted=n>=1e6 and string.format("%.4g",n) or string.format("%.4f",n):gsub("0+$",""):gsub("%.$","")
        mult.Text="Cash  ×"..formatted
        passKey,revision=pass,rev
    end
    mult.Visible=true
end
local loot=make("CanvasGroup",gui,{Name="VoyageReward",Size=UDim2.new(.94,0,0,92),AnchorPoint=Vector2.new(.5,1),BackgroundTransparency=1,GroupTransparency=1,Visible=false,ZIndex=21})
make("UISizeConstraint",loot,{MaxSize=Vector2.new(760,92)})
local base=box(loot,0,0,1,1,Color3.new(0,0,0))
base.BackgroundTransparency=.23
fadeEdges(base)
local rewardTitle=label(loot,"",.09,.055,.82,.46,gold,28,nil,heavy)
local rewardInfo=label(loot,"",.07,.51,.86,.39,white,21)
local rewardVersion=0
local function reward(before,after,msg)
    local earnedNow=after.earned-before.earned
    local lane
    for i=1,5 do
        if after.boosts[i]>before.boosts[i] then lane=i break end
    end
    if not lane or earnedNow<=0 then return false end
    rewardVersion=rewardVersion+1
    local version=rewardVersion
    rewardTitle.Text=(msg:find("Golden catch",1,true) and "Double catch!  " or "")..C.routes[lane][1].."   +"..earnedNow.." shells"
    local delta=after.charge-before.charge
    rewardInfo.Text=(delta>0 and "+"..delta.." charge" or "Charge full").."     "..C.lanes[lane].." ×"..C.routes[lane][8].." for 10 min"
    loot.Visible=true
    loot.GroupTransparency=1
    loot.Position=UDim2.new(.5,0,1,-26)
    play(alert)
    ease(loot,.22,{GroupTransparency=0,Position=UDim2.new(.5,0,1,-58)})
    task.delay(3.6,function()
        if version~=rewardVersion then return end
        ease(loot,.26,{GroupTransparency=1,Position=UDim2.new(.5,0,1,-88)})
        task.delay(.27,function() if version==rewardVersion then loot.Visible=false end end)
    end)
    return true
end
local flight,sequence=nil,0
local queued={}
local redraw,render,live
local function project(data,i)
    local u=C.upgrades[i]
    local n=data.levels[i]
    if n>=u[3] then return false,"That's the highest level." end
    local cost=C.price(i,n)
    local bonus=i>=5 and math.min(data.paid,cost) or 0
    local need=cost-bonus-data.shells
    if need>0 then
        return false,"You need "..need..(i<5 and " more earned shells." or " more shells.")
    end
    data.paid=data.paid-bonus
    data.shells=data.shells-cost+bonus
    data.levels[i]=n+1
    return true
end
local function preview()
    local view=table.clone(d)
    view.levels=table.clone(d.levels)
    if flight and flight.op=="Improve" then
        for _,i in ipairs(flight.arg) do project(view,i) end
    end
    for _,i in ipairs(queued) do project(view,i) end
    return view
end
local function transmit(item)
    if item~=flight then return end
    item.round=item.round+1
    local round=item.round
    net:FireServer(item.op,item.arg,item.rev,item.id)
    task.delay(8,function()
        if item~=flight or round~=item.round then return end
        notify("Still waiting for the dock. Checking your balance…")
        net:FireServer("Sync")
        task.delay(4,function()
            if item==flight and round==item.round then
                flight=nil
                queued={}
                if redraw and page then redraw() end
                notify("Save not confirmed. Check your balance.")
                net:FireServer("Sync")
            end
        end)
    end)
end
local function submit(op,arg)
    sequence=sequence+1
    flight={op=op,arg=arg,rev=d.rev,id=sequence,round=0}
    transmit(flight)
end
local function flush()
    if flight or #queued==0 then return end
    local group=queued
    queued={}
    submit("Improve",group)
end
local function request(op,i)
    if not page or not d then return end
    if op=="Upgrade" then
        if flight and flight.op~="Improve" then notify("Finishing your last order…") return end
        if #queued>=32 then notify("Saving your upgrades…") return end
        local ok,msg=project(preview(),i)
        if not ok then notify(msg) return end
        table.insert(queued,i)
        if redraw then redraw() end
        if #queued==1 and not flight then task.delay(.085,flush) end
        return
    end
    if flight or #queued>0 then notify("Finishing your last order…") return end
    submit(op,i or 0)
end
local backdrop=make("ScreenGui",playerGui,{Name="HarborBackdrop",DisplayOrder=gui.DisplayOrder-1,ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,Enabled=false})
backdrop.IgnoreGuiInset=true
backdrop.ScreenInsets=Enum.ScreenInsets.None
backdrop.ClipToDeviceSafeArea=false
local dim=box(backdrop,0,0,1,1,rgb(1,10,29))
dim.BackgroundTransparency=1
dim.Active=true
local shade=box(gui,0,0,1,1,ink)
shade.BackgroundTransparency=1
shade.Visible=false
shade.Active=false
local stage=make("Frame",shade,{Name="Window",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.5,14),BackgroundTransparency=1,BorderSizePixel=0})
local panel=plate(stage,"Frame",.004,.005,.992,.99)
local function resize()
    local v=shade.AbsoluteSize
    local w=math.floor(math.min(1060,v.X*.975,v.Y*1.56))
    local h=math.floor(math.min(v.Y*.952,math.max(468,w*.82)))
    if w>0 and h>0 then stage.Size=UDim2.fromOffset(w,h) end
end
shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local heading=icon(panel,"TideMap",.039,.019,.09,.112)
local title=text(panel,"",.147,.019,.72,.116,white,48,left,heavy)
local meta=box(panel,.042,.16,.916,.083,ink)
meta.BackgroundTransparency=1
local scroll=make("ScrollingFrame",panel,{Name="Entries",BackgroundTransparency=1,Size=UDim2.fromScale(.93,.625),Position=UDim2.fromScale(.035,.25),BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=0,ScrollingDirection=Enum.ScrollingDirection.Y})
local bar=box(panel,.036,.855,.928,.102,ink)
bar.BackgroundTransparency=1
local face
local blur=make("BlurEffect",game:GetService("Lighting"),{Name="HarborFocus",Size=0,Enabled=false})
local transition=0
local function modal(show)
    transition=transition+1
    local token=transition
    local function move(o,props)
        Tween:Create(o,TweenInfo.new(show and .21 or .155,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),props):Play()
    end
    if show then
        backdrop.Enabled=true
        blur.Enabled=true
        shade.Visible=true
    end
    shade.Active=show
    stage.Interactable=show
    move(stage,{Position=UDim2.new(.5,0,.5,show and 0 or 14)})
    move(dim,{BackgroundTransparency=show and .54 or 1})
    move(blur,{Size=show and 14 or 0})
    if not show then
        task.delay(.16,function()
            if token~=transition then return end
            shade.Visible=false
            backdrop.Enabled=false
            blur.Enabled=false
        end)
    end
end
local speechGui=make("BillboardGui",playerGui,{Name="CaptainDialogue",Active=true,Enabled=false,AlwaysOnTop=true,LightInfluence=0,ClipsDescendants=false,MaxDistance=90,Size=UDim2.fromOffset(390,164),ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local follow
local function silence()
    serial=serial+1
    typing:Stop()
    if follow then follow:Disconnect() follow=nil end
    speechGui.Enabled=false
    speechGui:ClearAllChildren()
    speechGui.Adornee=nil
end
local lidControl
local function close()
    stopHands()
    if lidControl then lidControl(false) end
    silence()
    page,station,focus=nil,nil,nil
    live,redraw=nil,nil
    updateTotal()
    if shade.Active then modal(false) end
end
script.Destroying:Connect(function()
    stopHands()
    if lidControl then lidControl(false,true) end
    silence()
    speechGui:Destroy()
    blur:Destroy()
    backdrop:Destroy()
end)
Player.CharacterRemoving:Connect(close)
local function band(y,h)
    local o=box(speechGui,0,y,1,h,rgb(4,10,20))
    o.BackgroundTransparency=1
    make("UIGradient",o,{Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.09,.45),
        NumberSequenceKeypoint.new(.24,.05),NumberSequenceKeypoint.new(.5,0),
        NumberSequenceKeypoint.new(.76,.05),NumberSequenceKeypoint.new(.91,.45),
        NumberSequenceKeypoint.new(1,1)
    })})
    return o
end
local function converse(lines,answers)
    silence()
    local id=serial
    if shade.Active then modal(false) end
    if not face or not face.Parent then close() return end
    speechGui.Adornee=face
    speechGui.Enabled=true
    local function position()
        local cam=workspace.CurrentCamera
        if not cam or not face or not face.Parent then close() return end
        local v=cam.ViewportSize
        if v.X<100 or v.Y<115 then return end
        local anchor=speechGui.Adornee
        if not anchor or not anchor.Parent then close() return end
        local pt,visible=cam:WorldToViewportPoint(anchor.Position)
        if not visible and anchor==face then close() return end
        if not visible then return end
        local w=math.min(426,v.X-24)
        local h=math.min(#answers>3 and 204 or 167,v.Y-60)
        local dx=w*.5+math.clamp(900/pt.Z,30,85)
        local x=pt.X-dx
        if x<w*.5+10 then x=pt.X+dx end
        if x+w*.5>v.X-10 then x=pt.X-dx end
        local y=pt.Y
        if x<w*.5+10 then
            x=pt.X
            y=pt.Y+(pt.Y<v.Y*.5 and 1 or -1)*(h*.5+48)
        end
        x=math.clamp(x,w*.5+8,v.X-w*.5-8)
        y=math.clamp(y,h*.5+46,v.Y-h*.5-10)
        speechGui.Size=UDim2.fromOffset(w,h)
        speechGui.SizeOffset=Vector2.new((x-pt.X)/w,(pt.Y-y)/h)
    end
    follow=Run.RenderStepped:Connect(position)
    local function typeLine(bg,l,str,expected)
        local token=expected or id
        if serial~=token then return false end
        l.Text=str
        l.MaxVisibleGraphemes=0
        ease(bg,.1,{BackgroundTransparency=.19})
        local n=utf8.len(str)
        local start=time()
        play(typing)
        repeat
            Run.RenderStepped:Wait()
            if serial~=token then return false end
            local fraction=math.min(1,(time()-start)/.457)
            l.MaxVisibleGraphemes=math.max(1,math.ceil(n*fraction))
        until fraction>=1
        typing:Stop()
        l.MaxVisibleGraphemes=-1
        return true
    end
    task.spawn(function()
        for _,str in ipairs(lines) do
            if id~=serial then return end
            local b=band(.28,.44)
            local l=label(b,"",.085,.05,.83,.9,white,25,nil,heavy)
            if not typeLine(b,l,str) then return end
            task.wait(math.clamp(#str*.037,.54,2.35))
            if serial~=id then return end
            ease(b,.115,{BackgroundTransparency=1})
            ease(l,.115,{TextTransparency=1,Position=UDim2.fromScale(.085,-.04)})
            ease(l.UIStroke,.115,{Transparency=1})
            task.wait(.12)
            if serial~=id then return end
            b:Destroy()
        end
        local count=#answers
        for i,a in ipairs(answers) do
            if serial~=id then return end
            local b=band((i-1+.04)/count,.92/count)
            local hit=make("TextButton",b,{Name="Reply"..i,BackgroundTransparency=1,Text="",AutoButtonColor=false,Active=false,Selectable=false,Size=UDim2.fromScale(.86,1),Position=UDim2.fromScale(.07,0)})
            local color=i==1 and rgb(126,255,231) or white
            local l=label(hit,"",.5,.5,.95,.82,color,23,nil,heavy)
            l.AnchorPoint=Vector2.new(.5,.5)
            local scale=make("UIScale",l,{Scale=1})
            if not typeLine(b,l,a[1]) then return end
            hit.Active=true
            hit.Selectable=true
            bind(hit,function()
                if id~=serial then return end
                silence()
                local token=serial
                local ch=Player.Character
                local head=ch and ch:FindFirstChild("Head")
                if not head or not workspace.CurrentCamera then close() return end
                local _,visible=workspace.CurrentCamera:WorldToViewportPoint(head.Position)
                if not visible then a[2]() return end
                speechGui.Adornee=head
                speechGui.Enabled=true
                follow=Run.RenderStepped:Connect(position)
                position()
                if token~=serial then return end
                local reply=band(.31,.38)
                local words=label(reply,a[1],.07,.05,.86,.9,rgb(128,255,224),24,nil,heavy)
                task.spawn(function()
                    if not typeLine(reply,words,a[1],token) then return end
                    ease(reply,.09,{BackgroundTransparency=1})
                    ease(words,.09,{TextTransparency=1})
                    ease(words.UIStroke,.09,{Transparency=1})
                    task.wait(.095)
                    if token~=serial then return end
                    silence()
                    a[2]()
                end)
            end,function(hot,down)
                ease(scale,.095,{Scale=down and .95 or hot and 1.055 or 1})
                ease(l,.1,{TextColor3=hot and gold or color})
                ease(b,.11,{BackgroundColor3=hot and rgb(12,57,83) or ink,BackgroundTransparency=hot and .045 or .19})
            end)
        end
    end)
end
local dismiss=image(panel,"TideClose",.898,.028,.079,.096)
dismiss.Selectable=true
dismiss.AutoButtonColor=false
dismiss.Active=true
dismiss.AnchorPoint=Vector2.new(.5,.5)
dismiss.Position=UDim2.fromScale(.927,.076)
local crossScale=make("UIScale",dismiss,{Scale=1})
bind(dismiss,close,function(hot,down)
    ease(crossScale,.1,{Scale=down and .91 or hot and 1.09 or 1})
end)
UIS.InputBegan:Connect(function(input,handled)
    if page and (input.KeyCode==Enum.KeyCode.ButtonB or input.KeyCode==Enum.KeyCode.Backspace and not handled) then close() end
end)
local function progress()
    if not d.trip then return "Talk to the captain to sail" end
    if d.trip.finish<=clock() then return "Your crew is back!" end
    return C.routes[d.trip.destination][1].."   "..duration(d.trip.finish-clock())
end
local chosen
local fitters={}
scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    for _,fit in ipairs(fitters) do fit() end
end)
local function row(index,count,key,minimum)
    local line=plate(scroll,key or "Card",0,0,1,0)
    line.LayoutOrder=index
    local function fit()
        local spacing=page=="Treasury" and 12 or 3
        local h=math.max(minimum or 68,math.floor((scroll.AbsoluteSize.Y-spacing*(count-1)-2)/count))
        line.Size=UDim2.new(1,0,0,h)

    end
    fit()
    table.insert(fitters,fit)
    return line
end
local function framed(parent,key,border,x,y,w,h)
    local factor=key=="Boat1" and 1.42 or key=="Boat2" and 1.18 or 1
    return icon(parent,key,x+w*(1-factor)*.5,y+h*(1-factor)*.5,w*factor,h*factor)
end
local function entry(i,n,key,name,info,action,skin,fn)
    local r=row(i,n,"Card",76)
    local badge=framed(r,key,nil,.017,.064,.104,.872)
    local nameLabel=text(r,name,.135,.075,.528,.42,white,33,left,heavy)
    local detail=text(r,info,.135,.508,.531,.386,soft,26,left)
    local change,caption=button(r,action,.681,.118,.296,.764,skin,fn)
    return change,detail,nameLabel,badge,caption
end
local function footer(str,back)
    text(bar,str,0,.04,.675,.91,soft,26,left,heavy)
    if back then button(bar,"Back",.713,0,.28,.98,"Secondary",back) end
end
local function wallet()
    local function slot(x,skin,pic,caption,col)
        local bg=plate(meta,skin,x,0,.492,1)
        icon(bg,pic,.043,.109,.199,.782)
        local count=text(bg,"",.275,.054,.67,.495,white,46,left,heavy)
        fitCaption(count,46)
        local desc=text(bg,caption,.275,.521,.68,.395,col,31,left,heavy)
        fitCaption(desc,31)
        return count
    end
    local a=slot(0,"Earned","Shell","Earned Shells",rgb(255,174,216))
    local b=slot(.508,"Bonus","GoldenShell","Bonus Shells",rgb(255,221,114))
    return function(v)
        a.Text=tostring(v.shells)
        b.Text=tostring(v.paid)
    end
end
local function voyage(trip)
    local bg=plate(bar,"Voyage",0,0,1,1)
    icon(bg,"Route"..trip.destination,.018,.05,.099,.9)
    local lane=C.routes[trip.destination][1]
    fitCaption(text(bg,lane,.135,.073,.474,.854,white,37,left,heavy),37)
    dial(bg,.629,.101,.094,.798,true)
    local remaining=text(bg,"",.737,.064,.237,.872,gold,42,left,heavy)
    fitCaption(remaining,42)
    return function()
        remaining.Text=duration(trip.finish-clock())
    end
end
local function routes()
    local trip=d.trip
    local ready=trip and trip.finish<=clock()
    local boat=d.boat
    chosen=trip and trip.destination or math.clamp(chosen or boat,1,boat)
    local boatCard=plate(meta,"Plate",0,0,.492,1)
    local chanceCard=plate(meta,"Plate",.508,0,.492,1)
    local large=boat<=2
    icon(boatCard,"Boat"..boat,.029,large and -.16 or .039,.225,large and 1.32 or .92)
    fitCaption(text(boatCard,C.boats[boat],.269,.067,.679,.866,white,34,left,heavy),34)
    icon(chanceCard,"Upgrade4",.061,.082,.17,.836)
    fitCaption(text(chanceCard,(5+4*d.levels[4]).."% double catch",.242,.055,.715,.89,white,30,left,heavy),30)
    local update={}
    local info=text(bar,"",0,.015,.574,.97,soft,24,left)
    local gained,boost,kind,loot
    if not trip then
        info.Visible=false
        local function stat(x,w,key,caption,color)
            local pic=key=="Time" and dial(bar,x,.125,.061,.75,false) or icon(bar,key,x,.125,.061,.75)
            local value=text(bar,"",x+.066,.033,w-.066,.509,color,32,left,heavy)
            local title=text(bar,caption,x+.066,.515,w-.066,.421,soft,26,left,heavy)
            return value,title,pic
        end
        gained=stat(.003,.163,"TideCharge","Charge",gold)
        boost,kind,loot=stat(.172,.214,"TideCash","Cash",mint)
        local durationLabel=stat(.386,.203,"Time","Duration",white)
        durationLabel.Text="10 min"
    end
    if trip and not ready then
        info.Visible=false
        live=voyage(trip)
    end
    local action
    if not trip or ready then
        action=button(bar,"Start expedition",.596,0,.4,1,"Primary",function()
        if ready then request("Claim")
        elseif trip then notify("Your crew is still out. "..progress())
        else request("Send",chosen) end
        end)
    end
    local function selectRoute(i)
        if i>boat then notify("You need a better boat. Open the chest and choose Shipyard.") return end
        if trip then notify(progress()) return end
        chosen=i
        for _,refresh in ipairs(update) do refresh() end
        local r=C.routes[i]
        gained.Text="+"..r[6]
        boost.Text="×"..r[8]
        kind.Text=C.lanes[r[7]] or C.lanes[i]
        local lane=r[7] or i
        loot.Image=lane==1 and texture("Cash") or source("Upgrade"..(lane+4))
    end
    for i,r in ipairs(C.routes) do
        local locked=i>boat
        local line=row(i,5,nil,68)
        framed(line,"Route"..i,"Badge",.015,.05,.103,.9)
        text(line,r[1],.133,.036,.36,.42,white,31,left,heavy)
        local seconds=locked and math.floor(r[2]*(1-.06*d.levels[2])+.5) or C.duration(d,i)
        local stamp=seconds%3600==0 and (seconds/3600).." hr" or seconds%60==0 and (seconds/60).." min" or duration(seconds)
        dial(line,.131,.466,.045,.431,false)
        text(line,stamp,.183,.461,.124,.452,soft,29,left,heavy)
        icon(line,"SurfTarget",.311,.453,.049,.451)
        text(line,C.chance(d,i).."%",.366,.461,.118,.452,soft,29,left,heavy)
        local lo,hi=C.range(d,i)
        icon(line,"Shell",.493,.248,.058,.504)
        text(line,lo.."–"..hi,.556,.18,.175,.64,rgb(255,198,222),26,left,heavy)
        local hit=make("TextButton",line,{Text="",BackgroundTransparency=1,AutoButtonColor=false,Size=UDim2.fromScale(1,1)})
        local chip=plate(hit,"Secondary",.862,.5,.248,.72)
        chip.AnchorPoint=Vector2.new(.5,.5)
        chip.Active=false
        chip.Selectable=false

        local size=make("UIScale",chip,{Scale=1})
        local badge=icon(chip,locked and "Lock" or "TideTick",.012,.156,.208,.688)
        local caption=text(chip,"",.2,.08,.77,.84,white,24,nil,heavy)
        fitCaption(caption,24)
        update[i]=function()
            local picked=chosen==i
            paint(line,locked and "CardLocked" or picked and "CardSelected" or "Card")
            paint(chip,locked and "Locked" or "Secondary",locked or picked or trip~=nil)
            badge.Visible=locked or picked
            caption.Text=locked and ("Boat level "..i) or picked and (trip and (ready and "Back" or "At sea") or "Selected") or trip and "" or "Select"
            caption.TextColor3=locked and soft or picked and mint or white
            caption.Position=UDim2.fromScale(badge.Visible and .215 or .03,badge.Visible and .08 or .035)
            caption.Size=UDim2.fromScale(badge.Visible and .766 or .94,.84)
            size.Scale=1
        end
        update[i]()
        bind(hit,function() selectRoute(i) end,function(hot,down)
            if locked or trip or chosen==i then return end
            ease(size,.1,{Scale=down and .94 or hot and 1.068 or 1})
        end)
    end
    if ready then
        action("Upgrade","Collect shells")
        info.Text="Your cargo is ready!"
    elseif not trip then
        selectRoute(chosen)
    end
end
local function treasury()
    local setWallet=wallet()
    local boat=d.boat
    local function option(index,pic,border,name,detail,caption,skin,target)
        local line=row(index,3,"MenuRow",84)
        framed(line,pic,border,.022,.096,.144,.808)
        text(line,name,.184,.088,.404,.435,white,36,left,heavy)
        text(line,detail,.184,.506,.414,.38,soft,27,left,bold)
        button(line,caption,.603,.154,.369,.692,skin,function() render(target) end,true)
    end
    option(1,"Boat"..boat,"Badge",C.boats[boat],"Level "..boat,"My boat","Secondary","Ship")
    option(2,"Shell","BadgeGold","Income boosts","Earn more in every world","Upgrade","Upgrade","Income")
    option(3,"Shop","BadgeViolet","Shell shop","Buy bonus shells","Shop","Premium","Shop")
    if d.trip then
        if d.trip.finish<=clock() then
            text(bar,"Your cargo is ready!",0,0,.548,1,white,30,left,heavy)
            button(bar,"Collect shells",.575,0,.424,.985,"Primary",function() request("Claim") end)
        else
            live=voyage(d.trip)
        end
    end
    redraw=function() setWallet(preview()) end
end
local function upgrades(ship)
    local setWallet=wallet()
    local updates={}
    local nextBoat=ship and d.boat<5
    local count=ship and (nextBoat and 5 or 4) or 6
    if nextBoat then
        local b=d.boat
        local cost=C.boatCosts[b]
        local set=entry(1,count,"Boat"..(b+1),C.boats[b+1],"Unlock "..C.routes[b+1][1].."   ×"..C.yields[b+1].." shells","","Primary",function()
            if d.trip then notify("Collect your cargo before changing boats.")
            elseif d.shells<cost then notify("You need "..(cost-d.shells).." more earned shells.")
            else request("Boat",b) end
        end)
        table.insert(updates,function(v)
            set((v.trip or v.shells<cost) and "Locked" or "Primary",v.trip and "At sea" or tostring(cost),"Shell")
        end)
    end
    local names={"Route success","Sailing time","Shell rewards","Double catch"}
    for i=ship and 1 or 5,ship and 4 or 10 do
        local u=C.upgrades[i]
        local set,detail,name=entry(i+(nextBoat and 1 or 0),count,"Upgrade"..i,"","","","Upgrade",function()
            request("Upgrade",i)
        end)
        local line=name.Parent
        name.Size=UDim2.fromScale(.374,.43)
        local level=text(line,"",.51,.075,.148,.43,soft,25,nil,heavy)
        detail.Size=UDim2.fromScale(.12,.386)
        local arrow=icon(line,"TideNext",.263,.503,.042,.384)
        local nextValue=text(line,"",.323,.5,.325,.41,mint,25,left,heavy)
        table.insert(updates,function(v)
            local n=v.levels[i]
            local cost=C.price(i,n)
            local cap=n>=u[3]
            local function val(k)
                if i==4 then return (5+k*u[4]).."%" end
                return (i==2 and "−" or "+")..k*u[4].."%"
            end
            name.Text=names[i] or (i==10 and "Income speed" or u[1])
            level.Text=n.." / "..u[3]
            detail.Text=n==0 and i~=4 and "0%" or val(n)
            arrow.Visible=not cap
            nextValue.Text=cap and "Max level" or val(n+1)
            local funds=v.shells+(ship and 0 or v.paid)
            if cap then set("Locked","Max","Selected")
            else set(funds<cost and "Locked" or "Upgrade",tostring(cost),not ship and v.paid>=cost and "GoldenShell" or "Shell") end
        end)
    end
    footer(ship and "Shipyard upgrades use earned shells." or "Bonus shells are spent first.",function() render("Treasury") end)
    redraw=function()
        local v=preview()
        setWallet(v)
        for _,fn in ipairs(updates) do fn(v) end
    end
end
local prices,fetching={},{}
local function shop()
    text(meta,"Spend bonus shells on permanent income boosts.",0,0,1,1,soft,28,nil,heavy)
    local captions={}
    for i,pack in ipairs(C.shop) do
        local id=pack[1]
        local on=id>0 and not temporary
        local _,_,_,_,caption=entry(i,4,"Pack"..i,pack[2].." Bonus Shells",({"A handful","Small pouch","Treasure chest","Royal chest"})[i],on and "Buy" or "Unavailable",on and "Premium" or "Locked",function()
            if on then Market:PromptProductPurchase(Player,id)
            else notify("Purchases are off in this session.") end
        end)
        if on then
            captions[id]=caption
            if not prices[id] and not fetching[id] then
                fetching[id]=true
                task.spawn(function()
                    local ok,data=pcall(function() return Market:GetProductInfoAsync(id,Enum.InfoType.Product) end)
                    fetching[id]=nil
                    if ok and data and data.PriceInRobux then
                        prices[id]=data.PriceInRobux
                        if page=="Shop" and redraw then redraw() end
                    end
                end)
            end
        end
    end
    redraw=function()
        for id,l in pairs(captions) do l.Text=prices[id] and "R$ "..prices[id] or "Buy" end
    end
    footer("Only earned shells count on the leaderboard.",function() render("Treasury") end)
end
local function blessing()
    local colors={rgb(112,255,156),rgb(102,205,255),rgb(255,120,111),gold,rgb(255,130,212)}
    icon(meta,"Charge",0,0,.075,.53)
    local count=text(meta,"",.082,0,.399,.52,white,31,left,heavy)
    fitCaption(count,31)
    local prompt=text(meta,"",.486,0,.505,.52,gold,28,Enum.TextXAlignment.Right,heavy)
    fitCaption(prompt,28)
    local rail=box(meta,.008,.54,.984,.088,ink,6)
    local fill=box(rail,0,0,0,1,mint,6)
    local function column(str,x,w)
        local l=text(meta,str,x,.664,w,.335,soft,23,nil,heavy)
        fitCaption(l,23)
        return l
    end
    column("Currency",.105,.327)
    column("Trip bonus",.452,.295)
    local labelRight=column("Blessing",.764,.228)
    local timers={}
    for i,lane in ipairs(C.lanes) do
        local line=row(i,5,nil,68)
        framed(line,"Upgrade"..(i+4),nil,.014,.052,.097,.892)
        local name=text(line,lane,.125,.09,.317,.82,white,31,left,heavy)
        fitCaption(name,31)
        local timer=dial(line,.456,.258,.05,.484,d.boosts[i]>clock())
        local factor=text(line,"",.517,.033,.222,.49,mint,26,nil,heavy)
        local leftText=text(line,"",.517,.503,.222,.438,white,26,nil,heavy)
        fitCaption(factor,26)
        fitCaption(leftText,26)
        local off=text(line,"—",.46,.08,.28,.84,soft,29,nil,heavy)
        local b=text(line,"×"..C.blessing[i],.762,.069,.222,.862,colors[i],37,nil,heavy)
        fitCaption(b,37)
        timers[i]={timer,factor,leftText,off}
    end
    local hint=text(bar,"",.003,.015,.565,.96,soft,26,left,heavy)
    local activeClock=dial(bar,.008,.135,.064,.73,d.bless>clock())
    local set=button(bar,"",.585,.01,.412,.98,"Primary",function()
        if d.bless>clock() then notify("All five boosts are already active.")
        elseif d.charge<100 then notify("Collect your cargo at the pier to earn charge.")
        else request("Bless") end
    end)
    local previous
    live=function()
        local now=clock()
        local leftTime=d.bless-now
        local active=leftTime>0
        local enough=d.charge>=100
        local state=tostring(active).."/"..d.charge
        if state~=previous then
            previous=state
            count.Text=enough and d.charge.." charge stored" or d.charge.." / 100 charge"
            prompt.Text=active and "All 5 boosts are active" or "All 5 boosts for 30 min"
            labelRight.Text=active and "Active now" or "If activated"
            fill.Size=UDim2.fromScale(math.clamp(d.charge/100,0,1),1)
            activeClock.Visible=active
            hint.Position=UDim2.fromScale(active and .083 or .003,.015)
            hint.Size=UDim2.fromScale(active and .48 or .565,.96)
            if active then
                set("Locked","Active","Selected")
            elseif enough then
                hint.Text="Spend 100 charge to start."
                set("Primary","Use 100 charge")
            else
                hint.Text="Collect your cargo to earn charge."
                set("Locked","Need "..(100-d.charge).." more charge")
            end
        end
        if active then hint.Text="Time left   "..duration(leftTime) end
        local ticking=active
        for i,t in ipairs(timers) do
            local seconds=d.boosts[i]-now
            local on=seconds>0
            t[1].Visible=on
            t[2].Visible=on
            t[3].Visible=on
            t[4].Visible=not on
            if on then
                ticking=true
                t[2].Text="×"..C.routes[i][8]
                t[3].Text=duration(seconds)
            end
        end
        if not ticking and spin then stopHands() end
    end
end

local guides={
    Help={"Where do I start?",{"See that reef? It's a minute away on your first run.","Pick Coral Reef, then hit Start expedition.","You can head back to the buttons. I'll handle the boat.","Come back for your shells, a 10-minute boost and charge."}},
    Ships={"Can this boat go farther?",{"The skiff stays close to shore.","Save 60 pink shells for the Sloop.","Open Shipyard at the chest. That gets you to Tropical Island."}},
    Odds={"What if I miss the island?",{"Say you set out for Lost Island and miss it.","We'll stop at Tropical Island instead.","You still get shells. Even a miss pays at least 65% of the listed minimum.","Miss the same route twice and the third trip lands there."}},
    Boost={"What's the star for?",{"That's charge for the board behind me.","Spend 100 and all five currencies earn more for half an hour.","The board holds 200. Use some before it fills up."}},
    Wallet={"Pink or gold shells?",{"Pink ones come back on the boat. Spend them anywhere here.","Gold ones are for income boosts only.","The chest spends gold first, so you can save pink for a boat."}},
    Time={"Do I have to stay here?",{"Nope. You can even log off.","Your cargo waits until you pick it up.","That's when the ten minutes start."}}
}
local farewells={"See you later","Never mind","I'll be back","Maybe later"}
local greetings=0
local function welcome()
    greetings=greetings%3+1
    local boat=C.boats[d.boat]
    local lines={
        "I've got the "..boat.." ready. Where to?",
        "Same stretch of water today, or somewhere new?",
        "Want another run? I've still got the map out."
    }
    if d.boat==1 then lines[2]="Back to the reef? I know a good spot." end
    return lines[greetings]
end
local exitChoice=0
local function chat(which,trip,ready)
    exitChoice=exitChoice%#farewells+1
    local bye={farewells[exitChoice],close}
    local function option(str,target) return {str,function() render(target) end} end
    local map=option(trip and "Check on my boat" or "Show me the map","Routes")
    if which=="Talk" then
        local intro=ready and {"You're just in time. We brought the cargo in."}
            or trip and {"Still out by "..C.routes[trip.destination][1]..". About "..duration(trip.finish-clock()).." to go."}
            or d.completed==0 and {"First time out? The reef's a minute from here.","I'll bring the shells back here. You can keep playing."}
            or {welcome()}
        converse(intro,{ready and {"Let's see the haul",function() request("Claim") close() end} or map,option("I've got a question","Guide"),bye})
    elseif which=="Guide" then
        converse({}, {option("First trip and timing","First"),option("Boats and routes","More"),option("Shells and boosts","Benefits"),option("Back","Talk")})
    elseif which=="First" or which=="More" or which=="Benefits" then
        local a,b="Help","Time"
        if which=="More" then a,b="Ships","Odds" elseif which=="Benefits" then a,b="Wallet","Boost" end
        converse({}, {option(guides[a][1],a),option(guides[b][1],b),option("Back","Guide"),bye})
    else
        converse(guides[which][2],{map,option("One more question","Guide"),bye})
    end
end
local titles={
    Routes={"Choose a route","Map"},Treasury={"Shell chest","Chest"},Ship={"Shipyard","Helm"},
    Shop={"Shell shop","Shop"},Income={"Income boosts","Upgrade5"},Bless={"Ocean Blessing","Blessing"}
}
render=function(which,keep)
    if not d then net:FireServer("Sync") return end
    local trip=d.trip
    local ready=trip and trip.finish<=clock()
    local desc=titles[which]
    if not desc and keep and speechGui.Enabled then return end
    stopHands()
    page=which
    mult.Visible=false
    live,redraw=nil,nil
    if not desc then chat(which,trip,ready) return end
    local opening=not shade.Active
    silence()
    resize()
    if opening then modal(true) end
    local walletPage=which=="Treasury" or which=="Shop" or which=="Ship" or which=="Income"
    local homePage=which=="Treasury"
    meta.Position=UDim2.fromScale(.032,walletPage and .159 or .148)
    meta.Size=UDim2.fromScale(.936,walletPage and .143 or which=="Bless" and .147 or .094)
    scroll.Position=UDim2.fromScale(.031,walletPage and .312 or which=="Bless" and .30 or .245)
    scroll.Size=UDim2.fromScale(.938,homePage and not trip and .62 or walletPage and .528 or which=="Bless" and .54 or .592)
    local old=scroll.CanvasPosition
    meta:ClearAllChildren()
    bar:ClearAllChildren()
    fitters={}
    scroll:ClearAllChildren()
    scroll.CanvasPosition=Vector2.zero
    make("UIListLayout",scroll,{Padding=UDim.new(0,homePage and 12 or 3),SortOrder=Enum.SortOrder.LayoutOrder})
    local k=desc[2]
    heading.Image=(k=="Map" or k=="Chest" or k=="Blessing") and texture(k) or source(k)
    title.Text=which=="Routes" and trip and (ready and "Cargo ready" or "At sea") or desc[1]
    if which=="Routes" then routes()
    elseif which=="Treasury" then treasury()
    elseif which=="Shop" then shop()
    elseif which=="Bless" then blessing()
    else upgrades(which=="Ship") end
    if redraw then redraw() end
    if live then live() end
    local token=serial
    if keep then task.defer(function() if token==serial then scroll.CanvasPosition=old end end) end
end
local stationParts={}
local scope
local function available()
    return Player:GetAttribute("EconomyReady") and Player:GetAttribute("Portal_ToWorld2") and Player:GetAttribute("ProfileMode")=="main"
end
local function open(kind)
    if page then return end
    if not available() then notify("Unlock World 2 on your main profile.") return end
    if not d then net:FireServer("Sync") notify("Loading expeditions…") return end
    if kind=="Talk" then chosen=nil end
    station=kind
    focus=stationParts[kind]
    if kind=="Treasury" then
        if not lidControl then close() return end
        page="Opening"
        mult.Visible=false
        lidControl(true)
        return
    end
    render(kind)
end
local function attach(site)
    local npc=site:FindFirstChild("4rwzk")
    local head=npc and npc:FindFirstChild("HumanoidRootPart")
    local chest=site:FindFirstChild("Treasury")
    local body=chest and chest:FindFirstChild("Treasury")
    local lid=chest and chest:FindFirstChild("OpeningLid")
    local board=site:FindFirstChild("ExpeditionBoard_UI",true)
    local rank=site:FindFirstChild("ShellLeaderboard_UI",true)
    if not (head and body and lid and lid.PrimaryPart and board and rank) then return end
    local owned={}
    local function own(o) table.insert(owned,o) return o end
    local function prompt(p,kind,text,key)
        stationParts[kind]=p
        local holder=p:FindFirstChild(key) or p
        local o=own(make("ProximityPrompt",holder,{ActionText=text,ObjectText=kind=="Talk" and "Captain 4rwzk" or kind=="Bless" and "Ocean Blessing" or "Shell Treasury",HoldDuration=0,MaxActivationDistance=11,RequiresLineOfSight=false,Enabled=false}))
        o.Triggered:Connect(function() open(kind) end)
        return o
    end
    local prompts={Talk=prompt(head,"Talk","Talk","Dialogue"),Treasury=prompt(body,"Treasury","Open","Interact"),Bless=prompt(board,"Bless","View","Display")}
    face=npc:FindFirstChild("Head") or head
    local amount=own(make("BillboardGui",playerGui,{Name="MyShells",Adornee=body:FindFirstChild("BalanceAnchor") or body,AlwaysOnTop=true,LightInfluence=0,MaxDistance=42,Size=UDim2.fromOffset(254,46)}))
    local badge=box(amount,0,0,1,1,ink)
    badge.BackgroundTransparency=1
    make("UIListLayout",badge,{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,VerticalAlignment=Enum.VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,5)})
    local cash=label(badge,"",0,0,.6,.88,rgb(255,183,211),29,nil,heavy)
    cash.TextTransparency=.065
    cash.UIStroke.Color=rgb(62,23,57)
    cash.UIStroke.Thickness=2.6
    cash.UIStroke.Transparency=.15
    local shell=image(badge,"Shell",0,0,1,1)
    shell.LayoutOrder=2
    shell.Size=UDim2.fromOffset(38,38)
    local measure=game:GetService("TextService")
    local function balance(n)
        local text=tostring(n)
        if cash.Text==text then return end
        cash.Text=text
        cash.Size=UDim2.fromOffset(math.min(203,measure:GetTextSize(text,29,heavy,Vector2.new(1000,90)).X+6),40)
    end
    local function screen(part,height)
        local o=own(make("SurfaceGui",gui,{Name="Local_"..part.Name,Adornee=part,Face=Enum.NormalId.Front,CanvasSize=Vector2.new(800,height),LightInfluence=0,AlwaysOnTop=false,MaxDistance=95}))
        return box(o,0,0,1,1,ink)
    end
    local panel1=screen(board,450)
    icon(panel1,"Charge",.065,.024,.093,.17)
    label(panel1,"OCEAN BLESSING",.06,.06,.88,.15,gold,46,nil,heavy)
    local fleetIcon=image(panel1,"Boat1",.077,.19,.105,.175)
    local level=label(panel1,"",.2,.22,.452,.124,white,34,left,heavy)
    local charge=label(panel1,"",.66,.22,.26,.124,gold,34,Enum.TextXAlignment.Right,heavy)
    local rail=box(panel1,.08,.397,.84,.086,card,12)
    local fill=box(rail,0,0,0,1,white,12)
    gradient(fill,rgb(16,196,254),rgb(106,255,201),0)
    box(rail,.497,-.19,.006,1.38,gold)
    local status=label(panel1,"",.06,.53,.88,.17,white,44,nil,heavy)
    local timer=label(panel1,"",.06,.734,.88,.16,ice,31)
    local panel2=screen(rank,800)
    icon(panel2,"Anchor",.043,.025,.103,.103)
    label(panel2,"TOP SHELLS",.06,.027,.88,.099,gold,55,nil,heavy)
    label(panel2,"LIFETIME VOYAGE REWARDS",.06,.127,.88,.052,ice,26)
    local names,scores={},{}
    for i=1,8 do
        local strip=box(panel2,.04,.195+(i-1)*.096,.92,.084,i%2==1 and card or navy,10)
        label(strip,tostring(i),.01,.1,.1,.8,i<4 and gold or teal,32)
        names[i]=label(strip,"",.13,.1,.55,.8,white,30,left)
        scores[i]=label(strip,"",.68,.1,.29,.8,gold,29,Enum.TextXAlignment.Right)
    end
    local home=lid:GetPivot()
    local anim=own(make("NumberValue",gui,{Value=0}))
    local opened=false
    local tween
    anim.Changed:Connect(function(value)
        if lid.Parent then lid:PivotTo(home*CFrame.Angles(math.rad(100*value),0,0)) end
    end)
    local function moveLid(want,instant)
        if opened==want and not instant then return end
        opened=want
        local previous=tween
        tween=nil
        if previous then previous:Cancel() end
        prompts.Treasury.Enabled=false
        amount.Enabled=false
        if instant then
            anim.Value=0
            if lid.Parent then lid:PivotTo(home) end
            return
        end
        local target=want and 1 or 0
        local length=math.max(.08,(want and .42 or .32)*math.abs(target-anim.Value))
        local motion=Tween:Create(anim,TweenInfo.new(length,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Value=target})
        tween=motion
        motion.Completed:Once(function(state)
            if motion~=tween then return end
            tween=nil
            if state~=Enum.PlaybackState.Completed or not want then return end
            if page~="Opening" or station~="Treasury" or focus~=body then return end
            local ch=Player.Character
            local root=ch and ch:FindFirstChild("HumanoidRootPart")
            local hum=ch and ch:FindFirstChildOfClass("Humanoid")
            if not (root and hum and hum.Health>0 and available() and body.Parent and lid.Parent and (root.Position-body.Position).Magnitude<=11.75) then
                close()
                return
            end
            lid:PivotTo(home*CFrame.Angles(math.rad(100),0,0))
            render("Treasury")
        end)
        motion:Play()
    end
    lidControl=moveLid
    local function draw()
        if not d then return end
        balance(d.shells+d.paid)
        level.Text=C.boats[d.boat].."   Lv. "..d.boat
        fleetIcon.Image=art:WaitForChild("Boat"..d.boat).Image
        charge.Text=d.charge.."/200"
        local width=math.clamp(d.charge/200,0,1)
        if fill.Size.X.Scale~=width then ease(fill,.22,{Size=UDim2.fromScale(width,1)}) end
        status.Text=progress()
        timer.Text=d.bless>clock() and "Blessing    "..duration(d.bless-clock()) or d.charge>=100 and "Blessing ready" or "Collect "..(100-d.charge).." more charge to activate"
        for i=1,8 do
            names[i].Text=top[i] and top[i].name or "—"
            scores[i].Text=top[i] and tostring(top[i].score) or ""
        end
    end
    local function step(root)
        local nearest,best=nil,11
        if root and not page then
            for key,p in pairs(stationParts) do
                local dist=(root.Position-p.Position).Magnitude
                if dist<best then nearest,best=key,dist end
            end
        end
        for key,o in pairs(prompts) do o.Enabled=key==nearest end
        amount.Enabled=page==nil
        panel1.Parent.Enabled=not speechGui.Enabled
        panel2.Parent.Enabled=not speechGui.Enabled
    end
    local function clear()
        if lidControl==moveLid then lidControl=nil end
        moveLid(false,true)
        close()
        face=nil
        if tween then tween:Cancel() end
        if lid.Parent then lid:PivotTo(home) end
        for _,o in ipairs(owned) do o:Destroy() end
        table.clear(stationParts)
    end
    draw()
    return {draw=draw,step=step,clear=clear,site=site,valid=function()return face and face:IsDescendantOf(site) and head:IsDescendantOf(site) and body:IsDescendantOf(site) and board:IsDescendantOf(site) and rank:IsDescendantOf(site) and lid:IsDescendantOf(site) end}
end
local lastReady
net.OnClientEvent:Connect(function(kind,value,msg,temp,id,ok)
    if kind=="Top" then top=value if scope then scope.draw() end return end
    if kind=="Retry" then
        local item=flight
        if item and item.id==value and item.round<14 then task.delay(.18,function() transmit(item) end) end
        return
    end
    if kind=="Error" then notify(value) return end
    if kind~="State" then return end
    local last=d
    if last and value.rev<last.rev then return end
    d=value
    temporary=temp
    local complete=flight and flight.id==id and flight
    if complete then
        flight=nil
        if complete.op=="Improve" then
            if ok then flush() else queued={} end
        end
    end
    if scope then scope.draw() end
    if last and last.trip and not d.trip and d.completed>last.completed then
        if not reward(last,d,msg or "") and msg then notify(msg) end
        close()
        return
    end
    if msg then notify(msg) end
    if not page or page=="Opening" then return end
    if last and not last.trip and d.trip then close() return end
    if page=="Talk" and not speechGui.Enabled then render("Talk") return end
    if redraw and (not last or last.boat==d.boat) then redraw() return end
    if last and last.rev~=d.rev then render(page,true) end
end)
local function sync()
    net:FireServer("Sync")
end
sync()
local second=-1
local mooring=H:GetAttribute("Berth")
local stop,level
local function trip() return d and d.trip end
script.Destroying:Connect(function() if stop then stop(true) end end)
local function tick()
    local ch=Player.Character
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    local dist=root and (mooring.Position-root.Position).Magnitude or math.huge
    local hum=page and ch and ch:FindFirstChildOfClass("Humanoid")
    if page and (not root or not hum or hum.Health<=0 or not focus or not focus.Parent or (root.Position-focus.Position).Magnitude>11.75 or not available()) then close() end
    if scope and (dist>240 or not scope.site:IsDescendantOf(workspace) or not scope.valid()) then scope.clear() scope=nil end
    if not scope and dist<210 then
        local decor=workspace:FindFirstChild("Decor")
        local w=decor and decor:FindFirstChild("DecorW2")
        local pier=w and w:FindFirstChild("SunsetPier")
        local site=pier and pier:FindFirstChild("Expeditions")
        if site then scope=attach(site) end
    end
    if scope then scope.step(root) end
    local wanted=dist<(level and 230 or 205) and d and d.boat or nil
    if wanted~=level then
        if stop then stop() stop=nil end
        level=nil
        if wanted then
            local model=H.Fleet:FindFirstChild("Level"..wanted)
            if model then stop=animate(model,mooring,wanted,trip) level=wanted end
        end
    end
    local t=clock()
    if t==second then return end
    second=t
    updateTotal()
    if not d then if t%5==0 then sync() end return end
    if scope then scope.draw() end
    if d.trip and t>=d.trip.finish and lastReady~=d.trip.finish then
        lastReady=d.trip.finish
        notify("Your crew is back! Collect your shells at the pier.")
        if page=="Treasury" or page=="Routes" then render(page) elseif page=="Talk" and speechGui.Adornee==face then render(page) end
    end
    if page and shade.Active and live then live() end
end
while task.wait(.16) do
    local ok,err=pcall(tick)
    if not ok then warn("Harbor client",err) task.wait(2) end
end
