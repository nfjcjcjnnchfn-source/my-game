local players=game:GetService("Players")
local bus=game:GetService("MessagingService")
local studio=game:GetService("RunService"):IsStudio()

return function(store,topic,update)
    local top,queue,outbox,lookup={},{},{},{}
    local closing,writing,subscription=false,false,nil
    local function merge(id,value,name)
        if type(id)~="number" or id<=0 or id%1~=0 or type(value)~="number" or value<=0 or value%1~=0 then return end
        local row
        for _,item in ipairs(top) do
            if item.id==id then row=item break end
        end
        if not row then
            row={id=id,score=0,name=tostring(id)}
            table.insert(top,row)
        end
        local before=row.score
        local oldName=row.name
        row.score=math.max(value,before)
        if type(name)=="string" and #name<=32 then row.name=name end
        if before==row.score and oldName==row.name then return end
        table.sort(top,function(a,b)
            if a.score==b.score then return a.id<b.id end
            return a.score>b.score
        end)
        if #top>8 and table.remove(top)==row then return end
        return true
    end
    local function draw()
        update(top)
        for _,row in ipairs(top) do
            local id=row.id
            if row.name==tostring(id) and not lookup[id] then
                lookup[id]=true
                task.defer(function()
                    local ok,result=pcall(players.GetNameFromUserIdAsync,players,id)
                    lookup[id]=nil
                    if ok and row.name==tostring(id) and table.find(top,row) then
                        row.name=result
                        update(top)
                    end
                end)
            end
        end
    end
    local ds=game:GetService("DataStoreService")
    local function refresh()
        local budgetOK,left=pcall(function()
            return ds:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.GetSortedAsync)
        end)
        if budgetOK and left<1 then return end
        local ok,page=pcall(function() return store():GetSortedAsync(false,8):GetCurrentPage() end)
        if not ok then warn("Harbor rank read",page) return end
        local changed=false
        for _,row in ipairs(page) do
            if merge(tonumber(row.key),row.value) then changed=true end
        end
        if changed then draw() end
    end
    local function subscribe()
        if studio or (subscription and subscription.Connected) then return end
        local ok,link=pcall(function()
            return bus:SubscribeAsync(topic,function(message)
                local batch=message.Data
                if type(batch)~="table" then return end
                local changed=false
                for _,item in ipairs(batch) do
                    if type(item)=="table" and merge(item[1],item[2],item[3]) then changed=true end
                end
                if changed then draw() end
            end)
        end)
        if ok then subscription=link else warn("Harbor rank subscribe",link) end
    end
    local function flush(limit)
        if writing then return end
        writing=true
        local ids={}
        for id in pairs(queue) do table.insert(ids,id) end
        table.sort(ids,function(a,b) return queue[a].order<queue[b].order end)
        for i=1,math.min(#ids,limit) do
            local id=ids[i]
            local item=queue[id]
            local ok,result=pcall(function()
                return store():UpdateAsync(tostring(id),function(old)
                    return math.max(old or 0,item.value)
                end)
            end)
            if ok then
                if queue[id]==item then queue[id]=nil end
                if merge(id,result,item.name) then draw() end
            else
                item.order=os.clock()
                warn("Harbor rank write",result)
            end
        end
        writing=false
    end
    task.spawn(function()
        while not closing do
            task.spawn(subscribe)
            refresh()
            task.wait(12+math.random()*3)
        end
    end)
    task.spawn(function()
        while not closing do
            task.wait(1)
            if not closing then flush(4) end
        end
    end)
    if not studio then
        task.spawn(function()
            while not closing do
                task.wait(1)
                local batch={}
                for _,row in ipairs(top) do
                    if outbox[row.id] then table.insert(batch,{row.id,row.score,row.name}) end
                end
                outbox={}
                if #batch>0 then
                    local ok,err=pcall(function() bus:PublishAsync(topic,batch) end)
                    if not ok then
                        for _,item in ipairs(batch) do outbox[item[1]]=true end
                        warn("Harbor rank publish",err)
                        task.wait(4)
                    end
                end
            end
        end)
    end
    game:BindToClose(function()
        closing=true
        if subscription then subscription:Disconnect() end
        local deadline=os.clock()+23
        while next(queue) and os.clock()<deadline do
            if not writing then flush(8) end
            if next(queue) then task.wait(.5) end
        end
    end)
    return function(player,value)
        local id=player.UserId
        if id<=0 or value<=0 then return end
        local last=queue[id]
        if not last or last.value<value then
            queue[id]={value=value,name=player.Name,order=last and last.order or os.clock()}
        end
        if merge(id,value,player.Name) then
            outbox[id]=true
            draw()
        end
    end
end
