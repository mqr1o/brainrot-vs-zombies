--[[
	Net.lua
	Location in Studio: ReplicatedStorage > Modules > Net (ModuleScript)

	Thin wrapper around RemoteDefinitions that adds:
	  - A single place to attach OnServerEvent / OnServerInvoke handlers
	  - Per-player, per-remote rate limiting (token bucket) to blunt
	    RemoteEvent spam / basic exploit DoS attempts

	This is intentionally simple for MVP. It is NOT a replacement for
	AntiExploitService's ownership/cost/cooldown validation — it only
	protects against raw spam volume.
]]

local RunService = game:GetService("RunService")
local RemoteDefinitions = require(game:GetService("ReplicatedStorage").Shared.RemoteDefinitions)

local Net = {}

-- { [remoteName] = { maxTokens = n, refillPerSecond = n } }
-- Tune per remote based on expected legitimate call frequency.
local RATE_LIMITS = {
	RequestQueue = { maxTokens = 3, refillPerSecond = 0.5 },
	RequestLeave = { maxTokens = 2, refillPerSecond = 0.5 },
	RequestSendEnemy = { maxTokens = 4, refillPerSecond = 2 },
	GetSessionState = { maxTokens = 3, refillPerSecond = 0.5 },
	RequestToggleZombies = { maxTokens = 1, refillPerSecond = 0.2 },
	RequestPlaceUnit = { maxTokens = 5, refillPerSecond = 2 },
	RequestSellUnit = { maxTokens = 5, refillPerSecond = 2 },
	RequestUpgradeUnit = { maxTokens = 5, refillPerSecond = 1 },
	RequestSetLoadout = { maxTokens = 3, refillPerSecond = 0.5 },
	GetPlayerData = { maxTokens = 4, refillPerSecond = 0.5 },
	RequestPurchasePrompt = { maxTokens = 5, refillPerSecond = 1 },
}

-- [player][remoteName] = { tokens = n, lastRefill = os.clock() }
local _buckets = {}

local function getBucket(player, remoteName)
	local limit = RATE_LIMITS[remoteName]
	if not limit then
		return nil -- no rate limit configured for this remote; allow through
	end

	_buckets[player] = _buckets[player] or {}
	local playerBuckets = _buckets[player]

	if not playerBuckets[remoteName] then
		playerBuckets[remoteName] = {
			tokens = limit.maxTokens,
			lastRefill = os.clock(),
		}
	end

	local bucket = playerBuckets[remoteName]
	local now = os.clock()
	local elapsed = now - bucket.lastRefill
	bucket.tokens = math.min(limit.maxTokens, bucket.tokens + elapsed * limit.refillPerSecond)
	bucket.lastRefill = now

	return bucket
end

-- Returns true if this call is allowed, false if it should be dropped.
local function checkRateLimit(player, remoteName)
	local bucket = getBucket(player, remoteName)
	if not bucket then
		return true
	end
	if bucket.tokens >= 1 then
		bucket.tokens -= 1
		return true
	end
	return false
end

function Net.CleanupPlayer(player)
	_buckets[player] = nil
end

-- Attach a handler to a RemoteEvent's OnServerEvent, with rate limiting applied.
-- handler(player, ...) is only called if the player is within their rate limit.
function Net.OnEvent(remoteName, handler)
	assert(RunService:IsServer(), "Net.OnEvent must be called from the server")
	local remotes = RemoteDefinitions.Get()
	local remote = remotes[remoteName]
	assert(remote, ("Net.OnEvent: unknown remote '%s'"):format(remoteName))

	remote.OnServerEvent:Connect(function(player, ...)
		if checkRateLimit(player, remoteName) then
			local ok, err = pcall(handler, player, ...)
			if not ok then
				warn(("Net.OnEvent handler error for %s: %s"):format(remoteName, tostring(err)))
			end
		end
	end)
end

-- Attach a handler to a RemoteFunction's OnServerInvoke, with rate limiting applied.
-- handler(player, ...) must return the value(s) to send back to the client.
function Net.OnInvoke(remoteName, handler)
	assert(RunService:IsServer(), "Net.OnInvoke must be called from the server")
	local remotes = RemoteDefinitions.Get()
	local remote = remotes[remoteName]
	assert(remote, ("Net.OnInvoke: unknown remote '%s'"):format(remoteName))

	remote.OnServerInvoke = function(player, ...)
		if not checkRateLimit(player, remoteName) then
			return { success = false, error = "RateLimited" }
		end
		local ok, result = pcall(handler, player, ...)
		if not ok then
			warn(("Net.OnInvoke handler error for %s: %s"):format(remoteName, tostring(result)))
			return { success = false, error = "ServerError" }
		end
		return result
	end
end

-- Fire a RemoteEvent to a single player.
function Net.FireClient(remoteName, player, ...)
	local remotes = RemoteDefinitions.Get()
	local remote = remotes[remoteName]
	assert(remote, ("Net.FireClient: unknown remote '%s'"):format(remoteName))
	remote:FireClient(player, ...)
end

-- Fire a RemoteEvent to all players.
function Net.FireAllClients(remoteName, ...)
	local remotes = RemoteDefinitions.Get()
	local remote = remotes[remoteName]
	assert(remote, ("Net.FireAllClients: unknown remote '%s'"):format(remoteName))
	remote:FireAllClients(...)
end

return Net
