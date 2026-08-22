local P = script.Parent
local mainPart = P:FindFirstChild("SS")
if not mainPart then
	warn("Main part 'SS' not found.")
	return
end

----- NO EDITING BELOW -----
local weldedParts = {}
table.insert(weldedParts, mainPart)

function Weld(x, y)
	if x == y then return end -- avoid welding a part to itself

	local weld = Instance.new("Weld")
	weld.Part0 = x
	weld.Part1 = y
	local CJ = CFrame.new(x.Position)
	weld.C0 = x.CFrame:inverse() * CJ
	weld.C1 = y.CFrame:inverse() * CJ
	weld.Parent = x
	table.insert(weldedParts, y)
end

function WeldRec(instance)
	for _, v in pairs(instance:GetChildren()) do
		if v:IsA("BasePart") and v ~= mainPart then
			Weld(mainPart, v)
		end
		WeldRec(v)
	end	
end

WeldRec(P)
-- WeldRec(P.Parent:FindFirstChild("Lights"))

for _, v in pairs(weldedParts) do
	if v:IsA("BasePart") then
		v.Anchored = false
	end
end

script:Destroy()
