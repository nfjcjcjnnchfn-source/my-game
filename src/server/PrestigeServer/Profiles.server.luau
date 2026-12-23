local players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage")
local storage = game:GetService("DataStoreService")
local http = game:GetService("HttpService")
local messaging = game:GetService("MessagingService")
local studio = game:GetService("RunService"):IsStudio()
local config = require(shared:WaitForChild("GameConfig"))
local decimal = require(shared:WaitForChild("AscensionDecimal"))
local ledger = require(script.Parent:WaitForChild("AscensionLedger"))
local event = shared:WaitForChild("ButtonEvent")
local portals = require(shared:WaitForChild("PortalConfig")).Portals
local chat = game:GetService("TextChatService")
local live,store,legacy,oldTravel
local function connectStores()
	if not live then live = storage:GetDataStore("PlayerData_V3") end
	if not store then store = live end
	if not legacy then legacy = storage:GetDataStore("PlayerData_V2") end
	if not oldTravel then oldTravel = storage:GetDataStore("PortalData_v1") end
end
local origin = http:GenerateGUID(false)
local sessions,seen = {},{}
local closing = false
local commands = {["/newplr"]="new",["/resplr"]="stats",["/backplr"]="back"}
local function validValues(values)
	if type(values) ~= "table" then return false end
	for _,name in ipairs(config.Currencies) do
		if not decimal.valid(values[name]) then return false end
	end
	return values.CashPeak == nil or decimal.valid(values.CashPeak)
end
local function validWorlds(worlds)
	if type(worlds) ~= "table" then return false end
	for id,value in pairs(worlds) do
		if type(id) ~= "string" or type(value) ~= "boolean" then return false end
	end
	return true
end
local function validate(profile)
	if type(profile) ~= "table" or profile.version ~= 3 or not validValues(profile.values) then return false end
	if profile.worlds ~= nil and not validWorlds(profile.worlds) then return false end
	local trial = profile.trial
	if trial == nil then return true end
	return type(trial) == "table" and (trial.mode == "new" or trial.mode == "stats") and validValues(trial.values) and validWorlds(trial.worlds)
end
local function migrate(old)
	assert(old == nil or type(old) == "table","Invalid legacy data")
	local values = {}
	for _,name in ipairs(config.Currencies) do
		local value = old and old[name]
		if value == nil then value = 0 end
		values[name] = assert(decimal.parse(value),"Invalid "..name)
	end
	values.CashPeak = values.Cash
	return values
end
local function normalize(raw,path)
	local changed = false
	local function check(ok,field)
		if not ok then error("[V4.5] "..path.."."..field.." invalid or missing",0) end
	end
	check(type(raw)=="table","profile")
	check(raw.version==3 or raw.version=="3","version")
	local p = table.clone(raw)
	if p.version ~= 3 then changed=true p.version=3 end
	check(p.revision==nil or (type(p.revision)=="number" and p.revision>=0 and p.revision%1==0),"revision")
	check(p.owner==nil or type(p.owner)=="string","owner")
	check((p.expires==nil and p.owner==nil) or type(p.expires)=="number","expires")
	local function section(t,prefix)
		check(type(t.values)=="table",prefix.."values")
		local v = table.clone(t.values)
		t.values = v
		local function convert(name)
			local x = v[name]
			if decimal.valid(x) then return end
			local fixed
			if type(x)=="number" then
				fixed=decimal.parse(x)
			elseif type(x)=="string" then
				local digits=x:match("^%s*(%d+)%s*$")
				if digits then fixed=digits:gsub("^0+","") if fixed=="" then fixed="0" end end
			end
			check(decimal.valid(fixed),prefix.."values."..name.." ("..typeof(x)..")")
			v[name]=fixed
			changed=true
			warn("[V4.5] Normalized",path,prefix..name)
		end
		for _,name in ipairs(config.Currencies) do convert(name) end
		if v.CashPeak~=nil then convert("CashPeak") end
		if not v.CashPeak or decimal.compare(v.CashPeak,v.Cash)<0 then
			v.CashPeak=v.Cash
			changed=true
		end
		if t.worlds~=nil then
			check(type(t.worlds)=="table",prefix.."worlds")
			for id,flag in pairs(t.worlds) do
				check(type(id)=="string" and type(flag)=="boolean",prefix.."worlds."..tostring(id))
			end
		end
	end
	section(p,"")
	if p.trial~=nil then
		check(type(p.trial)=="table","trial")
		p.trial=table.clone(p.trial)
		local t=p.trial
		check(t.mode=="new" or t.mode=="stats","trial.mode")
		check(t.off==nil or type(t.off)=="boolean","trial.off")
		section(t,"trial.")
		if t.worlds==nil and t.mode=="new" then t.worlds={} changed=true end
		check(t.worlds~=nil,"trial.worlds")
	end
	return p,changed
end
local studioSource = "LIVE"
local studioName = "PlayerData_Studio_Original_45"
local studioCopy
local function readFresh(db,key)
	local options=Instance.new("DataStoreGetOptions")
	options.UseCache=false
	return db:GetAsync(key,options)
end

local function mainOnly(raw,label)
	assert(type(raw)=="table",label.." is not a profile")
	local p=normalize({
		version=raw.version,values=raw.values,worlds=raw.worlds,lastWorld=raw.lastWorld,
	},label)
	return {version=3,revision=0,values=p.values,worlds=p.worlds,lastWorld=p.lastWorld}
end

local function original(db,key,label)
	local raw,info=readFresh(db,key)
	if raw==nil then return nil,false end
	local ok,p=pcall(mainOnly,raw,label)
	if ok then
		p.importSource=label
		p.importVersion=info and info.Version
		return p,true
	end
	warn("[V4.5] Cannot read main profile",label,p)
	local success,recovered=pcall(function()
		local pages=db:ListVersionsAsync(key,Enum.SortDirection.Descending,nil,nil,6)
		local checked=0
		for _,item in ipairs(pages:GetCurrentPage()) do
			if item.IsDeleted then break end
			if (not info or item.Version~=info.Version) and checked<5 then
				checked=checked+1
				local value=db:GetVersionAsync(key,item.Version)
				local good,candidate=pcall(mainOnly,value,label)
				if good then
					candidate.importSource=label.." (history)"
					candidate.importVersion=item.Version
					warn("[V4.5] Using older version",label,item.Version)
					return candidate
				end
			end
		end
	end)
	if not success then error("Version lookup failed for "..label..": "..tostring(recovered)) end
	return recovered,true
end

local function seedStudio(session)
	local key=session.key
	local previousStudio=storage:GetDataStore("PlayerData_Studio_V3")
	local a,b=live,previousStudio
	local first,second="PlayerData_V3","PlayerData_Studio_V3"
	if studioSource=="STUDIO" then a,b=b,a first,second=second,first end
	local p,found=original(a,key,first)
	if not p then
		local other,exists=original(b,key,second)
		p=other
		found=found or exists
	end
	if not p then
		local v2=readFresh(legacy,key)
		if v2~=nil then
			assert(type(v2)=="table" and v2.Cash~=nil,"Unknown PlayerData_V2 layout")
			local values=migrate(v2)
			if v2.CashPeak~=nil then
				local peak=assert(decimal.parse(v2.CashPeak),"Invalid V2.CashPeak")
				if decimal.compare(peak,values.Cash)>0 then values.CashPeak=peak end
			end
			p={version=3,revision=0,values=values,importSource="PlayerData_V2"}
		else
			assert(not found,"Existing profile unreadable. Import stopped. No writes.")
			p={version=3,revision=0,values=migrate(nil),importSource="New Studio user"}
		end
	end
	if p.worlds==nil then
		local travel=readFresh(oldTravel,"u_"..session.userId)
		if travel~=nil then
			assert(type(travel)=="table" and validWorlds(travel.unlocked),"Invalid PortalData_v1.unlocked")
			p.worlds=table.clone(travel.unlocked)
		else
			p.worlds={}
		end
	end
	assert(validate(p),"Seed failed validation")
	p.importedAt=os.time()
	return p
end

local function claimStudio(session)
	connectStores()
	if not studioCopy then studioCopy=storage:GetDataStore(studioName) end
	local key=session.key
	local existing=readFresh(studioCopy,key)
	local seed
	if existing==nil then
		if session.userId<=0 then
			error("Use Play with your Roblox account. Simulated player has no original UserId.")
		end
		seed=seedStudio(session)
	end
	if session.leaving or closing then return nil end
	local blocked
	local result=studioCopy:UpdateAsync(key,function(current)
		if session.leaving or closing then return nil end
		local p
		if current==nil then
			if not seed then blocked="Profile changed during read" return nil end
			p=table.clone(seed)
		else
			assert(validate(current) and validWorlds(current.worlds),"Invalid Studio copy. Original data unchanged.")
			assert(type(current.revision)=="number" and current.revision>=0,"Invalid Studio revision")
			if current.owner and current.owner~=session.id then
				assert(type(current.expires)=="number","Invalid Studio lease")
				local remaining=current.expires-os.time()
				if remaining>0 then
					blocked="Previous Studio session active, seconds left: "..remaining
					return nil
				end
			end
			p=table.clone(current)
		end
		p.owner=session.id
		p.expires=os.time()+90
		return p
	end)
	if not result or result.owner~=session.id then error(blocked or "Studio claim cancelled") end
	session.source=result.importSource or studioName
	print("[V4.5] Loaded",key,"from",session.source,"revision",result.revision,"mode",result.trial and result.trial.mode or "main")
	return {values=result.values,worlds=result.worlds,lastWorld=result.lastWorld,trial=result.trial}
end

local function claim(session)
	if studio then return claimStudio(session) end
	connectStores()
	local key=session.key
	local existing,info=store:GetAsync(key)
	local seed,changed
	if existing~=nil then
		seed,changed=normalize(existing,key)
		if seed.owner and seed.owner~=session.id and seed.expires>os.time() then return nil end

	end
	local initial
	if existing==nil then
		local previous
		if not seed and session.userId>0 then previous=legacy:GetAsync(key) end
		if previous~=nil then
			assert(type(previous)=="table" and previous.Cash~=nil,"Unrecognized PlayerData_V2.Cash")
		end
		initial={version=3,revision=0,values=seed and table.clone(seed.values) or migrate(previous)}
	end
	local imported=seed and seed.worlds
	if imported==nil then
		local data
		if session.userId>0 then data=oldTravel:GetAsync("u_"..session.userId) end
		assert(data==nil or (type(data)=="table" and validWorlds(data.unlocked)),"Invalid PortalData_v1.unlocked")
		imported=data and data.unlocked or {}
		changed=existing~=nil
	end
	if session.leaving or session.cancelled then return end
	if changed then
		assert(info and info.Version,"Missing profile version")
		local backup=storage:GetDataStore(studio and "Ascension44BackupStudio" or "Ascension44Backup")
		local id=http:GenerateGUID(false)
		backup:SetAsync(id,{key=key,version=info.Version,profile=existing,at=os.time()})
		warn("[V4.5] Backup",key,id)
		seed.backup44=id
	end
	local profile=store:UpdateAsync(key,function(old,current)
		if session.leaving or session.cancelled then return nil end
		if existing==nil then
			if old~=nil then return nil end
		elseif not old or not current or not info or current.Version~=info.Version then
			return nil
		end
		local nextData=initial or table.clone(seed)
		nextData.worlds=nextData.worlds or table.clone(imported)
		assert(validate(nextData),"Profile changed")
		nextData.owner=session.id
		nextData.expires=os.time()+(studio and 90 or 180)
		return nextData
	end)
	if profile and profile.owner==session.id then
		return {values=profile.values,worlds=profile.worlds,lastWorld=profile.lastWorld,trial=profile.trial}
	end
end
local function write(session,state,release)
	if session.uncertain then return false end
	if not validValues(state.values) or not validWorlds(state.worlds) then return false end
	local token = http:GenerateGUID(false)
	for attempt=1,4 do
		local ok,result = pcall(function()
			local destination=store
			if studio then destination=assert(studioCopy,"Studio copy not open") end
			return destination:UpdateAsync(session.key,function(old)
				if not validate(old) then return nil end
				if old.owner ~= session.id then
					if release and old.lastWrite == token and not old.owner then return old end
					return nil
				end
				if old.lastWrite == token then return old end
				old.values = state.values
				old.worlds = state.worlds
				old.lastWorld=state.lastWorld
				old.trial = state.trial
				assert(validate(old),"Refusing invalid save")
				old.lastWrite = token
				old.revision = (old.revision or 0)+1
				old.savedAt = os.time()
				if release then
					old.owner,old.expires = nil,nil
				else
					old.expires = os.time()+(studio and 90 or 180)
				end
				return old
			end)
		end)
		if ok then return result ~= nil and result.lastWrite == token end
		warn("Save failed",session.key,result)
		if attempt < 4 then task.wait(attempt) end
	end
	return false
end
local worlds=require(shared:WaitForChild("PortalConfig")).Worlds
local function resolve(player,id)
	for _,world in ipairs(worlds) do
		if world.id==id and (not world.unlock or player:GetAttribute("Portal_"..world.unlock)) then return world end
	end
	return worlds[1]
end
local function snapshot(player,session)
	local state = table.clone(session.state)
	if state.trial then state.trial = table.clone(state.trial) end
	local current = state.trial or state
	current.lastWorld=resolve(player,player:GetAttribute("CurrentWorld")).id
	current.values = ledger.snapshot(player) or current.values
	current.worlds = table.clone(current.worlds)
	for _,portal in ipairs(portals) do
		if portal.hasRequirements and player:GetAttribute("Portal_"..portal.id) then
			current.worlds[portal.id] = true
		end
	end
	return state
end
local function transition(state,mode,off)
	if mode == "back" then
		if not state.trial then return nil end
		local previous = state.trial.off == true
		state.trial = nil
		return state,previous
	end
	if state.trial then off = state.trial.off == true end
	state.trial = {
		mode=mode,values=migrate(nil),off=off == true,
		worlds=mode == "stats" and table.clone(state.worlds) or {}
	}
	return state,off == true
end
local function apply(player,state,first)
	local current = state.trial or state
	player:SetAttribute("ProfileMode",current.mode or "main")
	player:SetAttribute("PassesPaused",current.mode == "new")
	for _,portal in ipairs(portals) do
		if portal.hasRequirements then
			player:SetAttribute("Portal_"..portal.id,current.worlds[portal.id] == true)
		end
	end
	player:SetAttribute("CurrentWorld",resolve(player,current.lastWorld).id)
	local values = table.clone(current.values)
	if first then
		ledger.open(player,values)
	else
		ledger.replace(player,values)
	end
end
local function finish(player)
	local session = sessions[player]
	if not session or session.leaving then return end
	session.leaving = true
	player:SetAttribute("EconomyReady",false)
	while session.loading or session.writing do task.wait() end
	if session.state and not session.uncertain then
		local state = session.state
		if session.opened then state = snapshot(player,session) end
		if not write(session,state,true) then warn("Final save failed",session.key)
		elseif studio then print("[V4.5] Saved and released",session.key) end
	end
	ledger.close(player)
	sessions[player] = nil
end
local function notice(player,message)
	if player.Parent == players then event:FireClient(player,"ProfileNotice",message) end
end
local function home(player,character,force)
	local char=character or player.Character
	if not char or char~=player.Character then return end
	local world=resolve(player,player:GetAttribute("CurrentWorld"))
	local target=workspace:FindFirstChild(world.targetName,true)
	if not target or not target:IsA("PVInstance") then
		world=worlds[1]
		target=workspace:FindFirstChild(world.targetName,true)
	end
	player:SetAttribute("CurrentWorld",world.id)
	if not target or not target:IsA("PVInstance") or (not force and world==worlds[1]) then return end
	local root=char:FindFirstChild("HumanoidRootPart") or char:WaitForChild("HumanoidRootPart",10)
	if not root or player.Character~=char or player:GetAttribute("CurrentWorld")~=world.id then return end
	root.AssemblyLinearVelocity=Vector3.zero
	root.AssemblyAngularVelocity=Vector3.zero
	char:PivotTo(target:GetPivot()*CFrame.new(0,3,0))
end
local function switch(player,mode)
	if not studio and player.Name ~= "4rwzk" then return end
	local session = sessions[player]
	if not session or not session.opened or session.leaving or closing or session.uncertain then return end
	if session.switching or os.clock() < (session.nextCommand or 0) then return end
	if mode == "back" and not session.state.trial then
		notice(player,"Your main profile is already active.")
		return
	end
	session.switching = true
	session.nextCommand = os.clock()+0.8
	player:SetAttribute("EconomyReady",false)
	while session.writing and not session.leaving do task.wait() end
	if session.leaving or session.uncertain or closing then return end
	session.writing = true
	local ok,reason = pcall(function()
		local candidate,off = transition(snapshot(player,session),mode,player:GetAttribute("BoostsOff"))
		assert(candidate and write(session,candidate,false),"Profile change unconfirmed")
		session.state = candidate
		apply(player,candidate,false)
		player:SetAttribute("BoostsOff",off)
	end)
	session.writing,session.switching = false,false
	if not ok then
		player:SetAttribute("SaveStatus","Unavailable")
		session.uncertain = true
		warn("Profile switch failed",session.key,reason)
		player:Kick("Could not confirm profile switch. Rejoin in a few minutes.")
		return
	end
	if session.leaving or closing then return end
	session.due = os.clock()+(studio and 25 or 50)
	local moved,problem = pcall(home,player,player.Character,true)
	if not moved then warn(problem) end
	player:SetAttribute("EconomyReady",true)
	event:FireAllClients("Reset",player,config.Currencies)
	notice(player,mode == "back" and "Your main profile has been restored." or mode == "new" and "New player mode. Game passes paused. Use /backplr to return." or "Test stats reset. Use /backplr to return.")
end
local function grantAll(currency,amount)
	for _,player in ipairs(players:GetPlayers()) do ledger.grant(player,currency,amount) end
end

local function reset(player)
	if ledger.reset(player) then event:FireAllClients("Reset",player,config.Currencies) end
end

local function command(player,text)
	if player.Name ~= "4rwzk" then return end
	local args = {}
	for word in text:gmatch("%S+") do table.insert(args,word) end
	local target = args[2]
	local key = target and target:lower()
	if args[1] == "/give" and target and table.find(config.Currencies,args[4]) then
		local amount = decimal.parse(args[3])
		if not amount or amount == "0" then return end
		if key == "all" or key == "allgame" then
			grantAll(args[4],amount)
			if not studio and key == "allgame" then
				local payload = {id=http:GenerateGUID(false),origin=origin,currency=args[4],amount=amount}
				local ok,reason = pcall(messaging.PublishAsync,messaging,"AscensionGiveV3",payload)
				if not ok then warn(reason) end
			end
		else
			local recipient = players:FindFirstChild(target)
			if recipient then ledger.grant(recipient,args[4],amount) end
		end
	elseif args[1] == "/res" then
		if key == "all" then
			for _,recipient in ipairs(players:GetPlayers()) do reset(recipient) end
		else
			local recipient = player
			if target then recipient = players:FindFirstChild(target) end
			if recipient then reset(recipient) end
		end
	end
end

local function dispatch(player,text)
	if type(text) ~= "string" then return end
	local name = text:lower():match("^%s*(/%a+)%s*$")
	local mode = commands[name]
	if mode then switch(player,mode) end
end
local function registerCommands()
	for alias in pairs(commands) do
		local item = Instance.new("TextChatCommand")
		item.Name = "Ascension_"..alias:sub(2)
		item.PrimaryAlias = alias
		item.Triggered:Connect(function(source,text)
			local player = source and players:GetPlayerByUserId(source.UserId)
			if player then dispatch(player,text) end
		end)
		item.Parent = chat
	end
end
local function load(session)
	local reason
	local attempts = studio and 14 or 7
	for attempt=1,attempts do
		if session.leaving or closing or session.cancelled then return nil end
		local ok,state = pcall(claim,session)
		if ok and state then return state end
		reason = ok and "Session already active" or tostring(state)
		warn("[Ascension] Profile",session.key,reason)
		if reason:find("[V4.5]",1,true) or reason:find("No writes.",1,true)
			or reason:find("Simulated player",1,true) or reason:find("Invalid Studio",1,true) then break end
		if studio and (reason:find("403") or reason:find("StudioAccessToApisNotAllowed")) then break end
		if attempt < attempts then
			local delay=math.min(4,attempt)
			if studio and reason:find("Previous Studio session",1,true) then delay=8 end
			for _=1,delay*4 do
				if session.leaving or closing then return nil end
				task.wait(0.25)
			end
		end
	end
	return nil,reason
end
local function startProfile(player,session)
	local reason
	session.state,reason = load(session)
	if not session.state then
		session.issue=tostring(reason)
		warn("[V4.5] Load failed",session.key,reason)
	elseif studio then
		player:SetAttribute("ImportSource",session.source)
	end
	player:SetAttribute("SaveStatus",session.state and "Ready" or "Unavailable")
end
local function join(player)
	if closing or sessions[player] or player.Parent ~= players then return end
	local session = {key="UID_"..player.UserId,userId=player.UserId,id=http:GenerateGUID(false),loading=true}
	sessions[player] = session
	player:SetAttribute("EconomyReady",false)
	player:SetAttribute("SaveStatus","Loading")
	startProfile(player,session)
	session.loading = false
	if session.leaving or closing then return end
	if not session.state then
		player:Kick(studio and ("V4.5 | "..string.sub(session.issue or "See Output",1,210)) or "Save unavailable or already in use. Please rejoin in a few minutes.")
		return
	end
	apply(player,session.state,true)
	if session.state.trial then player:SetAttribute("BoostsOff",session.state.trial.off==true) end
	session.opened = true
	player:GetAttributeChangedSignal("CurrentWorld"):Connect(function()
		if session.due and not session.leaving then session.due=math.min(session.due,os.clock()+5) end
	end)
	player.CharacterAdded:Connect(function(char)
		if not session.leaving then task.defer(home,player,char,false) end
	end)
	if player.Character then task.defer(home,player,player.Character,false) end
	if studio then print("[Ascension] Profile",player.Name,player:GetAttribute("SaveStatus"),player:GetAttribute("ProfileMode")) end
	session.due = os.clock()+(studio and 24 or 45)+math.random(0,5)
	for _,portal in ipairs(portals) do
		if portal.hasRequirements then
			player:GetAttributeChangedSignal("Portal_"..portal.id):Connect(function()
				if not session.leaving and session.due then session.due = math.min(session.due,os.clock()+2) end
			end)
		end
	end
	player.Chatted:Connect(function(text)
		dispatch(player,text)
		command(player,text)
	end)
	player:SetAttribute("EconomyReady",true)
	if session.state.trial then
		task.delay(3,function()
			if sessions[player] == session and session.state.trial then
				notice(player,"Test profile active. Use /backplr to return.")
			end
		end)
	end
end
local function autosave(player,session)
	if session.writing or session.leaving or session.switching or session.uncertain then return end
	session.writing = true
	local completed,saved = pcall(function() return write(session,snapshot(player,session),false) end)
	local ok = completed and saved
	session.writing = false
	session.due = os.clock()+(studio and 25 or 55)
	if not ok and not session.leaving then
		player:SetAttribute("SaveStatus","Unavailable")
		warn("[V4.5] Autosave failed",session.key,saved)
		session.uncertain = true
		player:SetAttribute("EconomyReady",false)
		player:Kick("Save connection lost. Please rejoin.")
	end
end
players.PlayerRemoving:Connect(finish)
players.PlayerAdded:Connect(join)
local registered,problem = pcall(registerCommands)
if not registered then warn("[Ascension] Using chat fallback",problem) end
for _,player in ipairs(players:GetPlayers()) do task.spawn(join,player) end
game:BindToClose(function()
	closing = true
	local list = {}
	for player in pairs(sessions) do table.insert(list,player) end
	for _,player in ipairs(list) do task.spawn(finish,player) end
	local untilTime = os.clock()+26
	while next(sessions) and os.clock()<untilTime do task.wait(0.1) end
end)
if studio then print("[V4.5] Studio persistence:",studioName) end
task.spawn(function()
	while task.wait(2) and not closing do
		for player,session in pairs(sessions) do
			if not session.leaving and session.due and os.clock() >= session.due and not session.writing then
				task.spawn(autosave,player,session)
			end
		end
		for id,expires in pairs(seen) do
			if os.clock()>expires then seen[id] = nil end
		end
	end
end)
if studio then return end
local ok,reason = pcall(function()
	messaging:SubscribeAsync("AscensionGiveV3",function(message)
		local payload = message.Data
		if type(payload) ~= "table" or payload.origin == origin or type(payload.id) ~= "string" or seen[payload.id] then return end
		if not decimal.valid(payload.amount) or not table.find(config.Currencies,payload.currency) then return end
		seen[payload.id] = os.clock()+600
		grantAll(payload.currency,payload.amount)
	end)
end)
if not ok then warn(reason) end