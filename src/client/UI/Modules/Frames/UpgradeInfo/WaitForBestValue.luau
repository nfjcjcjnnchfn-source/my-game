-- Polls a getter until it reports the expected value, or times out.
-- Used after a server purchase call to wait for the "UpdateLocalData" RemoteEvent
-- to actually replicate before trusting LocalData.Data for a visual refresh.
-- (Mirrors the pattern already used by SaveWaitForUpdateStageInData for stages.)
return function(getter: () -> any, target: any)
	local atts = 0
	repeat
		task.wait(.05)
		atts += 1
	until getter() == target or atts >= 20
	return atts < 20
end
