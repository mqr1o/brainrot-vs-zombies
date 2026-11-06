--[[
	RemoteDefinitions.lua
	Location in Studio: ReplicatedStorage > Shared > RemoteDefinitions (ModuleScript)

	Single source of truth for every RemoteEvent / RemoteFunction in the game.
	Both server and client require this module. Calling .Get() creates the
	Instances on first call (server) or just looks them up (client), so we
	never scatter Instance.new("RemoteEvent") calls across the codebase and
	never silently rename a remote that other code already depends on.

	IMPORTANT: Only ADD new entries below. Never rename or remove an existing
	key once other code depends on it — add a new key instead and deprecate
	the old one explicitly if it must go away.
]]

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteDefinitions = {}

-- Canonical list of every remote the game uses.
-- "Event" = RemoteEvent (fire-and-forget, no return value)
-- "Function" = RemoteFunction (client expects a return value)
local REMOTE_LIST = {
	{ Name = "RequestQueue", Kind = "Event" },
	{ Name = "RequestLeave", Kind = "Event" },
	{ Name = "RequestSendEnemy", Kind = "Event" },
	{ Name = "LobbyUpdated", Kind = "Event" },
	{ Name = "ActionFeedback", Kind = "Event" },
	{ Name = "GetSessionState", Kind = "Function" },
	-- Placement
	{ Name = "RequestPlaceUnit", Kind = "Event" },      -- client -> server: {tileId, unitId}
	{ Name = "UnitPlaced", Kind = "Event" },             -- server -> client(s): broadcast state delta
	{ Name = "RequestSellUnit", Kind = "Event" },        -- client -> server: {tileId}

	-- Combat / Match state
	{ Name = "MatchStateUpdated", Kind = "Event" },      -- server -> client: batched per-tick delta
	{ Name = "WaveStarted", Kind = "Event" },            -- server -> client
	{ Name = "MatchEnded", Kind = "Event" },             -- server -> client: {result, rewards}

	-- Economy
	{ Name = "AuraUpdated", Kind = "Event" },            -- server -> client: {currentAura}
	{ Name = "RequestUpgradeUnit", Kind = "Function" },  -- client -> server: {unitId} -> {success, newLevel}

	-- Player data
	{ Name = "GetPlayerData", Kind = "Function" },       -- client -> server: () -> {playerData}
	{ Name = "RequestSetLoadout", Kind = "Function" },   -- client -> server: {unitIds} -> {success, error}

	-- Monetization
	{ Name = "RequestPurchasePrompt", Kind = "Event" },  -- client -> server: {productId}
	{ Name = "PurchaseGranted", Kind = "Event" },        -- server -> client: {productKey}

	-- Run / Checkpoint
	{ Name = "RunStateUpdated", Kind = "Event" },        -- server -> client: {runState}

	-- Zombie AI toggle
	{ Name = "RequestToggleZombies", Kind = "Event" },   -- client -> server: (no payload) flips zombie AI on/off
	{ Name = "ZombiesToggled", Kind = "Event" },         -- server -> client: {enabled}

	-- Cosmetic effects (client renders; server only says what happened)
	{ Name = "Vfx", Kind = "Event" },                    -- server -> client: {Kind, From, To, Color, ...}
}

local _cache = nil

local function buildFolder()
	local folder = ReplicatedStorage:FindFirstChild("RemoteEvents")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "RemoteEvents"
		folder.Parent = ReplicatedStorage
	end

	local map = {}
	for _, def in ipairs(REMOTE_LIST) do
		local existing = folder:FindFirstChild(def.Name)
		if existing then
			map[def.Name] = existing
		else
			if RunService:IsServer() then
				local className = (def.Kind == "Function") and "RemoteFunction" or "RemoteEvent"
				local inst = Instance.new(className)
				inst.Name = def.Name
				inst.Parent = folder
				map[def.Name] = inst
			else
				-- Client should never need to create remotes; if it's missing,
				-- the server hasn't booted yet or the name doesn't exist.
				-- We wait briefly rather than erroring immediately.
				map[def.Name] = folder:WaitForChild(def.Name, 10)
			end
		end
	end
	return map
end

-- Returns a table: RemoteDefinitions.Get().RequestPlaceUnit etc.
function RemoteDefinitions.Get()
	if not _cache then
		_cache = buildFolder()
	end
	return _cache
end

return RemoteDefinitions
