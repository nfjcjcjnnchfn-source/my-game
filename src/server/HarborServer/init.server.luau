local Players=game:GetService("Players")
local DS=game:GetService("DataStoreService")
local Market=game:GetService("MarketplaceService")
local Studio=game:GetService("RunService"):IsStudio()
local H=game:GetService("ReplicatedStorage"):WaitForChild("Harbor")
local net=H:WaitForChild("Channel")
local C=require(H.Config)
local R=require(script.Rules)
local effects=require(H:WaitForChild("TemporaryBoosts"))
local pier=workspace.Decor.DecorW2.SunsetPier.Expeditions
local captain=pier["4rwzk"].HumanoidRootPart
local chest=pier.Treasury.Treasury
local board=pier.ExpeditionBoard.ExpeditionBoard.ExpeditionBoard_UI
local rng=Random.new()
local sessions,top={},{}
local prefix=Studio and "HarborStudio_v1" or "HarborLive_v1"
local store,rank
local function db()
    if not store then store=DS:GetDataStore(prefix) end
    return store
end
local function ranks()
    if not rank then rank=DS:GetOrderedDataStore(prefix.."_Rank") end
    return rank
end
local record=require(script:WaitForChild("LeaderboardService"))(ranks,prefix.."_Top2",function(rows)
    top=rows
    net:FireAllClients("Top",rows)
end)
local function valid(d)
    assert(type(d)=="table" and d.version==1 and type(d.rev)=="number" and #d.levels==10 and d.shells>=0 and d.paid>=0 and d.boat>=1 and d.boat<=5 and type(d.receipts)=="table","Invalid harbor data")
    return d
end
local function now() return math.floor(workspace:GetServerTimeNow()) end
local function access(p)
    return p:GetAttribute("EconomyReady")==true and p:GetAttribute("Portal_ToWorld2")==true and p:GetAttribute("ProfileMode")=="main"
end
local function near(p,obj)
    local ch=p.Character
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    return root and hum and hum.Health>0 and (root.Position-obj.Position).Magnitude<19
end
local function factors(p,s)
    local list,bonuses,deadlines=effects.resolve(p,s.data,now())
    local changed=false
    for i=1,6 do
        if not s.totals or s.totals[i]~=list[i] then
            p:SetAttribute("OceanFactor"..i,list[i])
            changed=true
        end
        if i<=5 and (not s.timed or s.timed[i]~=bonuses[i] or s.deadlines[i]~=deadlines[i]) then
            p:SetAttribute("TimedFactor"..i,bonuses[i])
            p:SetAttribute("TimedEnd"..i,deadlines[i])
            changed=true
        end
    end
    s.totals,s.timed,s.deadlines=list,bonuses,deadlines
    if changed then p:SetAttribute("OceanRevision",(p:GetAttribute("OceanRevision") or 0)+1) end
end
local function send(p,s,msg)
    if sessions[p]~=s then return end
    if s.data then
        factors(p,s)
        net:FireClient(p,"State",R.view(s.data),msg,s.memory==true,s.ack,s.applied)
    elseif msg then net:FireClient(p,"Error",msg) end
end
local function accept(p,s,d,msg)
    if sessions[p]~=s then return end
    if s.data and d.rev<s.data.rev then return end
    local before=s.data and s.data.earned or -1
    s.data=d
    local total=d.shells+d.paid
    if p:GetAttribute("PierShellTotal")~=total then p:SetAttribute("PierShellTotal",total) end
    if not s.memory and d.earned>0 and d.earned>before then
        record(p,d.earned)
    end
    send(p,s,msg)
end
local function join(p)
    if sessions[p] then return end
    local s={key="p"..p.UserId,lastRequest=-10,lastRead=-10}
    sessions[p]=s
    for _,attr in ipairs({"ProfileMode","EconomyReady","Portal_ToWorld2","BoostsOff","PotionRevision"}) do
        p:GetAttributeChangedSignal(attr):Connect(function()
            if sessions[p]==s then factors(p,s) end
        end)
    end
    task.spawn(function()
        local attempt=0
        while sessions[p]==s and not s.data do
            attempt=attempt+1
            local ok,value=pcall(function()
                local opt=Instance.new("DataStoreGetOptions")
                opt.UseCache=false
                return db():GetAsync(s.key,opt)
            end)
            if ok then
                if value==nil then value=R.new() end
                if not pcall(valid,value) then
                    warn("Harbor: invalid record",p.UserId)
                    send(p,s,"Invalid saved data. Changes are locked.")
                    return
                end
                accept(p,s,value)
                return
            end
            if Studio and attempt>=2 then
                s.memory=true
                warn("Harbor Studio: temporary session only",value)
                accept(p,s,R.new(),"Studio session. Progress here is temporary.")
                return
            end
            warn("Harbor read failed",value)
            send(p,s,"Loading voyages again…")
            task.wait(math.min(30,attempt*2))
        end
    end)
end
local function copy(d)
    local v=table.clone(d)
    for _,k in ipairs({"levels","misses","boosts","receipts"}) do v[k]=table.clone(d[k]) end
    return v
end
local function action(p,s,op,i,rev)
    if not access(p) then return send(p,s,"Unlock World 2 on the main profile first.") end
    local target=chest
    if op=="Send" then target=captain
    elseif op=="Claim" then target=near(p,captain) and captain or chest
    elseif op=="Bless" then target=board
    elseif op~="Boat" and op~="Upgrade" then return end
    if not near(p,target) then return send(p,s,"Move closer to the dock station.") end
    if s.data.rev~=rev then return send(p,s,"Progress updated. Check your selection.") end
    local d=copy(s.data)
    local factor=1
    if op=="Send" then
        factor=C.shellFactor(p)
        if not factor then return send(p,s,"Checking your passes. Please try again shortly.") end
    end
    local good,msg=R.apply(d,op,i,now(),{rng:NextInteger(1,100),rng:NextInteger(0,999999)/1000000,rng:NextInteger(1,100)},factor)
    if not good then return send(p,s,msg) end
    d.rev=rev+1
    d.token=game:GetService("HttpService"):GenerateGUID(false)
    if not s.memory then
        local saved=db():UpdateAsync(s.key,function(old)
            old=valid(old or R.new())
            if old.rev~=rev then return old end
            return d
        end)
        if saved.token~=d.token then return accept(p,s,saved,"Data refreshed. Check your progress.") end
        d=saved
    end
    s.applied=true
    accept(p,s,d,msg)
end
local function batch(p,s,items,rev)
    if not access(p) or not near(p,chest) then return send(p,s,"Stand by the chest to upgrade.") end
    if rev~=s.data.rev then return send(p,s,"Your balance changed. Check the new price.") end
    local data=copy(s.data)
    for j=1,#items do
        local i=items[j]
        if type(i)~="number" or i%1~=0 or i<1 or i>10 then return send(p,s,"Check your upgrade.") end
        local ok,msg=R.apply(data,"Upgrade",i,now())
        if not ok then return send(p,s,msg) end
    end
    data.rev=rev+1
    data.token=game:GetService("HttpService"):GenerateGUID(false)
    if not s.memory then
        local saved=db():UpdateAsync(s.key,function(old)
            old=valid(old or R.new())
            if old.rev~=rev then return old end
            return data
        end)
        if saved.token~=data.token then return accept(p,s,saved,"Your balance changed. Check your upgrades.") end
        data=saved
    end
    s.applied=true
    accept(p,s,data)
end
net.OnServerEvent:Connect(function(p,op,i,rev,id)
    local s=sessions[p]
    if not s or type(op)~="string" then return end
    local t=os.clock()
    if op=="Sync" then
        if s.busy or t-s.lastRead<1 then return end
        s.lastRead=t
        send(p,s)
        net:FireClient(p,"Top",top)
        return
    end
    if not s.data or type(rev)~="number" then return end
    if id~=nil and (type(id)~="number" or id%1~=0 or id<1) then return end
    if op=="Improve" then
        if not id or type(i)~="table" or #i<1 or #i>32 then return end
    elseif type(i)~="number" or i%1~=0 or i<0 or i>10 then return end
    -- Allow bursts while retaining a per-player sustained request budget.
    s.credit=math.min(5,(s.credit or 5)+math.max(0,t-(s.budgetTime or t))/.12)
    s.budgetTime=t
    if s.busy or s.credit<1 then
        if id and t-(s.lastRetry or -1)>.06 then
            s.lastRetry=t
            net:FireClient(p,"Retry",id)
        end
        return
    end
    s.credit=s.credit-1
    s.lastRequest=t
    s.busy=true
    s.ack=id
    s.applied=false
    local ok,err=pcall(function()
        if op=="Improve" then batch(p,s,i,rev) else action(p,s,op,i,rev) end
    end)
    if not ok then
        warn("Harbor transaction",err)
        send(p,s,"Couldn't confirm the save. Check your balance before trying again.")
    end
    s.ack=nil
    s.busy=false
end)
local products={}
for _,pack in ipairs(C.shop) do
    if pack[1]>0 then
        assert(not products[pack[1]] and pack[2]>0,"Check shell product configuration")
        products[pack[1]]=pack[2]
    end
end
if next(products) then
    Market.ProcessReceipt=function(info)
        local retry=Enum.ProductPurchaseDecision.NotProcessedYet
        local p=Players:GetPlayerByUserId(info.PlayerId)
        local s=p and sessions[p]
        local amount=products[info.ProductId]
        if not amount or not p then return retry end
        local deadline=os.clock()+15
        while p.Parent==Players and (not s or not s.data or s.busy) and os.clock()<deadline do
            task.wait(.05)
            s=sessions[p]
        end
        if not s or not s.data or s.memory or s.busy or sessions[p]~=s then return retry end
        s.busy=true
        local ok,result=pcall(function()
            local id=tostring(info.PurchaseId)
            local saved=db():UpdateAsync(s.key,function(old)
                old=valid(old or R.new())
                if old.receipts[id] then return old end
                old.paid=old.paid+amount
                old.receipts[id]=true
                old.rev=old.rev+1
                old.token=nil
                return old
            end)
            assert(saved and saved.receipts[id])
            accept(p,s,saved,"Added "..amount.." bonus shells")
        end)
        s.busy=false
        if not ok then warn("Harbor receipt",result) return retry end
        return Enum.ProductPurchaseDecision.PurchaseGranted
    end
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(p) sessions[p]=nil end)
for _,p in ipairs(Players:GetPlayers()) do join(p) end
task.spawn(function()
    while task.wait(1) do
        for p,s in pairs(sessions) do if s.data or s.timed then factors(p,s) end end
    end
end)
