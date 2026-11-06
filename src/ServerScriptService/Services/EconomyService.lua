--[[
	EconomyService.lua
	Location in Studio: ServerScriptService > Services > EconomyService (ModuleScript)

	Owns the in-match Aura resource (distinct from the persistent meta
	Aura field in PlayerDataService — that one is a collection/prestige
	stat, this one is the spendable per-match currency). Every player gets
	their own balance for the current match: starting amount, passive
	regen (driven by MatchService.Tick), spend/refund, and kill rewards.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MatchConfig = require(ReplicatedStorage.Shared.MatchConfig)
local Net = require(ReplicatedStorage.Modules.Net)

local EconomyService = {}

-- [userId] = currentAura
local _aura = {}

local function push(player)
	if player and player.Parent then
		Net.FireClient("AuraUpdated", player, { currentAura = _aura[player.UserId] or 0 })
	end
end

function EconomyService.Set(player, amount)
 _aura[player.UserId] = math.max(0, amount)
 push(player)
end

function EconomyService.ResetPlayer(player)
	_aura[player.UserId] = MatchConfig.StartingAura
	push(player)
end

function EconomyService.Get(player)
	return _aura[player.UserId] or 0
end

function EconomyService.CanAfford(player, amount)
	return (_aura[player.UserId] or 0) >= amount
end

-- Returns true if the spend succeeded (sufficient balance).
function EconomyService.Spend(player, amount)
	local current = _aura[player.UserId] or 0
	if current < amount then
		return false
	end
	_aura[player.UserId] = current - amount
	push(player)
	return true
end

function EconomyService.Add(player, amount)
	if not player or not player.Parent then
		return
	end
	_aura[player.UserId] = (_aura[player.UserId] or 0) + amount
	push(player)
end

function EconomyService.CleanupPlayer(player)
	_aura[player.UserId] = nil
end

-- Passive regen tick; MatchService calls this once per second while a
-- match is live so we don't spam AuraUpdated every Heartbeat.
function EconomyService.Tick(dt)
	for _, player in ipairs(Players:GetPlayers()) do
		if _aura[player.UserId] then
			EconomyService.Add(player, MatchConfig.AuraRegenPerSecond * dt)
		end
	end
end

function EconomyService.Init()
	Players.PlayerRemoving:Connect(EconomyService.CleanupPlayer)
end

return EconomyService
