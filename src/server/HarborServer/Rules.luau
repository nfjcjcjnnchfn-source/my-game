local C=require(game:GetService("ReplicatedStorage"):WaitForChild("Harbor"):WaitForChild("Config"))
local R={}
function R.new()
    return {version=1,rev=0,earned=0,shells=0,paid=0,boat=1,completed=0,charge=0,bless=0,
        boosts={0,0,0,0,0},levels={0,0,0,0,0,0,0,0,0,0},misses={0,0,0,0,0},receipts={}}
end
function R.view(d)
    local v=table.clone(d)
    v.receipts=nil
    if d.trip then
        v.trip={destination=d.trip.destination,start=d.trip.start,finish=d.trip.finish}
    end
    return v
end
local function buy(d,cost,regular)
    if d.shells+(regular and d.paid or 0)<cost then return false end
    local spent=regular and math.min(d.paid,cost) or 0
    d.paid=d.paid-spent
    d.shells=d.shells-(cost-spent)
    return true
end
function R.apply(d,action,i,t,roll)
    local trip=d.trip
    if action=="Send" then
        if trip then return false,"Collect the current voyage first." end
        if not C.routes[i] or i>d.boat then return false,"Upgrade your boat first." end
        local hit=roll[1]<=C.chance(d,i)
        local actual=hit and i or math.max(1,i-1)
        local lo,hi=C.range(d,actual)
        local reward=lo+math.floor(roll[2]*(hi-lo+1))
        if not hit then reward=math.max(reward,math.ceil(C.range(d,i)*.65)) end
        local rare=roll[3]<=5+d.levels[4]*4
        if rare then reward=reward*2 end
        d.trip={destination=i,actual=actual,start=t,finish=t+C.duration(d,i),amount=reward,rare=rare}
        return true,"Expedition sent to "..C.routes[i][1].."."
    elseif action=="Claim" then
        if not trip or t<trip.finish then return false,"No rewards ready." end
        local n=trip.actual
        local k=trip.destination
        d.misses[k]=n==k and 0 or math.min(2,d.misses[k]+1)
        d.completed=d.completed+1
        d.shells=d.shells+trip.amount
        d.earned=d.earned+trip.amount
        d.charge=math.min(200,d.charge+C.routes[n][6])
        d.boosts[n]=math.max(d.boosts[n],t)+600
        d.trip=nil
        return true,(trip.rare and "Golden catch!  " or "")..C.routes[n][1].."   +"..trip.amount.." shells   •   "..C.lanes[n].." ×"..C.routes[n][8].." for 10 min"
    elseif action=="Bless" then
        if d.charge<100 or d.bless>t then return false,"Blessing unavailable." end
        d.charge=d.charge-100
        d.bless=t+1800
        return true,"Ocean Blessing active for 30 minutes!"
    elseif action=="Boat" then
        if trip then return false,"Collect your voyage before changing boats." end
        local cost=C.boatCosts[d.boat]
        if not cost or i~=d.boat then return false,"Check your boat level." end
        if not buy(d,cost,false) then return false,"Earn more shells from voyages." end
        d.boat=d.boat+1
        return true,C.boats[d.boat].." unlocked!"
    elseif action=="Upgrade" then
        local u=C.upgrades[i]
        if not u or d.levels[i]>=u[3] then return false,"Upgrade unavailable." end
        if not buy(d,C.price(i,d.levels[i]),i>=5) then return false,i>=5 and "Not enough shells." or "Use earned shells for ship upgrades." end
        d.levels[i]=d.levels[i]+1
        return true,u[1].." upgraded to level "..d.levels[i].."."
    end
    return false,"Invalid action."
end
return R
