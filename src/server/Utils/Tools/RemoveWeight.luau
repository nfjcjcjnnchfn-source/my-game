local SpecialToolsIds = {
	"Fists";
	"Stomp"
};
return function(plr : Player)
	local ToolInChar = plr.Character:FindFirstChildOfClass("Tool")
	if ToolInChar then
		if not table.find(SpecialToolsIds, ToolInChar.Name) then
			ToolInChar:Destroy()
			return true
		end
	else
		for _, itm in plr.Backpack:GetChildren() do
			if itm:IsA("Tool") and not table.find(SpecialToolsIds, itm.Name) then
				itm:Destroy()
			end
		end
		return true
	end
end