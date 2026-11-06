--[[
	CombatService.lua
	Location in Studio: ServerScriptService > Services > CombatService (ModuleScript)

	Runs the attack loop for every placed unit: once its cooldown is up,
	scan enemies in range in the same lane per the unit's Targeting rule,
	fire, and apply damage (+ status effect, + Ability splash/AoE) through
	WaveService. Units never mutate enemies directly — this is the only
	module that turns "unit is ready to attack" into enemy damage.
]]

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GridConfig = require(ReplicatedStorage.Shared.GridConfig)
local PlacementService = require(ServerScriptService.Services.PlacementService)
local WaveService = require(ServerScriptService.Services.WaveService)

local CombatService = {}

local function inRange(unit, enemy)
	local unitX = GridConfig.ColumnToX(unit.Column)
	local rangeStuds = unit.Def.Range * GridConfig.CellSize
	-- Enemy must be ahead of the unit (still approaching, hasn't passed it)
	-- and within range.
	return enemy.X >= unitX - 2 and (enemy.X - unitX) <= rangeStuds
end

local function pickTarget(unit, enemies)
	local best = nil
	for _, enemy in ipairs(enemies) do
		if inRange(unit, enemy) then
			if unit.Def.Targeting == "Strongest" then
				if not best or enemy.Health > best.Health then
					best = enemy
				end
			else -- "First": furthest along, i.e. lowest X
				if not best or enemy.X < best.X then
					best = enemy
				end
			end
		end
	end
	return best
end

local Net = require(ReplicatedStorage.Modules.Net)

-- Effects are drawn on clients; the server only reports the shot so no
-- throwaway Parts are replicated for every attack.
local function shotColor(unit)
	local effect = unit.Def.StatusEffect
	if effect and effect.Type == "Slow" then
		return Color3.fromRGB(150, 220, 255)
	elseif effect and effect.Type == "Burn" then
		return Color3.fromRGB(255, 150, 70)
	end
	return unit.Def.Color or Color3.fromRGB(255, 240, 150)
end

local function fireBeam(unit, originPos, targetPos, kind)
	Net.FireAllClients("Vfx", {
		Kind = kind or "Shot",
		From = originPos,
		To = targetPos,
		Color = shotColor(unit),
		Splash = unit.Def.Ability == "Splash",
	})
end

local function resolveOwner(unit)
	return Players:GetPlayerByUserId(unit.OwnerUserId)
end

local function attack(unit)
	local enemiesInLane = WaveService.GetEnemiesInLane(unit.Lane)
	if #enemiesInLane == 0 then
		return
	end

	local owner = resolveOwner(unit)
	local statusEffect = unit.Def.StatusEffect
	local hasOrigin = unit.Instance and unit.Instance.PrimaryPart

	if unit.Def.Targeting == "All" then
		-- LaneSpin-style: hit every enemy in range at once.
		local hitAny = false
		for _, enemy in ipairs(enemiesInLane) do
			if inRange(unit, enemy) then
				hitAny = true
				WaveService.DamageEnemy(enemy.Id, unit.Damage, owner, statusEffect)
			end
		end
		if hitAny and hasOrigin then
			local origin = unit.Instance.PrimaryPart.Position
			fireBeam(unit, origin, origin + Vector3.new(unit.Def.Range * GridConfig.CellSize, 0, 0), "Sweep")
		end
		return
	end

	local target = pickTarget(unit, enemiesInLane)
	if not target then
		return
	end

	local targetPos = target.Instance and target.Instance.PrimaryPart and target.Instance.PrimaryPart.Position

	WaveService.DamageEnemy(target.Id, unit.Damage, owner, statusEffect)

	if unit.Def.Ability == "Splash" then
		-- Also hits whichever enemy is immediately behind the primary target.
		local behind = nil
		for _, enemy in ipairs(enemiesInLane) do
			if enemy.Id ~= target.Id and enemy.X > target.X then
				if not behind or enemy.X < behind.X then
					behind = enemy
				end
			end
		end
		if behind then
			WaveService.DamageEnemy(behind.Id, math.floor(unit.Damage * 0.6), owner, statusEffect)
		end
	end

	if hasOrigin and targetPos then
		fireBeam(unit, unit.Instance.PrimaryPart.Position, targetPos)
	end
end

function CombatService.Init()
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for _, unit in pairs(PlacementService.GetAllUnits()) do
			if now - unit.LastAttack >= unit.Def.AttackSpeed then
				attack(unit)
				unit.LastAttack = now
			end
		end
	end)
end

return CombatService
