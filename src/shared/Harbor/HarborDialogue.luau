local run=game:GetService("RunService")
local input=game:GetService("UserInputService")
local art="rbxassetid://136431409229764"
local cream=Color3.fromRGB(255,247,222)
local gold=Color3.fromRGB(255,205,78)
local mint=Color3.fromRGB(139,255,216)
local font=Enum.Font.BuilderSansBold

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
        local clip=make("Frame",frame,{BackgroundTransparency=1,ClipsDescendants=true,Size=UDim2.fromScale(1,1)})
        local bg=make("ImageLabel",clip,{Name="AnswerPlate",Image=art,BackgroundTransparency=1,ImageTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1,2.60),ScaleType=Enum.ScaleType.Stretch})
        local function backdrop()
            clip.BackgroundTransparency=bg.IsLoaded and 1 or math.min(1,bg.ImageTransparency+.07)
        end
        clip.BackgroundColor3=Color3.fromRGB(31,21,34)
        bg:GetPropertyChangedSignal("IsLoaded"):Connect(backdrop)
        bg:GetPropertyChangedSignal("ImageTransparency"):Connect(backdrop)
        local hit=make("TextButton",frame,{Name="Reply",Text="",Active=choice,Selectable=choice,AutoButtonColor=false,BackgroundTransparency=1,Size=UDim2.fromScale(1,1)})
        local words=make("TextLabel",hit,{Text=text,Font=font,TextScaled=true,TextWrapped=true,AutoLocalize=false,MaxVisibleGraphemes=0,TextColor3=color,BackgroundTransparency=1,Size=UDim2.fromScale(.9,.83),Position=UDim2.fromScale(.05,.085)})
        make("UITextSizeConstraint",words,{MaxTextSize=choice and 41 or 36,MinTextSize=8})
        local edge=make("UIStroke",words,{Thickness=2,Color=Color3.fromRGB(17,10,24)})
        local scale=make("UIScale",words,{Scale=1})
        local times={}
        local duration=0
        for i,j in utf8.graphemes(text) do
            table.insert(times,duration)
            local char=text:sub(i,j)
            duration=duration+(choice and .017 or .023)+(char:match("[,%.!?]") and .065 or 0)
        end
        return {frame=frame,bg=bg,hit=hit,words=words,edge=edge,scale=scale,times=times,at=0}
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
            gui.Size=UDim2.fromOffset(w,h)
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
                        if not row.started then
                            row.started=true
                            ease(row.bg,.15,{ImageTransparency=.1})
                        end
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
            ease(row.bg,.12,{ImageTransparency=1})
            ease(row.words,.12,{TextTransparency=1})
            ease(row.edge,.12,{Transparency=1})
            task.wait(.13)
            if not valid() or cycle~=generation then return false end
            row.frame:Destroy()
            return true
        end
        task.spawn(function()
            for _,line in ipairs(lines) do
                if not valid() or not say(line,cream,math.clamp(#line*.029,.55,1.95)) then return end
            end
            if not valid() then return end
            if count==0 then close() return end
            choosing=true
            align()
            if not valid() then return end
            local rows={}
            for i,answer in ipairs(answers) do
                local row=plate((i-1+.046)/count,.908/count,answer[1],cream,true)
                rows[i]=row
                bind(row.hit,function()
                    if not valid() or not choosing or not row.started then return end
                    choosing=false
                    generation=generation+1
                    local selection=generation
                    for _,other in ipairs(rows) do other.frame:Destroy() end
                    typing:Stop()
                    local head=player.Character and player.Character:FindFirstChild("Head")
                    local camera=workspace.CurrentCamera
                    if head and camera and select(2,camera:WorldToViewportPoint(head.Position)) then
                        gui.Adornee=head
                        token=selection
                        align()
                        if selection~=generation or not say(answer[1],mint,.18) then return end
                    end
                    if selection==generation then
                        stop()
                        answer[2]()
                    end
                end,function(hot,down)
                    if not valid() or not choosing then return end
                    ease(row.scale,.12,{Scale=down and .97 or hot and 1.04 or 1})
                    ease(row.words,.13,{TextColor3=(hot or down) and gold or cream})
                end)
            end
            reveal(rows,0)
        end)
    end
    return {show=show,stop=stop}
end
