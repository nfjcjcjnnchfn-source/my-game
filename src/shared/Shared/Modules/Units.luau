--!strict

local Units = {}

Units.metersPerStud = 0.27
Units.earthGravity = 9.81

local metersPerStud = Units.metersPerStud

function Units.metersToStuds(meters: number): number
	return meters / metersPerStud
end

function Units.studsToMeters(studs: number): number
	return studs * metersPerStud
end

function Units.kmhToStuds(kmh: number): number
	return kmh / 3.6 / metersPerStud
end

function Units.studsToKmh(studs: number): number
	return studs * metersPerStud * 3.6
end

function Units.realisticGravity(): number
	return Units.earthGravity / metersPerStud
end

return table.freeze(Units)
