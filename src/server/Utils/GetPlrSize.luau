local Sizes = {
	[0] = {
		BodyDepthScale = 0.3,
		BodyHeightScale = 0.75,
		BodyWidthScale = 0.3,
		HeadScale = 0.8,
	},
	[1e2] = {
		BodyDepthScale = 1,
		BodyHeightScale = 1.1,
		BodyWidthScale = 1,
		HeadScale = 0.9,
	},
	[1e3] = {
		BodyDepthScale = 2,	
		BodyHeightScale = 2*0.9,
		BodyWidthScale = 2,
		HeadScale = 1,
	},
	[1e6] = {
		BodyDepthScale = 16,
		BodyHeightScale = 16*0.9,
		BodyWidthScale = 16,
		HeadScale = 8,
	},
	[1e9] = {
		BodyDepthScale = 32,
		BodyHeightScale = 32*0.9,
		BodyWidthScale = 32,
		HeadScale = 16,
	},
	[1e12] = { 
		BodyDepthScale = 48,
		BodyHeightScale = 48*0.9,
		BodyWidthScale = 48,
		HeadScale = 24,
	},
	[1e15] = {
		BodyDepthScale = 64,
		BodyHeightScale = 64*0.9,
		BodyWidthScale = 64,
		HeadScale = 32,
	},
	[1e18] = {
		BodyDepthScale = 80,
		BodyHeightScale = 80*0.9,
		BodyWidthScale = 80,
		HeadScale = 40,
	},
	[1e21] = {
		BodyDepthScale = 96, 
		BodyHeightScale = 96*0.9,
		BodyWidthScale = 96,
		HeadScale = 48,
	},
	[1e24] = {
		BodyDepthScale = 112,
		BodyHeightScale = 112*0.9,
		BodyWidthScale = 112,
		HeadScale = 56,
	},
	[1e27] = {
		BodyDepthScale = 136,
		BodyHeightScale = 136*0.9,
		BodyWidthScale = 136,
		HeadScale = 68,
	},
	[1e30] = {
		BodyDepthScale = 160,
		BodyHeightScale = 160*0.9,
		BodyWidthScale = 160,
		HeadScale = 80,
	},
	[1e33] = {	
		BodyDepthScale = 184,
		BodyHeightScale = 184*0.9,
		BodyWidthScale = 184,
		HeadScale = 92,
	},
	[1e36] = {
		BodyDepthScale = 208,
		BodyHeightScale = 208*0.9,
		BodyWidthScale = 208,
		HeadScale = 104,
	},
	[1e39] = {
		BodyDepthScale = 232,
		BodyHeightScale = 232*0.9,
		BodyWidthScale = 232,
		HeadScale = 116,
	},
	[1e42] = {
		BodyDepthScale = 256,
		BodyHeightScale = 256*0.9,
		BodyWidthScale = 256,
		HeadScale = 128,
	},
	[1e45] = {
		BodyDepthScale = 280,
		BodyHeightScale = 280*0.9,
		BodyWidthScale = 280,
		HeadScale = 140,
	},

	[1e48] = {
		BodyDepthScale = 304,
		BodyHeightScale = 304*0.9,
		BodyWidthScale = 304,
		HeadScale = 152,
	},
	[1e51] = {
		BodyDepthScale = 328,
		BodyHeightScale = 328*0.9,
		BodyWidthScale = 328,
		HeadScale = 164,
	},
	[1e54] = {
		BodyDepthScale = 352,
		BodyHeightScale = 352*0.9,
		BodyWidthScale = 352,
		HeadScale = 176,
	},
	[1e57] = {
		BodyDepthScale = 376,
		BodyHeightScale = 376*0.9,
		BodyWidthScale = 376,
		HeadScale = 188,
	},
	[1e60] = {	
		BodyDepthScale = 400,
		BodyHeightScale = 400*0.9,
		BodyWidthScale = 400,
		HeadScale = 200,
	},
	[1e63] = {
		BodyDepthScale = 424,
		BodyHeightScale = 424*0.9,
		BodyWidthScale = 424,
		HeadScale = 212,
	},
	[1e66] = {
		BodyDepthScale = 448,
		BodyHeightScale = 448*0.9,
		BodyWidthScale = 448,
		HeadScale = 224,
	},
	[1e69] = {
		BodyDepthScale = 472,
		BodyHeightScale = 472*0.9,
		BodyWidthScale = 472,
		HeadScale = 236,
	},
	[1e75] = {
		BodyDepthScale = 520,
		BodyHeightScale = 520*0.9,
		BodyWidthScale = 520,
		HeadScale = 260,
	},
	[1e81] = {
		BodyDepthScale = 568,
		BodyHeightScale = 568*0.9,
		BodyWidthScale = 568,
		HeadScale = 284,
	},
	[1e87] = {
		BodyDepthScale = 616,
		BodyHeightScale = 616*0.9,
		BodyWidthScale = 616,
		HeadScale = 308,
	},
	[1e90] = {
		BodyDepthScale = 640,
		BodyHeightScale = 480,
		BodyWidthScale = 640,
		HeadScale = 320,
	},
	[1e93] = {
		BodyDepthScale = 664,
		BodyHeightScale = 498,
		BodyWidthScale = 664,
		HeadScale = 332,
	},
	[1e96] = {
		BodyDepthScale = 688,
		BodyHeightScale = 516,
		BodyWidthScale = 688,
		HeadScale = 344,
	},
	[1e102] = {
		BodyDepthScale = 736,
		BodyHeightScale = 552,
		BodyWidthScale = 736,
		HeadScale = 368,
	},
	[1e108] = {
		BodyDepthScale = 784,
		BodyHeightScale = 588,
		BodyWidthScale = 784,
		HeadScale = 392,
	},
	[1e111] = {
		BodyDepthScale = 808,
		BodyHeightScale = 606,
		BodyWidthScale = 808,
		HeadScale = 404,
	},
	[1e112] = {
		BodyDepthScale = 816,
		BodyHeightScale = 612,
		BodyWidthScale = 816,
		HeadScale = 408,
	},
	[math.huge] = {
		BodyDepthScale = 816,
		BodyHeightScale = 612,
		BodyWidthScale = 816,
		HeadScale = 408,
	},
}

return function (plr : Player, Muscle : number)
	local function Interpolate(LowerSize, UpperSize, t)
		return LowerSize + (UpperSize - LowerSize) * t
	end
	local success, result = pcall(function()
		local lowerBound, upperBound = nil, nil
		for size in pairs(Sizes) do
			if size <= Muscle and (not lowerBound or size > lowerBound) then
				lowerBound = size
			end
			if size >= Muscle and (not upperBound or size < upperBound) then
				upperBound = size
			end
		end
		if lowerBound == upperBound then
			return Sizes[Muscle]
		end
		local lowerSize = Sizes[lowerBound]
		local upperSize = Sizes[upperBound]
		local t = (Muscle - lowerBound) / (upperBound - lowerBound)
		local interpolatedSize = {}
		for scaleType, lowerValue in pairs(lowerSize) do
			local upperValue = upperSize[scaleType]
			interpolatedSize[scaleType] = Interpolate(lowerValue, upperValue, t)
		end
		return interpolatedSize
	end)
	if not success then
		return {BodyDepthScale = 1, BodyHeightScale = 1, BodyWidthScale = 1, HeadScale = 1}
	end
	return result
end