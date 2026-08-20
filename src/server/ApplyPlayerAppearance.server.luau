local Players = game:GetService("Players")

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		-- Aspetta che il personaggio sia pronto
		character:WaitForChild("HumanoidRootPart")

		-- Ottieni il modello originale aspetto del giocatore
		local appearanceModel = Players:GetCharacterAppearanceAsync(player.UserId)

		-- Funzione per copiare gli accessori e vestiti solo se non già presenti
		local function copyIfMissing(source, target)
			for _, item in pairs(source:GetChildren()) do
				if (item:IsA("Accessory")
					or item:IsA("Shirt")
					or item:IsA("Pants")
					or item:IsA("ShirtGraphic")
					or item:IsA("BodyColors")
					or item:IsA("CharacterMesh")
					or item:IsA("Decal")) then

					local alreadyExists = target:FindFirstChild(item.Name)
					if not alreadyExists then
						item:Clone().Parent = target
					end
				end
			end
		end

		-- Aggiungi gli accessori e vestiti mancanti dal modello originale al personaggio
		copyIfMissing(appearanceModel, character)
	end)
end)
