local musicBridge = {}

local handler = nil

function musicBridge.register(callback)
	handler = callback
end

function musicBridge.setMuted(muted)
	if handler then
		handler(muted)
	end
end

return musicBridge