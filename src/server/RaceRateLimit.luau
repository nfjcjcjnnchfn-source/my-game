
local Players = game:GetService("Players")
local RateLimit = {}

local buckets = {}

RateLimit.OnDenied = nil
local WARN_COOLDOWN = 5

function RateLimit.Allow(player, remoteName, ratePerSec, burst)
	if not player or not remoteName then return false end
	local userId = player.UserId
	local now = os.clock()

	local userBuckets = buckets[userId]
	if not userBuckets then
		userBuckets = {}
		buckets[userId] = userBuckets
	end

	local b = userBuckets[remoteName]
	if not b then
		b = {
			tokens = burst,
			lastRefill = now,
			cap = burst,
			refillRate = ratePerSec,
			lastDeniedWarnTick = 0,
		}
		userBuckets[remoteName] = b
	else
		b.cap = burst
		b.refillRate = ratePerSec
	end

	local elapsed = now - b.lastRefill
	if elapsed > 0 then
		b.tokens = math.min(b.cap, b.tokens + elapsed * b.refillRate)
		b.lastRefill = now
	end

	if b.tokens >= 1 then
		b.tokens -= 1
		return true
	else
		if (now - b.lastDeniedWarnTick) > WARN_COOLDOWN then
			b.lastDeniedWarnTick = now
			warn(string.format(
				"[RaceRateLimit] %s denied for %s (rate=%.2f/s, burst=%d) — next warn in %ds",
				player.Name, remoteName, ratePerSec, burst, WARN_COOLDOWN))
			if RateLimit.OnDenied then
				local ok = pcall(RateLimit.OnDenied, player, remoteName, ratePerSec)
				if not ok then end
			end
		end
		return false
	end
end

function RateLimit.Clear(player)
	if not player then return end
	buckets[player.UserId] = nil
end

function RateLimit.Inspect(player)
	return buckets[player and player.UserId or -1]
end

Players.PlayerRemoving:Connect(function(player)
	buckets[player.UserId] = nil
end)

print("[RaceRateLimit] v1.0 loaded")
return RateLimit
