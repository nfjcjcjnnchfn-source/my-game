local Player=game:GetService("Players").LocalPlayer
local Shared=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Market=game:GetService("MarketplaceService")
local UIS=game:GetService("UserInputService")
local H=Shared:WaitForChild("Harbor")
local net=H:WaitForChild("Channel")
local C=table.clone(require(H:WaitForChild("Config")))
if C.boats[1]=="Skiff" then
    C.boats={"Basic Boat","Sailboat","Fishing Boat","Explorer Ship","Royal Ship"}
end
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
    local home=base*CFrame.new(0,0,level==1 and 0 or 1.75+math.max(0,hull.Size.Z-4.4)*.5)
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
local ink,navy,card,teal,gold,ice,white,red=rgb(51,27,41),rgb(79,40,35),rgb(132,66,42),rgb(32,213,191),rgb(255,201,92),rgb(193,220,238),rgb(250,253,255),rgb(255,92,100)
local bold,heavy=Enum.Font.FredokaOne,Enum.Font.FredokaOne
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
local function typeSize(n)
    return n>=40 and 46 or n>=30 and 34 or 28
end
local function label(p,text,x,y,w,h,color,max,align,font)
    local o=make("TextLabel",p,{Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h),BackgroundTransparency=1,Text=text,TextColor3=color or white,TextScaled=true,TextWrapped=true,Font=font or bold,TextXAlignment=align or Enum.TextXAlignment.Center})
    make("UIStroke",o,{Color=ink,Thickness=(max or 24)>=23 and 3.15 or 2.4,Transparency=.13,LineJoinMode=Enum.LineJoinMode.Round,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual})
    make("UITextSizeConstraint",o,{MaxTextSize=typeSize(max or 24),MinTextSize=10})
    return o
end
local left=Enum.TextXAlignment.Left
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
local tide={
    Robux="78643996321687",
    Active="72007674298165",
    BasicBoat="97754841022500",
    Blessing="129881454990037",
    BlessingFrame="125474199241179",
    Board="118175940617049",
    BoardHeader="123428835411964",
    Boat="111280968515319",
    Boat2="137255401277437",
    Boat3="126062072693011",
    Boat4="78418621542048",
    Boat5="88000482500735",
    Bonus="116008603991570",
    Boost="101465637181915",
    Bronze="94193518077917",
    Cancel="117547810685800",
    Cash="107806639420756",
    Charge="133915846735023",
    ChargeFill="119789299055901",
    ChargeTrack="96807192758401",
    Chest="90972310536384",
    Close="86249272712479",
    Clover="95800099363871",
    Coral="126954873928487",
    Dialogue="115043093450215",
    Disabled="72806467842891",
    Divider="101922221375672",
    Down="87683735196096",
    Earned="114737659006214",
    Focus="99406451821352",
    Frame="104752833665038",
    Go="102803038736585",
    Gold="84329299013681",
    GoldenShell="92429496889382",
    Income="113572164883851",
    Island="140620742861956",
    Lagoon="137467651035064",
    Lock="138598348999211",
    Map="130064940504659",
    MenuRow="76768357816090",
    Next="112887718788740",
    Ocean="95996028650841",
    Picked="105077590957386",
    Plate="126494520332800",
    Pointer="98880412820200",
    RankBronze="123160029561428",
    RankGold="101543522437579",
    RankRow="127472276666768",
    RankSilver="94820298247746",
    Rays="95284981024773",
    Route1="109587592858257",
    Route2="87361686887843",
    Route3="130201880243340",
    Route4="89020987362307",
    Route5="82545905870917",
    Row="86364776718726",
    Shell="73094229975806",
    Shop="95165549026694",
    Silver="99290393855880",
    Speed="97346917699237",
    Target="82158218706514",
    Temple="88601303279415",
    Tick="78213840128775",
    TimerBase="85112296259212",
    TimerHand="136971942174133",
    Unavailable="109663007078442",
    Voyage="100889405700418",
}
local alias={Boat1="BasicBoat",Upgrade1="Target",Upgrade4="Clover",Upgrade5="Cash",Upgrade10="Speed",Selected="Tick"}
local function compact(v)
    if v<1000 then return (tostring(math.floor(v*10+.5)/10):gsub("%.0$","")) end
    local units={"K","M","B","T","Qa","Qi","Sx","Sp","Oc","No","Dc"}
    local i=0
    while v>=999.95 and i<#units do i=i+1 v=v/1000 end
    if v>1e5 then return string.format("%.2g",v*1000^i) end
    return (string.format("%.1f",v):gsub("%.0$",""))..units[i]
end
local function priceTag(n)
    if n<1000 or n%100~=0 then return tostring(n) end
    return compact(n)
end
local function texture(key)
    return "rbxassetid://"..tide[key]
end
local function assetName(k)
    return "Reef"..k
end
local function preloadTide()
    local provider=game:GetService("ContentProvider")
    local names={}
    local seen={} for k,id in pairs(tide) do if k~="Dialogue" and k~="Focus" and not seen[id] then seen[id]=true table.insert(names,k) end end
    local order={Robux=1,Divider=2,Frame=3,Close=4,Row=5,Shop=6,Go=7,Boat=8,Picked=9,Unavailable=10,MenuRow=11,Plate=12}
    table.sort(names,function(a,b)
        local i,j=order[a] or 99,order[b] or 99
        if i==j then return a<b end
        return i<j
    end)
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
            if not ok then warn("Pier 2.1 preload",err) end
        end
        load(group)
        local retry={}
        local function loaded(o)
            return results[o.Image:match("%d+$")]==Enum.AssetFetchStatus.Success
        end
        for _,o in ipairs(group) do if not loaded(o) then table.insert(retry,o) end end
        if #retry>0 then task.wait(.35) load(retry) end
        for _,o in ipairs(group) do
            if loaded(o) then total=total+1 else warn("Pier 2.1.1 | CHECK",o.Name,o.Image,tostring(results[o.Image:match("%d+$")] or "no status")) end
            o:Destroy()
        end
    end
    print("Pier 2.1.1 | "..total.."/"..#names.." images preloaded")
end
task.spawn(preloadTide)
local function image(p,name,x,y,w,h)
    local key=name:match("^Reef(.+)") or name:match("^Tide(.+)") or name:match("^Surf(.+)")
    if not key and name~="Shop" then key=alias[name] or (tide[name] and name) end
    local uri=key and texture(key) or art:WaitForChild(name).Image
    local pic=make(key=="Close" and "ImageButton" or "ImageLabel",p,{
        Name=key and assetName(key) or name,Image=uri,BackgroundTransparency=1,
        BorderSizePixel=0,ImageTransparency=0,ImageColor3=Color3.new(1,1,1),
        ScaleType=Enum.ScaleType.Fit,Active=false,Selectable=false,
        Position=UDim2.fromScale(x,y),Size=UDim2.fromScale(w,h)})
    return pic
end
local playerGui=gui.Parent
local function ease(o,t,props)
    local tw=Tween:Create(o,TweenInfo.new(t,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props)
    tw:Play()
    return tw
end
local function sound(name,id,volume)
    return make("Sound",gui,{Name=name,SoundId="rbxassetid://"..id,Volume=volume})
end
local typing=sound("CaptainType","130979951587367",.46)
local hover=sound("HarborHover","139800881181209",.23)
local click=sound("HarborClick","127105730240202",.38)
local fx={}
for name,id in pairs({Purchase="112283037672337",Upgrade="133457364311560",Error="550209561",Select="17208396156",Reward="134821092416328",ChestOpen="109370283097402",Send="117570443671176",Complete="138121518391022",Bless="70798998135942",Boat="2789429656",DoubleCatch="72777660773179"}) do
    fx[name]=sound("Reef"..name,id,name=="Error" and .27 or .48)
end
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
        if not unused[slot.Name] and not alias[slot.Name] and (slot.Name=="Shop" or not tide[slot.Name]) and (slot:IsA("ImageLabel") or slot:IsA("ImageButton")) and slot.Image~="" and not seen[slot.Image] then
            seen[slot.Image]=true
            local main=slot.Name:match("^Pack") or slot.Name:match("^Route") or slot.Name:match("^Boat") or slot.Name=="Shop" or slot.Name=="Shell" or slot.Name=="GoldenShell"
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
task.spawn(function()
    local sounds={click,hover,typing,fx.Select,fx.Purchase}
    task.spawn(warm,sounds)
    local rest={}
    for _,soundEffect in pairs(fx) do
        if soundEffect~=fx.Select and soundEffect~=fx.Purchase then table.insert(rest,soundEffect) end
    end
    warm(rest)
end)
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
Player:GetAttributeChangedSignal("ReefMuted"):Connect(function()
    if Player:GetAttribute("ReefMuted")==true then
        for _,effect in pairs(fx) do effect:Stop() end
        typing:Stop() click:Stop() hover:Stop()
    end
end)
local play=(function()
-- Bundled AudioController
return function(player,owner,effects,click)
    local pools={}
    local last,chain=-1,0
    local function register(sample,count,rich)
        local list={sample}
        for i=2,count do
            local copy=sample:Clone()
            copy.Name=sample.Name..i
            copy.Parent=sample.Parent
            list[i]=copy
        end
        pools[sample]={list=list,next=1,rich=rich,volume=sample.Volume}
    end
    register(click,5,false)
    for _,sample in ipairs({effects.Upgrade,effects.Boat,effects.Purchase}) do register(sample,8,true) end
    local link=player:GetAttributeChangedSignal("ReefMuted"):Connect(function()
        if player:GetAttribute("ReefMuted") then
            for _,pool in pairs(pools) do
                for _,s in ipairs(pool.list) do s:Stop() end
            end
        end
    end)
    owner.Destroying:Connect(function() link:Disconnect() end)
    return function(sample)
        if player:GetAttribute("ReefMuted") then return end
        local pool=pools[sample]
        if not pool then
            sample:Stop()
            sample.TimePosition=0
            sample:Play()
            return
        end
        local list=pool.list
        local index,active=nil,0
        for n=0,#list-1 do
            local i=(pool.next+n-1)%#list+1
            if list[i].IsPlaying then active=active+1 elseif not index then index=i end
        end
        index=index or pool.next
        pool.next=index%#list+1
        local sound=list[index]
        if sound.IsPlaying then sound:Stop() end
        if pool.rich then
            local now=time()
            chain=math.clamp(chain-math.max(0,now-last-.42)*12+1,0,5)
            last=now
            sound.PlaybackSpeed=1+.035*chain
        end
        sound.Volume=pool.volume/math.sqrt(1+active*.55)
        sound.TimePosition=0
        sound:Play()
    end
end

end)()(Player,gui,fx,click)
local function tap()
    play(click)
end
local lastHover=-1
local function bind(o,fn,paint)
    local hot,down,pressed=false,false,false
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
        if o.Active then pressed=true tap() down=true paint(hot,true) end
    end)
    o.MouseButton1Up:Connect(function() down=false paint(hot,false) end)
    o.Activated:Connect(function()
        if not o.Active then return end
        down=false
        paint(hot,false)
        if not pressed then tap() end
        pressed=false
        fn()
    end)
end
local mint=rgb(66,242,198)
local soft=rgb(193,215,238)
local cocoa=rgb(53,32,49)
local function text(p,str,x,y,w,h,tone,max,align,font)
    local t=label(p,str,x,y,w,h,tone,max,align,font)
    local edge=t.UIStroke
    if p.Name~="ReefFrame" and p.Name~="ReefBoat" and p.Name~="ReefGo" and p.Name~="ReefBoost" and p.Name~="ReefShop" and p.Name~="ReefDisabled" then
        t.TextColor3=tone==mint and rgb(0,99,68) or tone==gold and rgb(143,62,0) or tone==soft and rgb(82,53,54) or cocoa
        edge.Enabled=false
    end
    edge.Transparency=.02
    local function weight()
        if not t.TextScaled then return end
        local px=math.min(max or 24,t.AbsoluteSize.Y*.85, t.TextBounds.Y>0 and t.TextBounds.Y or 48)
        edge.Thickness=math.clamp(px*.105+.65,1.8,5.4)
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
local function source(key)
    local id=alias[key] or key
    if key~="Shop" and tide[id] then return texture(id) end
    return art:WaitForChild(key).Image
end

local skins={Active="Active",Plate="Plate",Voyage="Voyage",Frame="Frame",Card="Row",MenuRow="MenuRow",CardLocked="Unavailable",CardSelected="Picked",Earned="Earned",Bonus="Bonus",Primary="Go",Secondary="Boat",Premium="Shop",Upgrade="Boost",Locked="Disabled"}
local function paint(o,key,hidden)
    local uri=texture(skins[key])
    if o.Image~=uri then o.Image=uri end
    o.ImageTransparency=hidden and 1 or 0
end
local function plate(parent,key,x,y,w,h)
    local o=image(parent,assetName(skins[key]),x,y,w,h)
    o.ScaleType=Enum.ScaleType.Stretch
    return o
end
local measureButton=game:GetService("TextService")
local function fitCaption(l,limit)
    limit=typeSize(limit)
    l.TextScaled=false
    l.TextWrapped=false
    local function fit()
        local area=l.AbsoluteSize
        if area.X<2 or area.Y<2 then return end
        local width=measureButton:GetTextSize(l.Text,limit,heavy,Vector2.new(8192,512)).X
        local size=math.floor(math.min(limit,area.Y*.79,limit*(area.X-5)/math.max(1,width)))
        l.TextSize=math.clamp(size,11,limit)
        l.UIStroke.Thickness=math.clamp(l.TextSize*.108+.65,1.8,5)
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
    gradient(l,white,rgb(255,228,184))
    fitCaption(l,cap)
    local arrow=dropdown and icon(skin,"SurfDown",.766,.21,.164,.48)
    local mark=icon(skin,"Lock",.078,.153,.211,.611)
    local padlock=icon(skin,"Lock",.754,.211,.156,.48)
    local tint
    local lastStamp
    local current=key
    local function set(name,caption,symbol)
        local stamp=name.."|"..caption.."|"..(symbol or "")
        if stamp==lastStamp then return end
        lastStamp=stamp
        if tint then tint:Cancel() tint=nil end
        skin.ImageColor3=Color3.new(1,1,1)
        current=name
        paint(skin,name)
        l.Text=caption
        local flat=name=="Locked"
        l.TextColor3=white
        l.UIGradient.Enabled=not flat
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
        if arrow then ease(arrow,.09,{Position=UDim2.fromScale(.766,down and .25 or hot and .224 or .21)}) end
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
    local str=tostring(text):gsub(utf8.char(8226)," "):gsub(utf8.char(183)," ")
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
local harborView=(function()
-- Bundled HarborView
local tween = game:GetService("TweenService")
local input = game:GetService("UserInputService")
local measure = game:GetService("TextService")
local view = {}
local plum = Color3.fromRGB(51,27,41)
local coin = "rbxassetid://78643996321687"
local function create(class,parent,props)
	local item=Instance.new(class)
	for key,value in pairs(props) do item[key]=value end
	item.Parent=parent
	return item
end
local function edge(parent,thickness,context)
	return create("UIStroke",parent,{Color=plum,Thickness=thickness,LineJoinMode=Enum.LineJoinMode.Round,
		ApplyStrokeMode=context and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border})
end
local function smooth(item,seconds,values)
	local move=tween:Create(item,TweenInfo.new(seconds,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),values)
	move:Play()
	return move
end

function view.price(caption)
	local skin=caption.Parent
	local badge=create("ImageLabel",skin,{Name="Robux",AnchorPoint=Vector2.new(.5,.5),BackgroundTransparency=1,Image=coin,ImageColor3=Color3.new(1,1,1),ScaleType=Enum.ScaleType.Fit,Visible=false,Active=false,ZIndex=caption.ZIndex})
	local number=create("TextLabel",skin,{Name="Price",BackgroundTransparency=1,Text="",TextColor3=Color3.new(1,1,1),Font=Enum.Font.FredokaOne,AnchorPoint=Vector2.new(0,.5),Visible=false,TextWrapped=false,AutoLocalize=false,ZIndex=caption.ZIndex})
	local stroke=edge(number,3,true)
    local ratio
    local function layout()
        if not ratio then return end
        local w,h=skin.AbsoluteSize.X,skin.AbsoluteSize.Y
        if w<2 or h<2 then return end
        local font=math.max(1,math.floor(math.min(34,h*.61,w*.85/(ratio+1.29))))
        local side,gap,width=math.floor(font*1.1+.5),math.max(3,math.floor(font*.17)),math.ceil(ratio*font)
        local x=(w-width-side-gap)/2
        badge.Size=UDim2.fromScale(side/w,side/h)
        badge.Position=UDim2.fromScale((x+side*.5)/w,.46)
        badge.Visible=true
        number.TextSize=font
        stroke.Thickness=math.clamp(font*.106+.65,1.25,4.5)
        number.Position=UDim2.fromScale((x+side+gap)/w,.46)
        number.Size=UDim2.fromScale((width+3)/w,.9)
        number.Visible=true
        caption.Visible=false
    end
    skin:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    return function(price)
        if not price or number.Text==tostring(price) then return end
        number.Text=tostring(price)
        ratio=measure:GetTextSize(number.Text,100,number.Font,Vector2.new(4096,256)).X/100
        layout()
    end
end

function view.charge(parent)
	local rail=create("Frame",parent,{Name="ChargeTrack",BorderSizePixel=0,Position=UDim2.new(.008,3,.513,0),Size=UDim2.new(.984,-6,.139,0),BackgroundColor3=Color3.fromRGB(88,49,53),ClipsDescendants=true})
	create("UISizeConstraint",rail,{MinSize=Vector2.new(0,8)})
	local function rounded(item)
		create("UICorner",item,{CornerRadius=UDim.new(.5,0)})
	end
	rounded(rail)
	edge(rail,2)
	local mask=create("Frame",rail,{Name="Inset",BackgroundTransparency=1,Position=UDim2.fromOffset(2,2),Size=UDim2.new(1,-4,1,-4),ClipsDescendants=true})
	local fill=create("Frame",mask,{Name="Charge",BorderSizePixel=0,Size=UDim2.fromScale(0,1),BackgroundColor3=Color3.fromRGB(21,211,163),Visible=false})
	rounded(fill)
	local rim=edge(fill,1)
	rim.Color=Color3.fromRGB(12,91,80)
	local shine=create("UIGradient",fill,{Rotation=18,Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0,Color3.fromRGB(11,201,151)),
		ColorSequenceKeypoint.new(.42,Color3.fromRGB(11,201,151)),
		ColorSequenceKeypoint.new(.48,Color3.fromRGB(103,246,201)),
		ColorSequenceKeypoint.new(.53,Color3.fromRGB(197,255,225)),
		ColorSequenceKeypoint.new(.59,Color3.fromRGB(11,201,151)),
		ColorSequenceKeypoint.new(1,Color3.fromRGB(11,201,151))
	}),Offset=Vector2.new(-1,0)})
	fill.BackgroundColor3=Color3.new(1,1,1)
	local progress=create("NumberValue",rail,{Name="Fraction",Value=0})
	local motion,sweep,enabled,goal
	local function draw()
		local width,height=mask.AbsoluteSize.X,mask.AbsoluteSize.Y
		local amount=math.clamp(progress.Value,0,1)
		local span=width*amount
		fill.Visible=span>=1 and height>=1
		if not fill.Visible then return end
		local diameter=math.min(height,span)
		fill.Size=UDim2.fromScale(amount,diameter/height)
		fill.Position=UDim2.fromScale(0,(1-diameter/height)*.5)
		rim.Enabled=span>=height
	end
	local function animate(on)
		if enabled==on then return end
		enabled=on
		if sweep then sweep:Cancel() sweep=nil end
		shine.Offset=Vector2.new(-1,0)
		if on then
			sweep=tween:Create(shine,TweenInfo.new(.92,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,false,2.4),{Offset=Vector2.new(1,0)})
			sweep:Play()
		end
	end
	mask:GetPropertyChangedSignal("AbsoluteSize"):Connect(draw)
	progress.Changed:Connect(draw)
	rail.Destroying:Connect(function()
		if motion then motion:Cancel() end
		animate(false)
	end)
	return function(amount)
		if amount==nil then animate(false) return end
		local nextGoal=math.clamp(amount/100,0,1)
		animate(nextGoal>0)
		if goal==nextGoal then return end
		goal=nextGoal
		if motion then motion:Cancel() end
		motion=smooth(progress,.38,{Value=goal})
	end
end

local function timer(seconds)
	if seconds>=3600 then return string.format("%d:%02d:%02d",math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60) end
	return string.format("%02d:%02d",math.floor(seconds/60),seconds%60)
end

function view.mount(gui,player,source)
	local host=create("Frame",gui,{Name="TemporaryBoosts",AnchorPoint=Vector2.new(1,1),BackgroundTransparency=1,Size=UDim2.new(1,-24,0,56),ZIndex=4,Visible=false})
	local colors={Color3.fromRGB(133,255,176),Color3.fromRGB(122,207,255),Color3.fromRGB(255,142,129),Color3.fromRGB(255,221,89),Color3.fromRGB(255,142,222)}
	local rows={}
	local function add(i)
		local group=create("CanvasGroup",host,{Name="Bonus"..i,BackgroundTransparency=1,AnchorPoint=Vector2.new(1,1),GroupTransparency=1,Visible=false})
		local pic=create("ImageLabel",group,{Name="Currency",BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit,Image=source("Upgrade"..(i+4))})
		local function label(name,color)
			local node=create("TextLabel",group,{Name=name,Font=Enum.Font.FredokaOne,TextColor3=color,Text="",BackgroundTransparency=1,AutoLocalize=false,TextScaled=true,TextWrapped=false})
			local stroke=edge(node,2,true)
			return node,stroke
		end
		local value,border=label("Multiplier",colors[i])
		local time,left=label("Time",Color3.fromRGB(255,243,211))
		rows[i]={group=group,pic=pic,value=value,time=time,border=border,left=left}
		return rows[i]
	end
	local function layout()
		local count=0
		for _,row in pairs(rows) do if row.on then count=count+1 end end
		if count==0 then return end
		local width=math.min(114,math.floor(host.AbsoluteSize.X/count))
		if width<=0 then return end
		local small=width<88
		local height=small and 65 or 50
		local offset=input.TouchEnabled and math.min(160,gui.AbsoluteSize.Y*.30) or 14
		host.Position=UDim2.new(1,-12,1,-offset)
		host.Size=UDim2.new(1,-24,0,height)
		local slot=0
		for i=1,5 do
			local row=rows[i]
			if row and row.on then
				local group=row.group
				group.Size=UDim2.fromOffset(width,height)
				local pos=UDim2.new(1,-width*slot,1,0)
				if row.pos~=pos or not group.Visible then
					row.pos=pos
					if not group.Visible then group.Position=pos+UDim2.fromOffset(0,6) end
					smooth(group,.22,{Position=pos})
				end
				group.Visible=true
				row.pic.Position=small and UDim2.fromScale(.25,0) or UDim2.fromScale(.015,.12)
				row.pic.Size=small and UDim2.fromScale(.5,.4) or UDim2.fromScale(.33,.76)
				local x,w=small and .045 or .35,small and .91 or .62
				row.value.Position=UDim2.fromScale(x,small and .41 or .06)
				row.value.Size=UDim2.fromScale(w,small and .29 or .48)
				row.time.Position=UDim2.fromScale(x,small and .72 or .57)
				row.time.Size=UDim2.fromScale(w,small and .23 or .34)
				row.border.Thickness=small and 1.65 or 2.5
				row.left.Thickness=small and 1.35 or 1.8
				slot=slot+1
			end
		end
	end
	local function refresh(hidden)
		local ready=not hidden and player:GetAttribute("EconomyReady") and player:GetAttribute("ProfileMode")=="main" and not player:GetAttribute("BoostsOff")
		local now=math.floor(workspace:GetServerTimeNow())
		local count=0
		for i=1,5 do
			local factor=player:GetAttribute("TimedFactor"..i) or 1
			local deadline=player:GetAttribute("TimedEnd"..i) or 0
			local on=ready and factor>1 and deadline>now
			local row=rows[i]
			if on then
				count=count+1
				row=row or add(i)
				row.value.Text="×"..(string.format("%.4f",factor):gsub("0+$",""):gsub("%.$",""))
				row.time.Text=timer(deadline-now)
				if not row.on then
					row.on=true
					smooth(row.group,.19,{GroupTransparency=0})
				end
			elseif row and row.on then
				row.on=false
				local fade=smooth(row.group,.14,{GroupTransparency=1})
				fade.Completed:Once(function()
					if not row.on then row.group.Visible=false end
				end)
			end
		end
		if count>0 then host.Visible=true layout()
		elseif hidden then host.Visible=false end
	end
	host:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	return refresh,host
end

return view

end)()
local refreshBoosts,boostPanel=harborView.mount(gui,Player,source)
local function updateTotal()
    refreshBoosts(page~=nil)
end
local bonusLink=Player:GetAttributeChangedSignal("OceanRevision"):Connect(updateTotal)
script.Destroying:Connect(function()
    bonusLink:Disconnect()
    boostPanel:Destroy()
end)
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
    play(msg:find("Golden catch",1,true) and fx.DoubleCatch or fx.Reward)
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
local boatOrder
local redraw,render,live
local function project(data,i)
    local u=C.upgrades[i]
    local n=data.levels[i]
    if n>=u[3] then return false,"That's the highest level." end
    local cost=C.price(i,n)
    local bonus=math.min(data.paid,cost)
    local need=cost-bonus-data.shells
    if need>0 then
        return false,"You need "..need.." more shells."
    end
    data.paid=data.paid-bonus
    data.shells=data.shells-cost+bonus
    data.levels[i]=n+1
    return true
end
local function preview()
    local view=table.clone(d)
    view.levels=table.clone(d.levels)
    if (flight and flight.op=="Boat" and flight.rev==d.rev) or boatOrder==d.boat then
        local cost=C.boatCosts[d.boat]
        if cost and view.paid+view.shells>=cost then
            local goldUsed=math.min(cost,view.paid)
            view.paid=view.paid-goldUsed
            view.shells=view.shells-(cost-goldUsed)
        end
    end
    if flight and flight.op=="Improve" and flight.rev==d.rev then
        for _,i in ipairs(flight.arg) do project(view,i) end
    end
    for _,i in ipairs(queued) do project(view,i) end
    return view
end
local dispatch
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
                dispatch.finish(item,true)
                flight=nil
                boatOrder=nil
                queued={}
                if redraw and page then redraw() end
                if live and page then live() end
                notify("Save not confirmed. Check your balance.")
                net:FireServer("Sync")
            end
        end)
    end)
end
local function submit(op,arg)
    sequence=sequence+1
    flight={op=op,arg=arg,rev=d.rev,id=sequence,round=0}
    if op=="Send" then dispatch.start(flight) end
    transmit(flight)
end
local function flush()
    if flight then return end
    if boatOrder then
        local index=boatOrder
        boatOrder=nil
        if index==d.boat and not d.trip and C.boatCosts[index] and d.shells+d.paid>=C.boatCosts[index] then
            submit("Boat",index)
            return
        end
        notify("Check the shipyard price.")
    end
    if #queued==0 then return end
    local group=queued
    queued={}
    submit("Improve",group)
end
local function request(op,i)
    if not page or not d then return end
    if op=="Upgrade" then
        if flight and flight.op~="Improve" and flight.op~="Boat" then notify("Finishing your last order…") return end
        if #queued>=32 then notify("Saving your upgrades…") return end
        local ok,msg=project(preview(),i)
        if not ok then play(fx.Error) notify(msg) return end
        table.insert(queued,i)
        play(fx.Upgrade)
        if not flight then flush() end
        if redraw then redraw() end
        return
    end
    if op=="Boat" and flight and flight.op=="Improve" then
        if boatOrder then return end
        local view=preview()
        local cost=C.boatCosts[i]
        if not cost or view.boat~=i or view.trip then return end
        if view.paid+view.shells<cost then notify("Not enough shells.") return end
        boatOrder=i
        if redraw then redraw() end
        return
    end
    if flight or #queued>0 then
        if flight and flight.op==op then return end
        notify("Finishing your last order…")
        return
    end
    submit(op,i or 0)
    if op=="Boat" and redraw then redraw() end
    if op=="Bless" and live then live() end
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
    local h=math.floor(math.min(v.Y*.952,math.max(math.min(590,v.Y*.94),w*.82)))
    if w>0 and h>0 then stage.Size=UDim2.fromOffset(w,h) end
end
shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local heading=icon(panel,"TideMap",.039,.019,.09,.112)
local title=text(panel,"",.147,.019,.72,.116,white,48,left,heavy)
gradient(title,white,rgb(255,229,181))
local meta=box(panel,.042,.16,.916,.083,ink)
meta.BackgroundTransparency=1
local scroll=make("ScrollingFrame",panel,{Name="Entries",BackgroundTransparency=1,Size=UDim2.fromScale(.93,.625),Position=UDim2.fromScale(.035,.25),BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=0,ScrollingDirection=Enum.ScrollingDirection.Y})
local bar=box(panel,.032,.855,.936,.102,ink)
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
        stage.Visible=true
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
-- Independent of the teleport controller. A pending Send owns this layer.
dispatch=(function()
    local layer=make("ScreenGui",playerGui,{
        Name="HarborDispatch",DisplayOrder=gui.DisplayOrder+10,ResetOnSpawn=false,
        Enabled=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    layer.IgnoreGuiInset=true
    layer.ScreenInsets=Enum.ScreenInsets.None
    layer.ClipToDeviceSafeArea=false
    local cover=make("TextButton",layer,{
        Name="Scrim",Text="",AutoButtonColor=false,Selectable=false,Active=true,
        AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(2,2),
        BackgroundColor3=rgb(17,23,37),BackgroundTransparency=.5,BorderSizePixel=0})
    local spin=make("ImageLabel",layer,{
        Name="Compass",BackgroundTransparency=1,BorderSizePixel=0,AnchorPoint=Vector2.new(.5,1),
        Position=UDim2.new(.5,0,.5,-4),Size=UDim2.fromOffset(68,68),Image="rbxassetid://17119858971"})
    local caption=label(layer,"Loading",0,0,1,1,white,34,nil,heavy)
    caption.AnchorPoint=Vector2.new(.5,0)
    caption.Position=UDim2.new(.5,0,.5,7)
    caption.Size=UDim2.new(.94,0,0,46)
    caption.UIStroke.Color=rgb(16,14,25)
    caption.UIStroke.Transparency=0
    local owner,link,epoch=nil,nil,0
    local function fit()
        local size=layer.AbsoluteSize
        local side=math.clamp(math.floor(math.min(size.X,size.Y)*.088+.5),48,90)
        spin.Size=UDim2.fromOffset(side,side)
    end
    layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    task.spawn(function() warm({spin}) end)
    local function finish(item,restore)
        if not owner or (item and item~=owner) then return end
        owner=nil
        if link then link:Disconnect() link=nil end
        epoch=epoch+1
        local token=epoch
        if restore and page=="Routes" and shade.Active then
            stage.Visible=true
            stage.Interactable=true
            backdrop.Enabled=true
            blur.Enabled=true
        end
        cover.Active=false
        cover.Interactable=false
        ease(cover,.14,{BackgroundTransparency=1})
        ease(spin,.14,{ImageTransparency=1})
        ease(caption,.14,{TextTransparency=1})
        ease(caption.UIStroke,.14,{Transparency=1})
        task.delay(.15,function()
            if token==epoch and layer.Parent then layer.Enabled=false end
        end)
    end
    local function start(item)
        if owner then return end
        epoch=epoch+1
        owner=item
        stage.Visible=false
        stage.Interactable=false
        backdrop.Enabled=false
        blur.Enabled=false
        layer.Enabled=true
        cover.Active=true
        cover.Interactable=true
        fit()
        spin.Rotation=0
        caption.Text="Loading"
        local elapsed,step=0,0
        cover.BackgroundTransparency=.5
        spin.ImageTransparency=0
        caption.TextTransparency=0
        caption.UIStroke.Transparency=0
        -- Supersede any unfinished fade from a previous request.
        ease(cover,.06,{BackgroundTransparency=.5})
        ease(spin,.06,{ImageTransparency=0})
        ease(caption,.06,{TextTransparency=0})
        ease(caption.UIStroke,.06,{Transparency=0})
        link=Run.RenderStepped:Connect(function(dt)
            if owner~=item then return end
            elapsed=elapsed+dt
            spin.Rotation=(elapsed*288)%360
            local n=math.floor(elapsed*4)
            if n~=step then
                step=n
                caption.Text=(elapsed>=8 and "Checking expedition" or "Loading")..string.rep(".",n%4)
            end
        end)
    end
    script.Destroying:Connect(function()
        epoch=epoch+1
        owner=nil
        if link then link:Disconnect() end
        layer:Destroy()
    end)
    return {start=start,finish=finish}
end)()
local speechGui=make("BillboardGui",playerGui,{Name="CaptainDialogue",Active=true,Enabled=false,AlwaysOnTop=true,LightInfluence=0,ClipsDescendants=false,MaxDistance=90,Size=UDim2.fromOffset(390,164),ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local dialogue=(function()
-- Bundled HarborDialogue
local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local divider="rbxassetid://101922221375672"
local cream=Color3.new(1,1,1)
local mint=Color3.fromRGB(83,255,216)
local font=Enum.Font.FredokaOne
local metrics=game:GetService("TextService")

return function(player,gui,make,ease,bind,play,typing)
    local connections={}
    local generation=0
    local function stop()
        generation=generation+1
        for _,link in ipairs(connections) do link:Disconnect() end
        table.clear(connections)
        typing:Stop()
        gui.Enabled=false
        gui:ClearAllChildren()
        gui.Adornee=nil
        player:SetAttribute("HarborTalking",false)
    end
    local function plate(y,height,text,color,choice)
        local frame=make("Frame",gui,{BackgroundTransparency=1,Position=UDim2.fromScale(0,y),Size=UDim2.fromScale(1,height)})
        local hit=make("TextButton",frame,{Name="Reply",Text="",Active=choice,Selectable=choice,AutoButtonColor=false,BackgroundTransparency=1,Size=UDim2.fromScale(1,1)})
        local words=make("TextLabel",hit,{Name="Words",Text=text,Font=font,TextScaled=not choice,
            TextWrapped=not choice,AutoLocalize=false,MaxVisibleGraphemes=choice and -1 or 0,
            TextColor3=color,BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),
            Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.93,.90),TextSize=32})
        local edge=make("UIStroke",words,{Color=Color3.fromRGB(18,10,25),Thickness=3.5,Transparency=0,
            ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual,LineJoinMode=Enum.LineJoinMode.Round})
        if choice then
            local scale=make("UIScale",words,{Scale=1})
            local measured=metrics:GetTextSize(text,40,font,Vector2.new(4096,256)).X
            local function fit()
                local size=hit.AbsoluteSize
                if size.X<1 or size.Y<1 then return end
                local px=math.clamp(math.floor(math.min(42,size.Y*.58,(size.X*.86-6)*40/math.max(1,measured))),10,42)
                words.TextSize=px
                edge.Thickness=math.clamp(px*.112,1.85,4.7)
            end
            hit:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
            fit()
            return {frame=frame,hit=hit,words=words,scale=scale}
        end
        make("UITextSizeConstraint",words,{MaxTextSize=35,MinTextSize=9})
        local times={}
        local duration=0
        for i,j in utf8.graphemes(text) do
            table.insert(times,duration)
            local char=text:sub(i,j)
            duration=duration+.014+(char:match("[,%.!?]") and .065 or 0)
        end
        return {frame=frame,words=words,edge=edge,times=times,at=0}
    end
    local function show(face,lines,answers,close)
        stop()
        local token=generation
        local skip=0
        local function valid() return token==generation end
        local function watch(signal,fn) table.insert(connections,signal:Connect(fn)) end
        if not face or not face.Parent then close() return end
        player:SetAttribute("HarborTalking",true)
        gui.Adornee=face
        gui.Enabled=true
        local count=#answers
        local choosing=false
        local lastW,lastH
        local function align()
            local camera=workspace.CurrentCamera
            local anchor=gui.Adornee
            if not camera or not anchor or not anchor.Parent then close() return end
            local v=camera.ViewportSize
            if v.X<90 or v.Y<110 then return end
            local pt,visible=camera:WorldToViewportPoint(anchor.Position)
            if not visible then
                if anchor==face then close() end
                return
            end
            local w=math.min(560,v.X-24)
            local h=math.min(choosing and count*82 or 122,v.Y-68)
            local gap=math.clamp(900/math.max(1,pt.Z),34,84)
            local x,y=pt.X-gap-w/2,pt.Y
            if x<w/2+10 then
                x=pt.X+gap+w/2
                if x+w/2>v.X-10 then
                    x=v.X/2
                    y=pt.Y+(pt.Y<v.Y*.5 and 1 or -1)*(h/2+55)
                end
            end
            x=math.clamp(x,w/2+8,v.X-w/2-8)
            y=math.clamp(y,h/2+48,v.Y-h/2-10)
            if w~=lastW or h~=lastH then
                lastW,lastH=w,h
                gui.Size=UDim2.fromOffset(w,h)
            end
            gui.SizeOffset=Vector2.new((x-pt.X)/w,(pt.Y-y)/h)
        end
        watch(run.RenderStepped,align)
        watch(input.InputBegan,function(event)
            local key=event.KeyCode
            local kind=event.UserInputType
            if input:GetFocusedTextBox() then return end
            if key==Enum.KeyCode.Space or key==Enum.KeyCode.ButtonA or kind==Enum.UserInputType.Touch or kind==Enum.UserInputType.MouseButton1 then skip=skip+1 end
        end)
        align()
        if not valid() then return end
        local function reveal(rows,hold)
            local start=time()
            local cycle=generation
            local mark=skip
            play(typing)
            repeat
                run.RenderStepped:Wait()
                if not valid() or cycle~=generation then return false end
                local done=true
                for i,row in ipairs(rows) do
                    local age=skip~=mark and math.huge or time()-start-(i-1)*.095
                    if age>=0 then
                        while row.at<#row.times and row.times[row.at+1]<=age do row.at=row.at+1 end
                        if row.words.MaxVisibleGraphemes~=row.at then row.words.MaxVisibleGraphemes=row.at end
                    end
                    if row.at<#row.times then done=false end
                end
            until done
            typing:Stop()
            local untilTime=time()+hold
            while valid() and skip==mark and time()<untilTime do run.RenderStepped:Wait() end
            return valid()
        end
        local function say(text,color,hold)
            local cycle=generation
            local row=plate(0,1,text,color,false)
            if not reveal({row},hold) then return false end
            ease(row.words,.12,{TextTransparency=1})
            ease(row.edge,.12,{Transparency=1})
            task.wait(.13)
            if not valid() or cycle~=generation then return false end
            row.frame:Destroy()
            return true
        end
        task.spawn(function()
            for _,line in ipairs(lines) do
                if not valid() or not say(line,cream,math.clamp(#line*.017,.32,1.1)) then return end
            end
            if not valid() then return end
            if count==0 then close() return end
            choosing=true
            align()
            if not valid() then return end
            for i,answer in ipairs(answers) do
                if i>1 then
                    make("ImageLabel",gui,{Name="Divider"..i,Image=divider,
                        BackgroundTransparency=1,BorderSizePixel=0,Active=false,
                        ScaleType=Enum.ScaleType.Stretch,AnchorPoint=Vector2.new(.5,.5),
                        Position=UDim2.fromScale(.5,(i-1)/count),Size=UDim2.new(.92,0,0,3)})
                end
                local row=plate((i-1+.04)/count,.92/count,answer[1],cream,true)
                bind(row.hit,function()
                    if not valid() or not choosing then return end
                    choosing=false
                    stop()
                    answer[2]()
                end,function(hot,down)
                    if not valid() or not choosing then return end
                    ease(row.scale,down and .05 or .12,{Scale=down and .97 or hot and 1.055 or 1})
                    ease(row.words,.10,{TextColor3=(hot or down) and mint or cream})
                end)
            end
        end)
    end
    return {show=show,stop=stop}
end

end)()(Player,speechGui,make,ease,bind,play,typing)
local function silence()
    serial=serial+1
    dialogue.stop()
end
local lidControl
local chargeBar
local function close()
    if chargeBar then chargeBar(nil) chargeBar=nil end
    dispatch.finish(nil,false)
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
local function converse(lines,answers)
    serial=serial+1
    if shade.Active then modal(false) end
    dialogue.show(face,lines,answers,close)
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
        local spacing=7
        local h=math.max(minimum or 68,math.floor((scroll.AbsoluteSize.Y-spacing*(count-1)-2)/count))
        line.Size=UDim2.new(1,0,0,h)

    end
    fit()
    table.insert(fitters,fit)
    return line
end
local function framed(parent,key,border,x,y,w,h)
    local factor=1
    return icon(parent,key,x+w*(1-factor)*.5,y+h*(1-factor)*.5,w*factor,h*factor)
end
local function entry(i,n,key,name,info,action,skin,fn)
    local r=row(i,n,"Card",76)
    local badge=framed(r,key,nil,.017,.064,.104,.872)
    local nameLabel=text(r,name,.135,.091,.528,.394,white,33,left,heavy)
    local detail=text(r,info,.135,.495,.531,.382,soft,26,left)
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
        desc.TextColor3=skin=="Earned" and rgb(125,18,66) or rgb(102,49,10)
        fitCaption(desc,31)
        return count
    end
    local a=slot(0,"Earned","Shell","Earned Shells",rgb(255,174,216))
    local b=slot(.508,"Bonus","GoldenShell","Bonus Shells",rgb(255,221,114))
    return function(v)
        a.Text=compact(v.shells)
        b.Text=compact(v.paid)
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
    local large=false
    icon(boatCard,"Boat"..boat,.029,large and -.16 or .039,.225,large and 1.32 or .92)
    fitCaption(text(boatCard,C.boats[boat],.269,.067,.679,.866,white,34,left,heavy),34)
    icon(chanceCard,"Upgrade4",.061,.082,.17,.836)
    fitCaption(text(chanceCard,(5+4*d.levels[4]).."% double catch",.242,.055,.715,.89,white,30,left,heavy),30)
    local update={}
    local info=text(bar,"",0,.015,.574,.97,soft,24,left)
    local gained,boost,kind,loot,durationLabel
    local function travelTime(seconds)
        if seconds%3600==0 then return math.floor(seconds/3600).." hr" end
        if seconds<3600 and seconds%60==0 then return math.floor(seconds/60).." min" end
        return duration(seconds)
    end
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
        durationLabel=stat(.386,.203,"Time","Duration",white)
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
        if i>boat then play(fx.Error) notify("You need a better boat. Open the chest and choose Shipyard.") return end
        if trip then notify(progress()) return end
        local previous=chosen
        chosen=i
        if previous~=i then
            play(fx.Select)
            if update[previous] then update[previous]() end
            update[i]()
        end
        durationLabel.Text=travelTime(C.duration(d,i))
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
        local tile=icon(line,"Tide"..({"Coral","Island","Lagoon","Ocean","Temple"})[i],.012,.08,.11,.84)
        tile.ScaleType=Enum.ScaleType.Stretch
        tile.ImageTransparency=locked and .52 or 0
        local emblem=framed(line,"Route"..i,"Badge",.015,.05,.103,.9)
        emblem.ImageTransparency=locked and .23 or 0
        local short=stage.AbsoluteSize.X<535
        text(line,r[1],.133,.04,short and .56 or .36,.42,white,31,left,heavy)
        local seconds=locked and math.floor(r[2]*(1-.06*d.levels[2])+.5) or C.duration(d,i)
        local stamp=travelTime(seconds)
        dial(line,.131,.47,.053,.423,false)
        text(line,stamp,.19,.46,.127,.45,soft,29,left,heavy)
        icon(line,"SurfTarget",.321,.47,.052,.423)
        text(line,C.chance(d,i).."%",.377,.46,.11,.45,soft,29,left,heavy)
        local lo,hi=C.range(d,i)
        icon(line,"Shell",.493,short and .49 or .248,.058,short and .39 or .504)
        text(line,compact(lo).."–"..compact(hi),.556,short and .46 or .18,.175,short and .45 or .64,white,26,left,heavy).TextColor3=rgb(146,18,69)
        local hit=make("TextButton",line,{Text="",BackgroundTransparency=1,AutoButtonColor=false,Size=UDim2.fromScale(1,1)})
        local chip=plate(hit,"Secondary",.862,.5,.248,.72)
        chip.AnchorPoint=Vector2.new(.5,.5)
        chip.Active=false
        chip.Selectable=false

        local size=make("UIScale",chip,{Scale=1})
        local badge=icon(chip,locked and "Lock" or "TideTick",.012,.156,.208,.688)
        local caption=text(chip,"",.2,.08,.77,.84,white,24,nil,heavy)
        fitCaption(caption,24)
        local motion
        update[i]=function()
            if motion then motion:Cancel() motion=nil end
            local picked=chosen==i
            paint(line,locked and "CardLocked" or picked and "CardSelected" or "Card")
            paint(chip,locked and "Locked" or "Secondary",locked or picked or trip~=nil)
            badge.Visible=locked or picked
            caption.Text=locked and ((short and "Lv. " or "Boat level ")..i) or picked and (trip and (ready and "Back" or "At sea") or "Selected") or trip and "" or "Select"
            caption.UIStroke.Enabled=not badge.Visible
            caption.TextColor3=locked and cocoa or picked and rgb(0,80,63) or white
            caption.Position=UDim2.fromScale(badge.Visible and .215 or .03,badge.Visible and .08 or .035)
            caption.Size=UDim2.fromScale(badge.Visible and .766 or .94,.84)
            size.Scale=1
        end
        update[i]()
        bind(hit,function() selectRoute(i) end,function(hot,down)
            if locked or trip or chosen==i then return end
            motion=ease(size,.09,{Scale=down and .94 or hot and 1.05 or 1})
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
        text(line,name,.176,.148,.418,.37,white,36,left,heavy)
        text(line,detail,.176,.518,.418,.31,soft,27,left,bold)
        button(line,caption,.603,.154,.369,.692,skin,function() render(target) end,true)
    end
    option(1,"Boat"..boat,"Badge",C.boats[boat],"Level "..boat,"My boat","Secondary","Ship")
    option(2,"Income","BadgeGold","Income boosts","Boost every world","Upgrade","Upgrade","Income")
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
            elseif d.shells+d.paid<cost then play(fx.Error) notify("You need "..(cost-d.shells-d.paid).." more shells.")
            else request("Boat",b) end
        end)
        table.insert(updates,function(v)
            if boatOrder or (flight and flight.op=="Boat") then set("Locked","Confirming") return end
            set((v.trip or v.shells+v.paid<cost) and "Locked" or "Primary",v.trip and "At sea" or priceTag(cost),v.paid>=cost and "GoldenShell" or "Shell")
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
            local funds=v.shells+v.paid
            if cap then set("Locked","Max","Selected")
            else set(funds<cost and "Locked" or "Upgrade",priceTag(cost),v.paid>=cost and "GoldenShell" or "Shell") end
        end)
    end
    footer("Gold shells are spent first, then pink.",function() render("Treasury") end)
    redraw=function()
        local v=preview()
        setWallet(v)
        for _,fn in ipairs(updates) do fn(v) end
    end
end
local prices,fetching={},{}
local function fetchPrice(id)
    if id<=0 or prices[id] or fetching[id] then return end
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
local pendingProduct
Market.PromptProductPurchaseFinished:Connect(function(userId,id)
    if userId==Player.UserId and pendingProduct==id then pendingProduct=nil end
end)
local function shop()
    text(meta,"Use bonus shells for boats and all upgrades.",0,0,1,1,soft,28,nil,heavy)
    local captions={}
    for i,pack in ipairs(C.shop) do
        local id=pack[1]
        local on=id>0 and not temporary
        local _,_,_,_,caption=entry(i,4,"Pack"..i,compact(pack[2]).." Bonus Shells",({"A handful","Small pouch","Treasure chest","Royal chest"})[i],on and "Buy" or "Unavailable",on and "Premium" or "Locked",function()
            if not on or temporary then notify("Purchases are off in this session.") return end
            if pendingProduct then return end
            pendingProduct=id
            local ok=pcall(function() Market:PromptProductPurchase(Player,id) end)
            if not ok then pendingProduct=nil notify("The purchase window is unavailable.") end
        end)
        if on then
            captions[id]=harborView.price(caption)
            fetchPrice(id)
        end
    end
    redraw=function()
        for id,update in pairs(captions) do update(prices[id]) end
    end
    footer("Only voyage rewards count toward your rank.",function() render("Treasury") end)
end
local function blessing()
    local colors={rgb(1,107,62),rgb(17,80,154),rgb(168,30,49),rgb(141,64,7),rgb(149,23,103)}
    icon(meta,"Charge",.008,.005,.065,.427)
    local count=text(meta,"",.082,0,.399,.45,white,31,left,heavy)
    fitCaption(count,31)
    local prompt=text(meta,"",.486,0,.505,.45,gold,28,Enum.TextXAlignment.Right,heavy)
    fitCaption(prompt,28)
    chargeBar=harborView.charge(meta)
    local function column(str,x,w)
        local l=text(meta,str,x,.664,w,.335,soft,23,nil,heavy)
        fitCaption(l,23)
        return l
    end
    column("Currency",.125,.317)
    column("Trip boost",.46,.28)
    local labelRight=column("Blessing",.762,.222)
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
        b.TextColor3=colors[i]
        fitCaption(b,37)
        timers[i]={timer,factor,leftText,off,line}
    end
    local hint=text(bar,"",.003,.015,.565,.96,soft,26,left,heavy)
    local activeClock=dial(bar,.008,.135,.064,.73,d.bless>clock())
    local set=button(bar,"",.585,.01,.412,.98,"Primary",function()
        if d.bless>clock() then notify("All five boosts are already active.")
        elseif d.charge<100 then play(fx.Error) notify("Collect your cargo at the pier to earn charge.")
        else request("Bless") end
    end)
    local previous
    live=function()
        local now=clock()
        local leftTime=d.bless-now
        local active=leftTime>0
        local enough=d.charge>=100
        local pending=flight and flight.op=="Bless"
        local state=tostring(active).."/"..d.charge.."/"..tostring(pending)
        if state~=previous then
            previous=state
            count.Text=enough and d.charge.." charge stored" or d.charge.." / 100 charge"
            prompt.Text=active and "All 5 boosts are active" or "5 boosts for 30 min"
            labelRight.Text=active and "Active now" or "Blessing"
            chargeBar(d.charge)
            activeClock.Visible=active
            hint.Position=UDim2.fromScale(active and .083 or .003,.015)
            hint.Size=UDim2.fromScale(active and .48 or .565,.96)
            if active then
                set("Locked","Active","Selected")
            elseif pending then
                hint.Text="Activating blessing"
                set("Locked","Activating")
            elseif enough then
                hint.Text="Spend 100 charge to start."
                set("Primary","Use 100 charge")
            else
                hint.Text="Claim cargo to fill the charge bar."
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
            paint(t[5],(on or active) and "Active" or "Card")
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
    Ships={"Can this boat go farther?",{"The Basic Boat can reach Coral Reef.","Save "..C.boatCosts[1].." shells for the Sailboat.","Open Shipyard at the chest. That gets you to Tropical Island."}},
    Odds={"What if I miss the island?",{"Say you set out for Lost Island and miss it.","We'll stop at Tropical Island instead.","You still get shells. Even a miss pays at least 65% of the listed minimum.","Miss the same route twice and the third trip lands there."}},
    Boost={"What's the star for?",{"That's charge for the board behind me.","Spend 100 and all five currencies earn more for half an hour.","The board holds 200. Use some before it fills up."}},
    Wallet={"Pink or gold shells?",{"Pink ones come back on the boat. Spend them anywhere here.","Gold shells buy boats and upgrades too.","Gold is spent first. Only voyage rewards count toward your rank."}},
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
    Shop={"Shell shop","Shop"},Income={"Income boosts","Income"},Bless={"Ocean Blessing","Blessing"}
}
render=function(which,keep)
    if not d then net:FireServer("Sync") return end
    local trip=d.trip
    local ready=trip and trip.finish<=clock()
    local desc=titles[which]
    if not desc and keep and speechGui.Enabled then return end
    stopHands()
    if chargeBar then chargeBar(nil) chargeBar=nil end
    page=which
    boostPanel.Visible=false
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
    scroll.Position=UDim2.fromScale(.032,walletPage and .312 or which=="Bless" and .30 or .245)
    scroll.Size=UDim2.fromScale(.936,homePage and not trip and .647 or walletPage and .528 or which=="Bless" and .54 or .592)
    local old=scroll.CanvasPosition
    meta:ClearAllChildren()
    bar:ClearAllChildren()
    fitters={}
    scroll:ClearAllChildren()
    scroll.CanvasPosition=Vector2.zero
    make("UIListLayout",scroll,{Padding=UDim.new(0,7),SortOrder=Enum.SortOrder.LayoutOrder})
    panel.Image=texture(which=="Bless" and "BlessingFrame" or "Frame")
    local k=desc[2]
    heading.Image=(k=="Map" or k=="Chest" or k=="Blessing") and texture(k) or source(k)
    heading.ImageRectOffset=Vector2.new(0,0) heading.ImageRectSize=Vector2.new(0,0)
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
        if not temporary then for _,pack in ipairs(C.shop) do fetchPrice(pack[1]) end end
        if not lidControl then close() return end
        page="Opening"
        boostPanel.Visible=false
        play(fx.ChestOpen)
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
        o.Style=Enum.ProximityPromptStyle.Default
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
        local text=compact(n)
        if cash.Text==text then return end
        cash.Text=text
        cash.Size=UDim2.fromOffset(math.min(203,measure:GetTextSize(text,29,heavy,Vector2.new(1000,90)).X+6),40)
    end
    local function screen(part,height)
        local o=own(make("SurfaceGui",gui,{Name="Local_"..part.Name,Adornee=part,Face=Enum.NormalId.Front,CanvasSize=Vector2.new(800,height),LightInfluence=0,AlwaysOnTop=false,MaxDistance=95}))
        return box(o,0,0,1,1,ink)
    end
    local panel1=screen(board,450)
    panel1.BackgroundColor3=rgb(77,38,29)
    local banner=image(panel1,"BoardHeader",.008,0,.984,.21)
    banner.ScaleType=Enum.ScaleType.Stretch
    icon(panel1,"Charge",.065,.024,.093,.17)
    label(panel1,"OCEAN BLESSING",.06,.06,.88,.15,gold,46,nil,heavy)
    local fleetIcon=image(panel1,"Boat1",.077,.19,.105,.175)
    local level=label(panel1,"",.2,.22,.452,.124,white,34,left,heavy)
    local charge=label(panel1,"",.66,.22,.26,.124,gold,34,Enum.TextXAlignment.Right,heavy)
    local rail=box(panel1,.08,.397,.84,.086,rgb(47,22,25),12)
    local fill=box(rail,0,0,0,1,white,12)
    local strip=image(fill,"ChargeFill",0,0,1,1)
    strip.ScaleType=Enum.ScaleType.Stretch
    fill.BackgroundTransparency=1

    local status=label(panel1,"",.06,.53,.88,.17,white,44,nil,heavy)
    local timer=label(panel1,"",.06,.734,.88,.16,ice,31)
    local panel2=screen(rank,800)
    panel2.BackgroundTransparency=1
    local boardFace=image(panel2,"Board",0,0,1,1)
    boardFace.ScaleType=Enum.ScaleType.Stretch
    icon(panel2,"GoldenShell",.098,.038,.078,.078)
    icon(panel2,"GoldenShell",.824,.038,.078,.078)
    label(panel2,"Top Shell Collectors",.18,.032,.64,.085,white,41,nil,heavy)
    label(panel2,"Only shells earned on voyages count",.06,.136,.88,.054,rgb(255,240,192),25,nil,heavy)
    local names,scores,rows,portraits={},{},{},{}
    for i=1,8 do
        local medal=({"Gold","Silver","Bronze"})[i]
        local strip=image(panel2,"Rank"..(medal or "Row"),.054,.202+(i-1)*.093,.892,.089)
        strip.ScaleType=Enum.ScaleType.Stretch
        rows[i]=strip
        if medal then icon(strip,medal,.012,.07,.095,.86)
        else text(strip,tostring(i),.01,.1,.1,.8,gold,29,nil,heavy) end
        local portrait=make("ImageLabel",strip,{Size=UDim2.fromScale(.076,.78),Position=UDim2.fromScale(.111,.086),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit})
        portraits[i]=portrait
        names[i]=text(strip,"",.198,.06,.472,.81,cocoa,27,left,heavy)
        scores[i]=text(strip,"",.677,.06,.217,.81,cocoa,27,Enum.TextXAlignment.Right,heavy)
        scores[i].TextColor3=rgb(115,25,67)
        icon(strip,"Shell",.902,.14,.076,.68)
    end
    local empty=label(panel2,"Claim your first cargo to join the board",.08,.36,.84,.145,white,30,nil,heavy)
    local shown={}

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
        fleetIcon.Image=source("Boat"..d.boat)
        charge.Text=d.charge.."/200"
        local width=math.clamp(d.charge/200,0,1)
        if fill.Size.X.Scale~=width then ease(fill,.22,{Size=UDim2.fromScale(width,1)}) end
        status.Text=progress()
        timer.Text=d.bless>clock() and "Blessing    "..duration(d.bless-clock()) or d.charge>=100 and "Blessing ready" or "Collect "..(100-d.charge).." more charge to activate"
        empty.Visible=not top[1]
        local previous={}
        for slot,userId in pairs(shown) do previous[userId]=slot end
        for i=1,8 do
            local row=top[i]
            rows[i].Visible=row~=nil
            if not row then shown[i]=nil end
            if row then
                names[i].Text=row.name
                scores[i].Text=compact(row.score)
                if shown[i]~=row.id then
                    shown[i]=row.id
                    local delta=math.clamp((previous[row.id] or i+1)-i,-2,2)
                    local target=UDim2.fromScale(.054,.202+(i-1)*.093)
                    rows[i].Position=target+UDim2.fromScale(0,delta*.018)
                    ease(rows[i],.23,{Position=target})
                    portraits[i].Image="rbxthumb://type=AvatarHeadShot&id="..row.id.."&w=150&h=150"
                end
            end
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
        if item and item.id==value and not item.retrying and item.round<14 then
            item.retrying=true
            task.delay(math.min(.45,.075*item.round),function()
                item.retrying=nil
                transmit(item)
            end)
        end
        return
    end
    if kind=="Error" then
        if flight and flight.op=="Send" then
            dispatch.finish(flight,true)
            flight=nil
        end
        play(fx.Error) notify(value) return
    end
    if kind~="State" then return end
    local last=d
    if last and value.rev<last.rev then return end
    d=value
    temporary=temp
    updateTotal()
    local complete=flight and flight.id==id and flight
    if flight and flight.op=="Send" and (complete or d.trip) then
        dispatch.finish(flight,not d.trip)
        if not complete then flight=nil end
    end
    if last and d.paid>last.paid and msg and msg:find("Added ",1,true) then play(fx.Purchase) end
    if complete then
        if complete.op=="Improve" then
            if not ok then play(fx.Error) end
        elseif last and complete.op=="Boat" and d.boat>last.boat then play(fx.Boat)
        elseif last and complete.op=="Send" and not last.trip and d.trip then play(fx.Send)
        elseif last and complete.op=="Bless" and d.bless>last.bless then play(fx.Bless)
        elseif d.rev==complete.rev then play(fx.Error) end
        flight=nil
        if complete.op=="Improve" or complete.op=="Boat" then
            if ok then flush() else queued={} boatOrder=nil end
        end
    end
    if scope then scope.draw() end
    if page=="Bless" and live then live() end
    if last and last.trip and not d.trip and d.completed>last.completed then
        if not reward(last,d,msg or "") and msg then notify(msg) end
        close()
        return
    end
    if msg then notify(msg) end
    if not page or page=="Opening" then return end
    if last and not last.trip and d.trip then close() return end
    if page=="Talk" and not speechGui.Enabled then render("Talk") return end
    if page=="Bless" and live then return end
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
        play(fx.Complete)
        notify("Your crew is back! Collect your shells at the pier.")
        if page=="Treasury" or page=="Routes" then render(page) elseif page=="Talk" and speechGui.Adornee==face then render(page) end
    end
    if page and shade.Active and live then live() end
end
while task.wait(.16) do
    local ok,err=pcall(tick)
    if not ok then warn("Harbor client",err) task.wait(2) end
end
