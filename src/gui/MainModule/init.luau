local Module = {}

Module.VERSION = script.VERSION.Value

function Module:Start()
	print('CineCam V' .. tostring(Module.VERSION) .. ' module has been STARTED')
	
	script.CinematicCamera.Version.Text = 'CinematicCamera V' .. tostring(script.VERSION.Value) .. ' :'
	
	local function InitPlayer(Player)
		if Player.PlayerGui:FindFirstChild('CinematicCamera') then
			print('Player ' .. Player.Name .. ' already has CinematicCamera')
		else
			script.CinematicCamera:Clone().Parent = Player.PlayerGui
			print('Player ' .. Player.Name .. ' has been given CinematicCamera')
		end
	end
	
	for _,Player in pairs(game.Players:GetChildren()) do
		InitPlayer(Player)
	end
	
	Module.PlayerAddedConnection = game.Players.PlayerAdded:Connect(InitPlayer)
end

function Module:Stop()
	print('CineCam V' .. tostring(Module.VERSION) .. ' module has been STOPPED')
	
	Module.PlayerAddedConnection:Disconnect()
	for _,Player in pairs(game.Players:GetChildren()) do
		if Player.PlayerGui:FindFirstChild('CinematicCamera') then
			Player.PlayerGui.CinematicCamera.Stop:FireAllClients()
			delay(0.05,function()
				Player.PlayerGui:FindFirstChild('CinematicCamera').Parent = script.Debris
			end)
		end
	end
end

print('CineCam V' .. tostring(Module.VERSION) .. ' module has been loaded')

return Module