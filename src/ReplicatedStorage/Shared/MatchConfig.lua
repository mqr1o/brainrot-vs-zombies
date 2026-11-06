--[[
	MatchConfig.lua
	Location in Studio: ReplicatedStorage > Shared > MatchConfig (ModuleScript)

	Tunable constants for the shared co-op match loop: wave count, base
	health, pacing, and Aura/Coin economy numbers. Change balance here, not
	scattered through MatchService/EconomyService/WaveService.
]]

local MatchConfig = {}

MatchConfig.TotalWaves = 10
MatchConfig.StartingBaseHealth = 500
MatchConfig.InterWaveDelay = 12 -- seconds of buy-phase between waves
MatchConfig.PostMatchDelay = 10 -- seconds the result banner stays up before reset
MatchConfig.StartingAura = 150
MatchConfig.AuraRegenPerSecond = 2
MatchConfig.SpawnIntervalBase = 1.1 -- seconds between individual enemy spawns within a wave
MatchConfig.CoinsOnVictory = 150
MatchConfig.CoinsOnDefeatPerWaveSurvived = 8

return MatchConfig
