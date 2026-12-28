local C={}
C.routes={
    {"Coral Reef",300,100,10,15,5,1,1.65},
    {"Tropical Island",900,90,35,55,12,2,1.6},
    {"Lost Island",1800,80,90,130,22,3,2.15},
    {"Deep Ocean",3600,70,220,320,40,4,1.6},
    {"Forgotten Temple",10800,60,800,1200,100,5,1.35}
}
C.lanes={"Cash","Prestige","Mega Prestige","Super Prestige","Ultra Prestige"}
C.boats={"Basic Boat","Sailboat","Fishing Boat","Explorer Ship","Royal Ship"}
C.boatCosts={55,275,1100,3750}
C.yields={1,1.15,1.35,1.6,2}
C.blessing={2.15,1.85,1.6,1.45,1.25}
C.shop={{3751487116,100},{3751487381,300},{3751487686,800},{3751488043,2000}}
C.upgrades={
    {"Navigation",35,5,5},{"Sailing speed",45,5,6},{"Cargo capacity",55,5,10},{"Treasure luck",65,5,4},
    {"Cash",25,10,22},{"Prestige",45,10,16},{"Mega Prestige",80,10,10},
    {"Super Prestige",135,10,7.5},{"Ultra Prestige",200,10,4},{"Income speed",145,10,2.5}
}
function C.price(i,n)
    return 5*math.floor(C.upgrades[i][2]*1.58^n/5+.5)
end
function C.chance(d,i)
    if d.misses[i]>=2 then return 100 end
    return math.min(100,C.routes[i][3]+5*d.levels[1])
end
function C.duration(d,i)
    if d.completed==0 then return 60 end
    return math.floor(C.routes[i][2]*(1-.06*d.levels[2])+.5)
end
function C.range(d,i)
    local r=C.routes[i]
    local f=C.yields[d.boat]*(1+.1*d.levels[3])
    return math.floor(r[4]*f+.5),math.floor(r[5]*f+.5)
end
function C.factors(d,now)
    local f={}
    for i=1,5 do
        local n=(1+d.levels[i+4]*C.upgrades[i+4][4]/100)
        if d.boosts[i]>now then n=n*C.routes[i][8] end
        if d.bless>now then n=n*C.blessing[i] end
        f[i]=n
    end
    f[6]=1+d.levels[10]*C.upgrades[10][4]/100
    return f
end
return C
