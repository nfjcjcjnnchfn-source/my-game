local Faces = {
	"Back",
	"Bottom",
	"Front",
	"Left",
	"Right",
	"Top"
};

return function(Part, Texture: string)
	if Part.Transparency == 1 then
		return
	end
	if Part:IsA("MeshPart") then
		Part.DoubleSided = true
		Part.TextureID = ""
	end
	Part.Transparency = 1
	for i = 1, #Faces do
		local Decal = Instance.new("Decal", Part)
		Decal.Texture = Texture
		Decal.Face = Faces[i]
	end
end