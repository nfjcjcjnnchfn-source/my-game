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
local assets={
    Secondary="82512216793238",GoldenShell="98830286629738",
    Premium="116397544087521",Card="85027271270072",
    Primary="70859717201609",Upgrade="76613263971847"
}
for name,id in pairs(assets) do
    local buttonSlot=name~="GoldenShell" and name~="Card"
    local old=art:FindFirstChild(name)
    if old then old:Destroy() end
    local asset=make(buttonSlot and "ImageButton" or "ImageLabel",art,{Name=name,Image="rbxassetid://"..id,BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit})
    if name~="GoldenShell" then
        asset.ScaleType=Enum.ScaleType.Slice
        asset.SliceCenter=buttonSlot and Rect.new(112,56,700,94) or Rect.new(54,48,970,86)
        asset.SliceScale=buttonSlot and .33 or .5
    end
end
local function image(p,name,x,y,w,h)
    local o=art:FindFirstChild(name):Clone()
    o.Position=UDim2.fromScale(x,y)
    o.Size=UDim2.fromScale(w,h)
    o.Visible=true
    o.BackgroundTransparency=1
    o.Parent=p
    return o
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
    for _,slot in ipairs(art:GetChildren()) do
        if (slot:IsA("ImageLabel") or slot:IsA("ImageButton")) and slot.Image~="" and not seen[slot.Image] then
            seen[slot.Image]=true
            local main=assets[slot.Name] or slot.Name:match("^Boat") or slot.Name=="Frame" or slot.Name=="Close" or slot.Name=="Shop" or slot.Name=="Shell"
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
local function gloss(surface)
    local sheen=box(surface,0,0,1,1,white,10)
    sheen.BackgroundTransparency=.62
    local sweep=make("UIGradient",sheen,{Rotation=22,Offset=Vector2.new(-1,0),Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.37,1),
        NumberSequenceKeypoint.new(.48,.2),NumberSequenceKeypoint.new(.55,.05),
        NumberSequenceKeypoint.new(.56,.72),NumberSequenceKeypoint.new(.62,1),
        NumberSequenceKeypoint.new(1,1)
    })})
    local last=-1
    return function()
        if time()-last<.52 then return end
        last=time()
        sweep.Offset=Vector2.new(-1,0)
        ease(sweep,.49,{Offset=Vector2.new(1,0)})
    end
end
local function play(s)
    s:Stop()
    s.TimePosition=0
    s:Play()
end
local lastHover=-1
local function bind(o,fn,paint)
    local hot,down=false,false
    local last=-1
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
        if not o.Active or time()-last<.06 then return end
        last=time()
        down=false
        paint(hot,false)
        play(click)
        fn()
    end)
end
local lagoon={rgb(89,255,227),rgb(0,172,186),rgb(4,89,126)}
local ocean={rgb(83,166,242),rgb(33,90,181),rgb(14,47,112)}
local sunset={rgb(255,225,111),rgb(255,145,47),rgb(175,68,32)}
local violet={rgb(207,145,255),rgb(139,82,231),rgb(81,41,158)}
local function button(p,text,x,y,w,h,color,fn,asset)
    local wrap=box(p,x,y,w,h,ink)
    wrap.BackgroundTransparency=1
    local key=asset or (color==card and "Secondary" or color==gold and "Upgrade" or color==red and "Premium" or "Primary")
    local o=image(wrap,key,.5,.5,1,1)
    o.AnchorPoint=Vector2.new(.5,.5)
    o.AutoButtonColor=false
    local shine
    if not asset then
        local function fit()
            o.SliceScale=math.clamp(wrap.AbsoluteSize.Y/166,.04,1)
        end
        fit()
        wrap:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
        local mask=box(o,.027,.105,.946,.69,white)
        mask.BackgroundTransparency=1
        shine=gloss(mask)
    end
    local l=label(o,text,.054,.065,.892,.755,white,24,nil,heavy)
    l.UIStroke.Thickness=2.7
    local size=make("UIScale",o,{Scale=1})
    bind(o,fn,function(hot,down)
        if hot and not down and shine then shine() end
        ease(size,down and .048 or .115,{Scale=down and .93 or hot and (w>.6 and 1.035 or 1.078) or 1})
        ease(o,.085,{Position=UDim2.new(.5,0,.5,down and 2 or hot and -1 or 0),Rotation=asset and hot and 6 or 0,ImageColor3=down and ice or white})
        ease(l,.09,{TextColor3=hot and rgb(255,249,193) or white})
    end)
    return l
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
local busy=0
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
local lastSend=-1
local function request(op,i)
    if not page or not d or time()<busy then return end
    local waitFor=math.max(0,lastSend+.405-time())
    busy=time()+2.5
    local rev,id=d.rev,serial
    local function sendNow()
        if not page or serial~=id or d.rev~=rev then
            if d.rev==rev then busy=0 end
            return
        end
        lastSend=time()
        net:FireServer(op,i or 0,rev)
    end
    if waitFor>0 then task.delay(waitFor,sendNow) else sendNow() end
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
local stage=make("CanvasGroup",shade,{Name="Window",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.5,14),BackgroundTransparency=1,GroupTransparency=1})
local panel=image(stage,"Frame",0,0,1,1)
panel.ScaleType=Enum.ScaleType.Stretch
local function resize()
    local v=shade.AbsoluteSize
    local w=math.floor(math.min(912,v.X*.965,v.Y*1.245)/4)*4
    if w>0 then stage.Size=UDim2.fromOffset(w,w*.75) end
end
shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
if panel.Image=="" then
    panel.BackgroundColor3=navy
    panel.BackgroundTransparency=0
    round(panel,22)
    outline(panel,teal,4)
    local header=box(panel,0,0,1,.213,rgb(8,146,169),19)
    box(header,0,.6,1,.4,rgb(8,146,169))
    label(header,"✦",.04,.08,.12,.84,gold,52)
end
local titleShade=label(panel,"",.197,.05,.608,.168,rgb(6,67,104),43,nil,heavy)
titleShade.UIStroke.Thickness=3.25
local title=label(panel,"",.197,.044,.608,.168,white,43,nil,heavy)
title.UIStroke.Thickness=3.2
title.UIStroke.Color=rgb(4,31,65)
gradient(title,white,rgb(173,245,255))
title:GetPropertyChangedSignal("Text"):Connect(function() titleShade.Text=title.Text end)
local subtitle=label(panel,"",.062,.257,.876,.061,ice,21)
local wallet=box(panel,.083,.259,.834,.069,ink)
wallet.BackgroundTransparency=1
local divider=box(wallet,.499,.17,.002,.66,ice)
divider.BackgroundTransparency=.52
local function balanceCell(x,icon,caption,tone)
    local cell=box(wallet,x,0,.46,1,ink)
    cell.BackgroundTransparency=1
    image(cell,icon,.02,.04,.14,.92)
    label(cell,caption,.185,.05,.41,.9,ice,20,left,heavy)
    return label(cell,"",.59,.05,.38,.9,tone,25,Enum.TextXAlignment.Right,heavy)
end
local earned=balanceCell(.013,"Shell","Earned",rgb(255,175,208))
local bonus=balanceCell(.527,"GoldenShell","Bonus",rgb(255,220,111))
wallet.Visible=false
local scroll=make("ScrollingFrame",panel,{Name="Entries",BackgroundTransparency=1,Size=UDim2.fromScale(.884,.464),Position=UDim2.fromScale(.058,.338),BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,ScrollBarImageColor3=teal,ScrollingDirection=Enum.ScrollingDirection.Y})
local bar=box(panel,.063,.821,.874,.083,navy)
bar.BackgroundTransparency=1
local face
local blur=make("BlurEffect",game:GetService("Lighting"),{Name="HarborFocus",Size=0,Enabled=false})
local transition=0
local function modal(show)
    transition=transition+1
    local token=transition
    local function move(o,props)
        Tween:Create(o,TweenInfo.new(show and .29 or .21,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),props):Play()
    end
    if show then
        backdrop.Enabled=true
        blur.Enabled=true
        shade.Visible=true
    end
    shade.Active=show
    stage.Interactable=show
    move(stage,{GroupTransparency=show and 0 or 1,Position=UDim2.new(.5,0,.5,show and 0 or 14)})
    move(dim,{BackgroundTransparency=show and .54 or 1})
    move(blur,{Size=show and 14 or 0})
    if not show then
        task.delay(.22,function()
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
local function close()
    silence()
    page,station,focus=nil,nil,nil
    updateTotal()
    if shade.Active then modal(false) end
end
script.Destroying:Connect(function()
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
        local h=math.min(#answers>3 and 202 or 165,v.Y*.55)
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
            task.wait(math.clamp(#str*.027,.46,1.2))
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
local closeText=button(panel,"×",.838,.054,.108,.144,red,close,"Close")
closeText.UITextSizeConstraint.MaxTextSize=42
closeText.TextColor3=white
if art.Close.Image~="" then closeText.Visible=false end
UIS.InputBegan:Connect(function(input,handled)
    if page and (input.KeyCode==Enum.KeyCode.ButtonB or input.KeyCode==Enum.KeyCode.Backspace and not handled) then close() end
end)
local function progress()
    if not d.trip then return "Talk to the captain to sail" end
    if d.trip.finish<=clock() then return "Your crew is back!" end
    return C.routes[d.trip.destination][1].."   "..duration(d.trip.finish-clock())
end
local shopLabels={}
local function row(icon,headline,detail,cta,fn,color)
    local grouped=page=="Treasury" or page=="Shop"
    local cards=page=="Shop" and 4 or 3
    local line=make("Frame",scroll,{Size=UDim2.new(1,-10,0,86),BackgroundColor3=white,BorderSizePixel=0,LayoutOrder=#scroll:GetChildren()})
    local function fit()
        local height=scroll.AbsoluteSize.Y
        local h=math.floor((height-8*(cards-1)-4)/cards)
        if grouped then h=math.max(62,h) else h=math.clamp(h,78,102) end
        line.Size=UDim2.new(1,-10,0,h)
    end
    fit()
    local hook=scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    line.Destroying:Connect(function() hook:Disconnect() end)
    line.BackgroundTransparency=1
    local plate=image(line,"Card",0,0,1,1)
    plate.SliceScale=.48
    plate.ImageColor3=rgb(222,236,255)
    local dock=box(line,.019,.105,.12,.79,ink)
    dock.BackgroundTransparency=1
    local badge=image(dock,icon,.5,.5,.93,.92)
    badge.AnchorPoint=Vector2.new(.5,.5)
    local x=.152
    local stop=cta and .682 or .97
    label(line,headline,x,.065,stop-x,.425,white,25,left,heavy)
    label(line,detail,x,.49,stop-x,.405,rgb(205,230,254),18,left)
    if cta then
        local caption=button(line,cta,.70,.205,.272,.59,color or teal,fn)
        if page=="Shop" then shopLabels[icon]=caption end
    end
    local z=make("UIScale",badge,{Scale=1})
    local function highlight(active)
        ease(plate,.12,{ImageColor3=active and white or rgb(222,236,255)})
        ease(z,.16,{Scale=active and 1.06 or 1})
    end
    line.MouseEnter:Connect(function() highlight(true) end)
    line.MouseLeave:Connect(function() highlight(false) end)
    return line
end
local render
local function tab(i,n,str,action)
    local w=1/n
    button(bar,str,(i-1)*w+.01,0,w-.02,1,card,action)
end
local function blessing()
    local colors={rgb(116,255,167),rgb(114,200,255),rgb(255,127,123),rgb(255,216,86),rgb(255,134,220)}
    local tray=box(panel,.067,.35,.866,.449,rgb(13,49,96),12)
    tray.Name="Bonuses"
    local timers={}
    for i,lane in ipairs(C.lanes) do
        local r=box(tray,0,(i-1)*.2,1,.2,card)
        r.BackgroundTransparency=1
        if i>1 then box(r,.035,0,.93,.018,rgb(40,85,139)) end
        image(r,"Upgrade"..(i+4),.015,.055,.107,.89)
        label(r,lane,.136,.12,.406,.76,white,23,left,heavy)
        timers[i]=label(r,"",.546,.12,.24,.76,ice,17)
        label(r,"×"..C.blessing[i],.79,.08,.165,.84,colors[i],26,Enum.TextXAlignment.Right,heavy)
        r.MouseEnter:Connect(function() ease(r,.11,{BackgroundTransparency=.46}) end)
        r.MouseLeave:Connect(function() ease(r,.11,{BackgroundTransparency=1}) end)
    end
    local track=box(panel,.084,.324,.832,.011,ink,6)
    track.Name="Meter"
    local fill=box(track,0,0,0,1,teal,6)
    box(track,.498,-.4,.004,1.8,gold)
    ease(fill,.28,{Size=UDim2.fromScale(math.min(1,d.charge/200),1)})
    tab(1,2,"Close",close)
    local function active() return d.bless>clock() or d.charge<100 end
    local action=button(bar,"",.51,0,.48,1,active() and card or teal,function()
        if d.bless>clock() then notify("Ocean Blessing is already active.")
        elseif d.charge<100 then notify("Collect voyage rewards to earn charge.")
        else request("Bless") end
    end)
    local running=d.bless>clock()
    return function()
        local now=clock()
        if running and d.bless<=now then render("Bless",true) return end
        subtitle.Text=d.charge.."/200 charge     "..(running and duration(d.bless-now).." left" or "Spend 100 for 30 minutes")
        action.Text=running and "Active" or d.charge<100 and "Need "..(100-d.charge).." more" or "Activate"
        for i,t in ipairs(timers) do
            t.Text=d.boosts[i]>now and "×"..C.routes[i][8].."  "..duration(d.boosts[i]-now) or ""
        end
    end
end
local priceCache,pending={},{}
local function openShop()
    render("Shop")
    for i,pack in ipairs(C.shop) do
        local id=pack[1]
        if id>0 and not temporary and not priceCache[id] and not pending[id] then
            pending[id]=true
            task.spawn(function()
                local ok,info=pcall(function() return Market:GetProductInfoAsync(id,Enum.InfoType.Product) end)
                pending[id]=nil
                if ok and info and info.PriceInRobux then
                    priceCache[id]=info.PriceInRobux
                    local l=shopLabels["Pack"..i]
                    if page=="Shop" and not temporary and l and l.Parent then
                        l.Text="R$ "..priceCache[id]
                    end
                end
            end)
        end
    end
end
local live
local guides={
    Help={"How do voyages work?",{"Pick a route, then press Send boat.","Your first trip takes one minute.","The crew keeps sailing offline.","Collect here or at the chest."}},
    Ships={"How do I get a better boat?",{"Open the chest and choose Shipyard.","Use earned shells to buy a boat.","Each boat unlocks one new route.","Upgrade speed to shorten trips."}},
    Odds={"Why did my route change?",{"Check the chance before you sail.","A miss takes you one stop back.","You'll still get at least 65% of the target minimum.","Miss twice on that route and the next try is guaranteed."}},
    Boost={"How do boosts work?",{"Each trip boosts one currency for 10 minutes.","Collect rewards to charge the board.","Spend 100 charge for a 30-minute boost.","It stacks with your voyage bonus."}},
    Wallet={"What are bonus shells?",{"Earn pink shells on voyages.","Spend them on boats or permanent boosts.","Gold shells only buy permanent boosts.","Only voyage shells count for the leaderboard."}}
}
local farewells={"Goodbye","Never mind","See you later","Maybe next time"}
local exitChoice=0
local function chat(which,trip,ready)
    exitChoice=exitChoice%#farewells+1
    local bye={farewells[exitChoice],close}
    local function option(text,nextPage)
        return {text,function() render(nextPage) end}
    end
    local routes=option("Show me the routes","Routes")
    if which=="Talk" then
        local greeting=ready and "Welcome back! Your cargo is ready." or trip and "Your crew is at sea. "..duration(trip.finish-clock()).." left." or d.completed==0 and "Hi! Your first trip takes one minute." or "Hi! Ready to sail again?"
        converse({greeting},{
            ready and {"Collect my shells",function() request("Claim") if busy<=time() then close() end end} or routes,
            option("How do I play?","Guide"),bye
        })
    elseif which=="Guide" then
        converse({"What would you like to know?"},{
            option("My first trip","Help"),option("Boats and routes","More"),
            option("Shells and boosts","Benefits"),option("Back","Talk")
        })
    elseif which=="More" or which=="Benefits" then
        local a,b="Ships","Odds"
        if which=="Benefits" then a,b="Wallet","Boost" end
        converse({}, {option(guides[a][1],a),option(guides[b][1],b),option("Back","Guide"),bye})
    else
        converse(guides[which][2],{routes,option("Ask another question","Guide"),option("Back to captain","Talk"),bye})
    end
end
render=function(which,keep)
    if not d then notify("Loading expeditions…") net:FireServer("Sync") return end
    page=which
    mult.Visible=false
    local trip=d.trip
    local ready=trip and clock()>=trip.finish
    live=nil
    if which=="Talk" or which=="Guide" or which=="More" or which=="Benefits" or guides[which] then
        if keep and speechGui.Enabled then return end
        chat(which,trip,ready)
        return
    end
    local opening=not shade.Visible or not shade.Active
    silence()
    resize()
    if opening then modal(true) end
    for _,name in ipairs({"Bonuses","Meter"}) do
        local old=panel:FindFirstChild(name)
        if old then old:Destroy() end
    end
    scroll.Visible=which~="Bless"
    wallet.Visible=which=="Treasury" or which=="Income" or which=="Ship"
    subtitle.Visible=not wallet.Visible
    earned.Text=tostring(d.shells)
    bonus.Text=tostring(d.paid)
    shopLabels={}
    local old=scroll.CanvasPosition
    scroll:ClearAllChildren()
    bar:ClearAllChildren()
    make("UIPadding",scroll,{PaddingTop=UDim.new(0,2),PaddingLeft=UDim.new(0,3),PaddingBottom=UDim.new(0,2)})
    make("UIListLayout",scroll,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
    subtitle.Text=d.shells.." earned shells     "..d.paid.." bonus shells"
    live=nil
    if which=="Routes" then
        title.Text=ready and "Crew returned" or trip and "Voyage in progress" or "Choose a route"
        live=function() subtitle.Text=progress().."    "..C.boats[d.boat].."    "..(5+4*d.levels[4]).."% double catch" end
        for i,route in ipairs(C.routes) do
            local lo,hi=C.range(d,i)
            local available=i<=d.boat
            local t=duration(C.duration(d,i))
            local desc=t.."    "..C.chance(d,i).."% chance    "..lo.."–"..hi.." shells"
            row("Route"..i,route[1],desc,not available and "Need "..C.boats[i] or trip and (ready and "Returned" or "At sea") or "View trip",function()
                if not available then notify("Open the chest and buy "..C.boats[i].." in Shipyard.")
                elseif trip then notify(progress())
                else render("Route"..i) end
            end,available and not trip and teal or card)
        end
        if ready then button(bar,"Collect",.01,0,.48,1,teal,function() request("Claim") end)
        else tab(1,2,"Captain",function() render("Talk") end) end
        tab(2,2,"Close",close)
    elseif which:match("^Route%d$") then
        local i=tonumber(which:sub(-1))
        local route=C.routes[i]
        title.Text=route[1]
        local lo,hi=C.range(d,i)
        local chance=C.chance(d,i)
        subtitle.Text=C.boats[d.boat].."    "..duration(C.duration(d,i)).."    Free voyage"
        row("Route"..i,chance.."%    "..route[1],lo.."–"..hi.." shells    +"..route[6].."% charge    "..C.lanes[i].." ×"..route[8].." for 10 min")
        if chance<100 then
            local prev=C.routes[i-1]
            row("Route"..(i-1),(100-chance).."%    "..prev[1],"At least "..math.ceil(lo*.65).." shells and the previous route's boost. Two misses guarantee the next attempt here.")
        end
        row("Shell","Golden catch    "..(5+d.levels[4]*4).."%","Doubles the shell reward. Only one boat can sail at a time.")
        tab(1,2,"Back",function() render("Routes") end)
        button(bar,"Send boat",.51,0,.48,1,teal,function() request("Send",i) end)
    elseif which=="Treasury" then
        title.Text="Shell Chest"
        row("Boat"..d.boat,C.boats[d.boat],"Level "..d.boat.."    Upgrade your boat here","Shipyard",function() render("Ship") end)
        row("Shell","Income boosts","Spend shells to earn more in all worlds.","Upgrade",function() render("Income") end,gold)
        row("Shop","Shell shop","Buy bonus shells with Robux.","Shop",openShop,red)
        local status=label(bar,"",.014,.02,.62,.91,ice,20,left,heavy)
        live=function() status.Text=progress() end
        if ready then button(bar,"Collect",.68,.02,.309,.94,gold,function() request("Claim") end)
        else button(bar,"Close",.68,.02,.309,.94,card,close) end
    elseif which=="Ship" or which=="Income" then
        local ship=which=="Ship"
        title.Text=ship and "Shipyard" or "Permanent boosts"
        if ship and d.boat<5 then
            local level=d.boat
            row("Boat"..(level+1),C.boats[level+1].."    ×"..C.yields[level+1],"Unlock "..C.routes[level+1][1].." with earned shells",C.boatCosts[level].." shells",function() request("Boat",level) end,gold)
        end
        for i=ship and 1 or 5,ship and 4 or 10 do
            local u,n=C.upgrades[i],d.levels[i]
            local desc=({"Destination chance","Travel time","Shell reward","Double catch chance"})[i] or (i==10 and "Cash & Prestige tick rate" or "All worlds")
            local value=(i==2 and "−" or "+")..n*u[4].."%"
            local cap=n>=u[3]
            row("Upgrade"..i,u[1].."  "..n.."/"..u[3],desc.."  "..value..(cap and "" or "  →  "..(i==2 and "−" or "+")..(n+1)*u[4].."%"),cap and "MAX" or C.price(i,n).." shells",function()
                if not cap then request("Upgrade",i) end
            end,cap and card or teal)
        end
        tab(1,2,"Chest",function() render("Treasury") end)
        tab(2,2,"Close",close)
    elseif which=="Shop" then
        title.Text="Shell shop"
        subtitle.Text="Bonus shells buy income boosts only"
        for i,pack in ipairs(C.shop) do
            local id=pack[1]
            local active=id>0 and not temporary
            row("Pack"..i,pack[2].." bonus shells",({"Pocketful","Shell pouch","Treasure chest","Royal chest"})[i],active and (priceCache[id] and "R$ "..priceCache[id] or "Buy") or "Unavailable",function()
                if active then Market:PromptProductPurchase(Player,id) end
            end,active and gold or card)
        end
        tab(1,1,"Back to chest",function() render("Treasury") end)
    elseif which=="Bless" then
        title.Text="Ocean Blessing"
        live=blessing()
    end
    if live then live() end
    local revision=serial
    task.defer(function() if serial==revision then scroll.CanvasPosition=keep and old or Vector2.zero end end)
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
    station=kind
    focus=stationParts[kind]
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
    label(panel1,"OCEAN BLESSING",.06,.06,.88,.15,gold,46,nil,heavy)
    local fleetIcon=image(panel1,"Boat1",.077,.19,.105,.175)
    local level=label(panel1,"",.2,.22,.452,.124,white,34,left,heavy)
    local charge=label(panel1,"",.66,.22,.26,.124,gold,34,Enum.TextXAlignment.Right,heavy)
    local rail=box(panel1,.08,.397,.84,.086,card,12)
    local fill=box(rail,0,0,0,1,white,12)
    gradient(fill,rgb(16,196,254),rgb(106,255,201),0)
    box(rail,.498,0,.004,1,white)
    local status=label(panel1,"",.06,.53,.88,.17,white,44,nil,heavy)
    local timer=label(panel1,"",.06,.734,.88,.16,ice,31)
    local panel2=screen(rank,800)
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
    local function draw()
        if not d then return end
        balance(d.shells+d.paid)
        level.Text=C.boats[d.boat].."   Lv. "..d.boat
        fleetIcon.Image=art:FindFirstChild("Boat"..d.boat).Image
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
        local want=station=="Treasury"
        if want~=opened then
            opened=want
            if tween then tween:Cancel() end
            tween=Tween:Create(anim,TweenInfo.new(.4,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Value=want and 1 or 0})
            tween:Play()
        end
    end
    local function clear()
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
net.OnClientEvent:Connect(function(kind,value,msg,temp)
    if kind=="Top" then top=value if scope then scope.draw() end return end
    if kind=="Error" then busy=0 notify(value) return end
    if kind~="State" then return end
    busy=0
    local previous=d
    d=value
    temporary=temp
    local claimed=previous and previous.trip and not d.trip and d.completed>previous.completed
    if claimed and reward(previous,d,msg or "") then
        if page then close() end
    elseif msg then notify(msg) end
    if scope then scope.draw() end
    if page and previous and previous.rev==d.rev then
        if page=="Talk" and not speechGui.Enabled then render("Talk") end
        return
    end
    if page then
        if not previous or previous.trip==nil and d.trip then close()
        elseif previous.trip and not d.trip then render(station)
        else render(page,true) end
    end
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
        if page=="Talk" or page=="Treasury" or page=="Routes" then render(page) end
    end
    if page=="Talk" and not speechGui.Enabled and time()>=busy then close() end
    if page and shade.Active and live then live() end
end
while task.wait(.16) do
    local ok,err=pcall(tick)
    if not ok then warn("Harbor client",err) task.wait(2) end
end
