for i,v in pairs(script.Parent:GetDescendants()) do
	if v:IsA("TextButton") and v.Name == "BuyButton" then
		v.MouseButton1Click:Connect(function()
			local player = game.Players.LocalPlayer
			local price = v.Parent:FindFirstChild("Price").Value
			if v.Text == "Buy" then
				if player.leaderstats.Money.Value >= price then
					v.Text = "Equip"
					local toolName = v.Parent
					game.ReplicatedStorage.BuyEvent:FireServer(toolName, price)
					game.ReplicatedStorage.SavePurchasedItems:FireServer(toolName.Name) -- Fire event to save purchased item
					v.BackgroundColor3 = Color3.fromRGB(132, 255, 130)
				else
					v.Text = "Not enough money!"
					v.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
					wait(1)
					v.BackgroundColor3 = Color3.fromRGB(132, 255, 130)
					v.Text = "Buy"
				end
			elseif v.Text == "Equip" then
				local toolName = v.Parent
				game.ReplicatedStorage.EquipTool:FireServer(toolName)
				v.Text = "Unequip"
				v.BackgroundColor3 = Color3.fromRGB(255, 57, 43)
			elseif v.Text == "Unequip" then
				v.Text = "Equip"
				v.BackgroundColor3 = Color3.fromRGB(132, 255, 130)
				if player.Backpack:FindFirstChild(v.Parent.Name) then
					player.Backpack:FindFirstChild(v.Parent.Name):Destroy()
				end
				if player.Character:FindFirstChild(v.Parent.Name) then
					player.Character:FindFirstChild(v.Parent.Name):Destroy()
				end
			end
		end)
	end
end

