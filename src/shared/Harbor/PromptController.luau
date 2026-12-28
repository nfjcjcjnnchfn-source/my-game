local service=game:GetService("ProximityPromptService")
local input=game:GetService("UserInputService")
local tween=game:GetService("TweenService")
local asset="rbxassetid://121225696818751"
local cream=Color3.fromRGB(255,248,228)
local ink=Color3.fromRGB(49,24,44)
local function move(o,t,props)
    local track=tween:Create(o,TweenInfo.new(t,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),props)
    track:Play()
    return track
end

return function(owner,gui,make)
    local managed=setmetatable({},{__mode="k"})
    local shown={}
    local function adopt(o)
        if not o:IsA("ProximityPrompt") or o:GetAttribute("UseNativePrompt") then return end
        if o.Style==Enum.ProximityPromptStyle.Default then
            managed[o]=true
            o.Style=Enum.ProximityPromptStyle.Custom
        end
    end
    local function hide(p)
        local release=shown[p]
        if release then shown[p]=nil release() end
    end
    local function show(p,kind)
        if not managed[p] then return end
        hide(p)
        local target=p.Parent
        if not target then return end
        if target:IsA("Model") then target=target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart",true) end
        if not target then return end
        local panel=make("BillboardGui",gui,{Name="ActionPrompt",Adornee=target,Active=true,AlwaysOnTop=true,LightInfluence=0,Size=UDim2.fromOffset(236,106),ClipsDescendants=false})
        local body=make("Frame",panel,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromScale(1,1),Position=UDim2.fromScale(.5,.57)})
        local scale=make("UIScale",body,{Scale=.8})
        local key=make("TextButton",body,{Name="Input",Text="",BackgroundTransparency=1,AutoButtonColor=false,Selectable=false,Size=UDim2.fromScale(1,1)})
        local cap=make("ImageLabel",key,{Name="Key",BackgroundTransparency=1,Size=UDim2.fromOffset(56,56),AnchorPoint=Vector2.new(.5,0),Position=UDim2.fromScale(.5,0)})
        local fallback=make("TextLabel",cap,{BackgroundColor3=cream,TextColor3=ink,Size=UDim2.fromScale(.89,.89),Position=UDim2.fromScale(.055,.055),Font=Enum.Font.BuilderSansExtraBold,TextScaled=true,BorderSizePixel=0})
        make("UICorner",fallback,{CornerRadius=UDim.new(.17,0)})
        make("UIStroke",fallback,{Thickness=3,Color=ink,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
        make("UITextSizeConstraint",fallback,{MaxTextSize=33})
        local action=make("TextLabel",key,{BackgroundTransparency=1,Size=UDim2.new(1,0,0,33),Position=UDim2.fromOffset(0,58),TextScaled=true,Font=Enum.Font.FredokaOne,TextColor3=cream})
        make("UITextSizeConstraint",action,{MaxTextSize=26})
        make("UIStroke",action,{Color=ink,Thickness=2.6})
        local track=make("Frame",body,{Size=UDim2.fromOffset(78,5),Position=UDim2.new(.5,-39,0,96),BorderSizePixel=0,BackgroundColor3=ink,Visible=false})
        local fill=make("Frame",track,{BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(255,194,59),Size=UDim2.fromScale(0,1)})
        local links={}
        local function watch(signal,fn) table.insert(links,signal:Connect(fn)) end
        local function loaded() fallback.Visible=cap.Image=="" or not cap.IsLoaded end
        local function display()
            action.Text=p.ActionText~="" and p.ActionText or p.ObjectText
            local pad=kind==Enum.ProximityPromptInputType.Gamepad
            local touch=kind==Enum.ProximityPromptInputType.Touch
            local code=pad and p.GamepadKeyCode or p.KeyboardKeyCode
            local path=""
            if pad then
                local ok,v=pcall(input.GetImageForKeyCode,input,code)
                if ok then path=v end
            elseif not touch and code==Enum.KeyCode.E then path=asset end
            fallback.Text=touch and "Tap" or code.Name:gsub("^Button","")
            cap.Image=path
            loaded()
        end
        watch(cap:GetPropertyChangedSignal("IsLoaded"),loaded)
        for _,prop in ipairs({"ActionText","ObjectText","KeyboardKeyCode","GamepadKeyCode"}) do watch(p:GetPropertyChangedSignal(prop),display) end
        display()
        local holding,motion
        local function press(down)
            move(cap,.085,{Position=UDim2.new(.5,0,0,down and 4 or 0),ImageColor3=down and Color3.fromRGB(255,205,115) or Color3.new(1,1,1)})
            move(action,.1,{TextColor3=down and Color3.fromRGB(255,202,78) or cream})
        end
        local function release()
            if not holding then return end
            holding=nil
            if p.Parent then p:InputHoldEnd() end
        end
        watch(key.InputBegan,function(event)
            if holding or not p.Enabled then return end
            local t=event.UserInputType
            if t==Enum.UserInputType.Touch or (p.ClickablePrompt and t==Enum.UserInputType.MouseButton1) then
                holding=event
                press(true)
                p:InputHoldBegin()
            end
        end)
        watch(input.InputEnded,function(event)
            if holding and (holding==event or event.UserInputType==Enum.UserInputType.MouseButton1 and holding.UserInputType==event.UserInputType) then
                release()
                press(false)
            end
        end)
        watch(input.WindowFocusReleased,release)
        watch(p.PromptButtonHoldBegan,function()
            press(true)
            if p.HoldDuration<=0 then return end
            track.Visible=true
            fill.Size=UDim2.fromScale(0,1)
            motion=tween:Create(fill,TweenInfo.new(p.HoldDuration,Enum.EasingStyle.Linear),{Size=UDim2.fromScale(1,1)})
            motion:Play()
        end)
        watch(p.PromptButtonHoldEnded,function()
            if motion then motion:Cancel() end
            track.Visible=false
            press(false)
        end)
        watch(p.Triggered,function()
            press(true)
            task.delay(.1,function() if panel.Parent then press(false) end end)
        end)
        watch(p.Destroying,function() hide(p) end)
        move(scale,.18,{Scale=1})
        move(body,.18,{Position=UDim2.fromScale(.5,.5)})
        shown[p]=function()
            for _,link in ipairs(links) do link:Disconnect() end
            release()
            key.Active=false
            move(scale,.11,{Scale=.01})
            task.delay(.12,function() panel:Destroy() end)
        end
    end
    local added=workspace.DescendantAdded:Connect(adopt)
    local opened=service.PromptShown:Connect(show)
    local closed=service.PromptHidden:Connect(hide)
    for _,item in ipairs(workspace:GetDescendants()) do adopt(item) end
    owner.Destroying:Connect(function()
        added:Disconnect()
        opened:Disconnect()
        closed:Disconnect()
        for p in pairs(shown) do hide(p) end
        for p in pairs(managed) do if p.Parent then p.Style=Enum.ProximityPromptStyle.Default end end
    end)
    return adopt
end
