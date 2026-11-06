--[[
	PlayerDataService.lua
	Location in Studio: ServerScriptService > Services > PlayerDataService (ModuleScript)

	Owns all persistent player data. Server-authoritative — this is the ONLY
	module that reads/writes the player DataStore. Every other service asks
	this module for data rather than touching DataStoreService directly.

	Features:
	  - Schema-versioned default data (see DEFAULT_DATA / SCHEMA_VERSION)
	  - Session locking via a SessionId written into the saved data, so a
	    second server claiming the same player's data can detect a conflict
	  - UpdateAsync-based saves (never SetAsync) to avoid clobbering
	  - Retry with backoff on transient DataStore failures
	  - Autosave loop + save-on-leave + save-on-shutdown
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Net = require(game:GetService("ReplicatedStorage").Modules.Net)

local PlayerDataService = {}

local SCHEMA_VERSION = 1
local DATASTORE_NAME = "BvZ_PlayerData_v1"
local AUTOSAVE_INTERVAL = 120 -- seconds
local MAX_RETRIES = 3
local RETRY_BACKOFF_BASE = 1.5 -- seconds

-- GetDataStore throws on a place that has never been published (and in
-- Studio without API access). A throw here would stop Bootstrap before the
-- match loop starts, so treat it as "no persistence" instead.
local storeOk, playerDataStore = pcall(function()
	return DataStoreService:GetDataStore(DATASTORE_NAME)
end)
if not storeOk then
	warn("PlayerDataService: DataStore unavailable (" .. tostring(playerDataStore) .. "); progress will not save this session.")
	playerDataStore = nil
end

-- In-memory cache: [userId] = { data = {...}, sessionId = "...", loaded = bool, dirty = bool }
local _sessions = {}

local function defaultData()
	return {
		SchemaVersion = SCHEMA_VERSION,
		Coins = 0,
		Aura = 0, -- meta-Aura is intentionally NOT the in-match resource; see EconomyService notes
		UnlockedUnits = {},
		UnitLevels = {},
		WorldProgress = {},
		CompletedStages = {},
		Achievements = {},
		Skins = {},
		Loadout = {},
		PvP = {
			Rating = 1000,
			Wins = 0,
			Losses = 0,
			WinStreak = 0,
			Rank = "Bronze",
		},
		Statistics = {},
		Settings = {},
		PurchasedBenefits = {},
	}
end

-- Migrates older-schema saves forward. Add a branch per version bump.
-- NEVER delete an old branch — a player could be loading after a long absence.
local function migrate(data)
	data.SchemaVersion = data.SchemaVersion or 0

	if data.SchemaVersion < 1 then
		-- Example first migration: nothing to do yet, this IS v1.
		data.SchemaVersion = 1
	end

	return data
end

local function withRetry(fn)
	local lastErr = nil
	for attempt = 1, MAX_RETRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		task.wait(RETRY_BACKOFF_BASE * attempt)
	end
	return false, lastErr
end

-- Loads a player's data, claiming a session lock. Returns (success, data|errorReason).
function PlayerDataService.Load(player)
	local userId = player.UserId
	local key = "Player_" .. userId
	local mySessionId = HttpService:GenerateGUID(false)
	if not playerDataStore then
		return false, "DataStoreUnavailable"
	end

	local ok, result = withRetry(function()
		return playerDataStore:UpdateAsync(key, function(oldData)
			if oldData == nil then
				local fresh = defaultData()
				fresh.SessionId = mySessionId
				fresh.SessionServerJobId = game.JobId
				fresh.SessionStartedAt = os.time()
				return fresh
			end

			-- Session lock check: if another server claimed this key very
			-- recently and hasn't released it, refuse to steal it out from
			-- under an active session (handles rare double-join edge cases).
			if oldData.SessionId
				and oldData.SessionServerJobId
				and oldData.SessionServerJobId ~= game.JobId
				and oldData.SessionStartedAt
				and (os.time() - oldData.SessionStartedAt) < 30
			then
				-- Too recent to safely take over; bail out of the transform
				-- by returning nil, which UpdateAsync treats as "no change"
				-- but we detect via a sentinel below.
				return nil
			end

			local migrated = migrate(oldData)
			migrated.SessionId = mySessionId
			migrated.SessionServerJobId = game.JobId
			migrated.SessionStartedAt = os.time()
			return migrated
		end)
	end)

	if not ok then
		warn(("PlayerDataService.Load failed for %s: %s"):format(player.Name, tostring(result)))
		return false, "DataStoreError"
	end

	if result == nil then
		-- UpdateAsync's callback returned nil (session-lock contention).
		return false, "SessionLocked"
	end

	_sessions[userId] = {
		data = result,
		sessionId = mySessionId,
		loaded = true,
		dirty = false,
	}

	return true, result
end

-- Returns the cached data table for a player, or nil if not loaded.
-- Callers should treat this as read/write access — mutate it in place,
-- then call PlayerDataService.MarkDirty(player) so the next save picks it up.
function PlayerDataService.Get(player)
	local session = _sessions[player.UserId]
	return session and session.data or nil
end

function PlayerDataService.MarkDirty(player)
	local session = _sessions[player.UserId]
	if session then
		session.dirty = true
	end
end

function PlayerDataService.AddCoins(player, amount)
	local data = PlayerDataService.Get(player)
	if data then
		data.Coins = (data.Coins or 0) + amount
		PlayerDataService.MarkDirty(player)
	end
end

-- Saves a player's current in-memory data via UpdateAsync, verifying our
-- session lock is still the one stored before writing.
function PlayerDataService.Save(player)
	local userId = player.UserId
	local session = _sessions[userId]
	if not session or not session.loaded then
		return false, "NoSessionLoaded"
	end
	if not session.dirty then
		return true -- nothing changed, skip the write
	end
	if session.sessionId == "StudioFallback" or session.sessionId == "Unsaved" or not playerDataStore then
		-- No real DataStore session to write back to; see PlayerDataService.Init.
		session.dirty = false
		return true
	end

	local key = "Player_" .. userId
	local snapshot = session.data

	local ok, result = withRetry(function()
		return playerDataStore:UpdateAsync(key, function(oldData)
			-- If someone else's session has since taken the lock, don't
			-- overwrite their newer data with our stale copy.
			if oldData
				and oldData.SessionId
				and oldData.SessionId ~= session.sessionId
			then
				return nil
			end

			snapshot.SessionId = session.sessionId
			snapshot.SessionServerJobId = game.JobId
			snapshot.SessionStartedAt = oldData and oldData.SessionStartedAt or os.time()
			return snapshot
		end)
	end)

	if not ok then
		warn(("PlayerDataService.Save failed for %s: %s"):format(player.Name, tostring(result)))
		return false, "DataStoreError"
	end

	if result == nil then
		warn(("PlayerDataService.Save: session lock lost for %s, save skipped"):format(player.Name))
		return false, "SessionLockLost"
	end

	session.dirty = false
	return true
end

function PlayerDataService.Release(player)
	local userId = player.UserId
	local session = _sessions[userId]
	if session then
		PlayerDataService.Save(player)
	end
	_sessions[userId] = nil
end

-- Called once from Bootstrap to wire up lifecycle hooks.
function PlayerDataService.Init()
	local function onPlayerAdded(player)
		local ok, reasonOrData = PlayerDataService.Load(player)
		if not ok then
			if not playerDataStore and not RunService:IsStudio() then
				-- No DataStore at all on this server: play unsaved rather than kick everyone.
				_sessions[player.UserId] = { data = defaultData(), sessionId = "Unsaved", loaded = true, dirty = false }
			elseif RunService:IsStudio() then
				-- DataStoreService is disabled by default in Studio (Game
				-- Settings > Security > "Enable Studio Access to API
				-- Services"), so PlayerDataService.Load fails here on every
				-- playtest until that's turned on. Kicking the player in
				-- that case makes the whole game untestable in Studio, so
				-- fall back to unsaved in-memory data instead — nothing
				-- persists, but the session is fully playable.
				warn(("PlayerDataService: DataStore unavailable in Studio for %s (%s) — using unsaved in-memory data. Enable 'Studio Access to API Services' in Game Settings > Security to test real persistence."):format(
					player.Name, tostring(reasonOrData)))
				_sessions[player.UserId] = {
					data = defaultData(),
					sessionId = "StudioFallback",
					loaded = true,
					dirty = false,
				}
			else
				warn(("Could not load data for %s: %s — kicking to avoid unsynced play"):format(
					player.Name, tostring(reasonOrData)))
				player:Kick("There was a problem loading your save data. Please rejoin in a moment.")
			end
		end
	end
	Players.PlayerAdded:Connect(onPlayerAdded)

	-- Clients only ever get a read-only summary of their own save, never the
	-- raw table (session ids, server job ids, purchase records stay server-side).
	Net.OnInvoke("GetPlayerData", function(player)
		local data = PlayerDataService.Get(player)
		if not data then
			return { success = false, error = "NotLoaded" }
		end
		local stats = data.Statistics or {}
		return { success = true, playerData = {
			Coins = data.Coins or 0,
			Statistics = { MatchesPlayed = stats.MatchesPlayed or 0, Victories = stats.Victories or 0, HighestWave = stats.HighestWave or 0 },
		} }
	end)
	-- Loadouts aren't part of this build; answer instead of leaving callers hanging.
	Net.OnInvoke("RequestSetLoadout", function()
		return { success = false, error = "NotAvailable" }
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		PlayerDataService.Release(player)
	end)

	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			PlayerDataService.Save(player)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for _, player in ipairs(Players:GetPlayers()) do
				PlayerDataService.Save(player)
			end
		end
	end)
end

return PlayerDataService
