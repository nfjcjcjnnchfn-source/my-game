local tween = game:GetService("TweenService")
local input = game:GetService("UserInputService")
local measure = game:GetService("TextService")
local view = {}
local plum = Color3.fromRGB(51,27,41)
local coin = "rbxassetid://84195024018096"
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
    local reserve=create("Frame",skin,{Name="Token",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Visible=false,ZIndex=caption.ZIndex})
    for i=1,2 do
        local scale=i==1 and .98 or .76
        for j=0,2 do
            create("Frame",reserve,{BorderSizePixel=0,BackgroundColor3=i==1 and plum or Color3.new(1,1,1),AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(scale*.5,scale*.866),Rotation=j*60,ZIndex=caption.ZIndex+i})
        end
    end
    create("Frame",reserve,{BorderSizePixel=0,BackgroundColor3=plum,Size=UDim2.fromScale(.29,.29),Position=UDim2.fromScale(.355,.355),ZIndex=caption.ZIndex+3})
	local function layout()
		if number.Text=="" then return end
		local w,h=skin.AbsoluteSize.X,skin.AbsoluteSize.Y
		if w<1 or h<1 then return end
		local ratio=measure:GetTextSize(number.Text,100,number.Font,Vector2.new(4096,256)).X/100
		local font=math.max(1,math.floor(math.min(34,h*.61,w*.83/(ratio+1.25))))
		local side,gap,width=font*1.06,font*.13,math.ceil(ratio*font)
		local x=(w-width-side-gap)/2
		local loaded=badge.IsLoaded
		badge.Size=UDim2.fromScale(side/w,side/h)
		badge.Position=UDim2.fromScale((x+side*.5)/w,.46)
		badge.Visible=true
        reserve.Size=badge.Size
        reserve.Position=badge.Position
        reserve.Visible=not loaded
		number.TextSize=font
		stroke.Thickness=math.clamp(font*.106+.65,1.25,4.5)
		number.Position=UDim2.fromScale((x+side+gap)/w,.46)
		number.Size=UDim2.fromScale((width+3)/w,.9)
		number.Visible=true
		caption.Visible=false
	end
	skin:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	badge:GetPropertyChangedSignal("IsLoaded"):Connect(layout)
	return function(price)
		if not price or number.Text==tostring(price) then return end
		number.Text=tostring(price)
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
