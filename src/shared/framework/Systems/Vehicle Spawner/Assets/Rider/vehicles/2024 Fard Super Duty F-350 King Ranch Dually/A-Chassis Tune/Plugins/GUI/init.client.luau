local mouse = game.Players.LocalPlayer:GetMouse()
car = script.Parent.Car.Value
local handler = car.Top
local open = false
local FLI = false
local on = false
local up = true

local RG = true
local MF = true
local FF = true
local drl = true

local S1 = true

local mf = script.Parent.TG.MF
local ff = script.Parent.TG.FF
local rg = script.Parent.TG.RG
local b = script.Parent.TG.TG

local SR1 = true
local SR2 = true
local sr1 = script.Parent.TG.SR1
local sr2 = script.Parent.TG.SR2

local FL = true
local FR = true
local RL = true
local RR = true
local fl = script.Parent.TG.FL
local fr = script.Parent.TG.FR
local rl = script.Parent.TG.RL
local rr = script.Parent.TG.RR

b.MouseButton1Click:connect(function()
	if up == true then
		handler:FireServer("TG1",true)
		up = false
	elseif up == false then
		handler:FireServer("TG1",false)
		up = true
	end

end)



mf.MouseButton1Click:connect(function()
	if MF == true then
		handler:FireServer("MF",true)
		MF = false
	elseif MF == false then
		handler:FireServer("MF",false)
		MF = true
	end

end)

rg.MouseButton1Click:connect(function()
	if RG == true then
		handler:FireServer("RG",true)
		RG = false
	elseif RG == false then
		handler:FireServer("RG",false)
		RG = true
	end

end)


ff.MouseButton1Click:connect(function()
	if FF == true then
		handler:FireServer("FF",true)
		FF = false
	elseif FF == false then
		handler:FireServer("FF",false)
		FF = true
	end

end)



fl.MouseButton1Click:connect(function()
	if FL == true then
		handler:FireServer("FL",true)
		FL = false
	elseif FL == false then
		handler:FireServer("FL",false)
		FL = true
	end

end)



fr.MouseButton1Click:connect(function()
	if FR == true then
		handler:FireServer("FR",true)
		FR = false
	elseif FR == false then
		handler:FireServer("FR",false)
		FR = true
	end

end)

rl.MouseButton1Click:connect(function()
	if RL == true then
		handler:FireServer("RL",true)
		RL = false
	elseif RL == false then
		handler:FireServer("RL",false)
		RL = true
	end

end)
sr1.MouseButton1Click:connect(function()
	if SR1 == true then
		handler:FireServer("SR1",true)
		SR1 = false
	elseif SR1 == false then
		handler:FireServer("SR1",false)
		SR1 = true
	end

end)
sr2.MouseButton1Click:connect(function()
	if SR2 == true then
		handler:FireServer("SR2",true)
		SR2 = false
	elseif SR2 == false then
		handler:FireServer("SR2",false)
		SR2 = true
	end

end)
local start = false
rr.MouseButton1Click:connect(function()
	if RR == true then
		handler:FireServer("RR",true)
		RR = false
	elseif RR == false then
		handler:FireServer("RR",false)
		RR = true
	end

end)



	mouse.KeyDown:connect(function (key)
		key = string.lower(key)
		if key == "r" then
			if open == true then
				script.Parent.TG.Visible = true
				open = false
			else
				script.Parent.TG.Visible = false
				open = true
			end
		end
	end)



	mouse.KeyDown:connect(function (key)
		key = string.lower(key)
		if key == "j" then
			if drl == true then
				handler:FireServer("on",true)
			drl = false
			start = true
			else
				handler:FireServer("on",false)
			start = true
			start = false
			end
		end
	end)




mouse.KeyDown:connect(function (key)
	key = string.lower(key)
	if key == "k" then
		if start == true then
			handler:FireServer("start",true)
			start = false
		else
			wait(.01)
		end
	end
end)