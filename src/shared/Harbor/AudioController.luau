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
