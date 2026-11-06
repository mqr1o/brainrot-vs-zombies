--[[
	Bootstrap.server.lua
	Location in Studio: ServerScriptService > Bootstrap > Bootstrap (Script, NOT a LocalScript)

	Single entry point for server startup. Requires and initializes services
	in dependency order. This is the only place service startup order is
	decided, so it's the one place to look when diagnosing boot issues.
]]

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Wraps a service's Init() so one broken service can't silently take the
-- rest of the boot sequence down with it (a plain, unguarded require+Init
-- chain means any error here stops every later require+Init from ever
-- running — that previously meant a bug in an earlier service could kill
-- MatchService.Init() and leave players stuck with 0 Aura forever, with no
-- visible symptom besides "the shop buttons do nothing").
local function safeInit(name, initFn)
	local ok, err = pcall(initFn)
	if not ok then
		warn(("[Bootstrap] %s failed to initialize: %s"):format(name, tostring(err)))
	end
end

-- Ensure remotes exist before any service tries to connect to them. If
-- this fails, nothing else can work either, so let it error loudly.
local RemoteDefinitions = require(ReplicatedStorage.Shared.RemoteDefinitions)
RemoteDefinitions.Get()

-- Board geometry must exist before any service that places things on it.
-- Same reasoning: fail loudly, everything downstream needs this.
local MapBuilder = require(ServerScriptService.Services.MapBuilder)
MapBuilder.Build()
require(ServerScriptService.Services.EnvironmentBuilder).Build()

-- PlayerDataService has no dependencies on other services, and everything
-- else depends on it, so it initializes first.
local PlayerDataService = require(ServerScriptService.Services.PlayerDataService)
safeInit("PlayerDataService", PlayerDataService.Init)

-- In-match Aura economy, before anything that spends it.
local EconomyService = require(ServerScriptService.Services.EconomyService)
safeInit("EconomyService", EconomyService.Init)

-- Aura/Coin pickup orbs; independent of match state.
local PickupService = require(ServerScriptService.Services.PickupService)
safeInit("PickupService", PickupService.Init)

-- Placement before combat/waves, since both read the unit grid it owns.
local PlacementService = require(ServerScriptService.Services.PlacementService)
safeInit("PlacementService", PlacementService.Init)

local WaveService = require(ServerScriptService.Services.WaveService)
safeInit("WaveService", WaveService.Init)

local CombatService = require(ServerScriptService.Services.CombatService)
safeInit("CombatService", CombatService.Init)

local MonetizationService = require(ServerScriptService.Services.MonetizationService)
safeInit("MonetizationService", MonetizationService.Init)

-- MatchService ties everything above together and starts the match loop,
-- so it initializes last.
local MatchService = require(ServerScriptService.Services.MatchService)
safeInit("MatchService", MatchService.Init)

print("[Bootstrap] BvZ server initialized (Garden update v7 - lobby + versus + character art).")
