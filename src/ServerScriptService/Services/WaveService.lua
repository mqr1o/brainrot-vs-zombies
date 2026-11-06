--[[
	WaveService.lua
	Location in Studio: ServerScriptService > Services > WaveService (ModuleScript)

	Owns every enemy currently on the board: spawning a wave's composition,
	moving enemies down their lane each tick, applying status effects,
	crediting kill rewards, the Brute's smash-a-defender ability, and
	damaging the base when an enemy gets through. CombatService calls into
	WaveService.DamageEnemy when a unit lands a hit; nothing else is allowed
	to mutate an enemy directly.
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GridConfig = require(ReplicatedStorage.Shared.GridConfig)
local EnemyDefinitions = require(ReplicatedStorage.Shared.EnemyDefinitions)
local MatchConfig = require(ReplicatedStorage.Shared.MatchConfig)
local Net = require(ReplicatedStorage.Modules.Net)
local MapBuilder = require(ServerScriptService.Services.MapBuilder)
local EconomyService = require(ServerScriptService.Services.EconomyService)
local PlacementService = require(ServerScriptService.Services.PlacementService)

local RoundState = require(ServerScriptService.Services.RoundState)
local ModelFactory = require(ServerScriptService.Services.ModelFactory)
local WaveService = {}

-- [enemyId] = { Id, Def, Health, MaxHealth, Lane, X, StatusEffects,
--               Instance, LastSmash }
local _enemies = {}
local _nextEnemyId = 0
local _spawningActive = false

local _onEnemyReachedBase -- callback set by MatchService: function(damage)

function WaveService.SetBaseDamageCallback(fn)
	_onEnemyReachedBase = fn
end

-- Zombie AI on/off switch: while disabled, enemies stop moving/attacking
-- entirely and RunWave pauses spawning new ones (existing units can still
-- shoot frozen enemies — this is a "pause the assault" switch, not a
-- combat pause). Toggled by the player via RequestToggleZombies.
local _zombiesEnabled = true

function WaveService.SetZombiesEnabled(enabled)
	_zombiesEnabled = enabled
end

function WaveService.AreZombiesEnabled()
	return _zombiesEnabled
end

-- Lawnmowers: one per lane, parked just short of the base wall. The first
-- enemy to reach one instantly wipes every enemy currently in that lane,
-- then the mower is spent for the rest of the match — the lane's last
-- line of defense, not a repeatable one.
local MOWER_X = GridConfig.ColumnToX(1)
local _lawnmowerArmed = {} -- [lane] = boolean
local _lawnmowerInstances = {} -- [lane] = Part

local function mowerPart(model, name, size, offset, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CFrame = offset
	p.Parent = model
	return p
end

local function mowerHome(lane)
	return CFrame.new(MOWER_X, 0, GridConfig.LaneToZ(lane))
end

local function buildLawnmowers()
	local board = MapBuilder.GetBoard()
	if not board then
		return
	end
	local red, cream, tire = Color3.fromRGB(214, 74, 58), Color3.fromRGB(246, 232, 196), Color3.fromRGB(38, 40, 42)
	for lane = 1, GridConfig.Lanes do
		local mower = Instance.new("Model")
		mower.Name = "Lawnmower_L" .. lane
		local deck = mowerPart(mower, "Deck", Vector3.new(4.4, 1.6, 4.6), CFrame.new(0, 1.6, 0), red, Enum.Material.Metal)
		mowerPart(mower, "Hood", Vector3.new(2.6, 1.1, 3.4), CFrame.new(0.4, 2.8, 0), cream, Enum.Material.SmoothPlastic)
		mowerPart(mower, "Engine", Vector3.new(1.4, 1.4, 1.4), CFrame.new(-0.4, 3.4, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(70, 74, 78), Enum.Material.Metal, Enum.PartType.Cylinder)
		for _, z in ipairs({ -2.1, 2.1 }) do
			for _, x in ipairs({ -1.5, 1.5 }) do
				mowerPart(mower, "Wheel", Vector3.new(0.8, 1.7, 1.7), CFrame.new(x, 0.85, z) * CFrame.Angles(0, math.pi / 2, 0), tire, Enum.Material.Rubber, Enum.PartType.Cylinder)
			end
			mowerPart(mower, "Handle", Vector3.new(4.6, 0.35, 0.35), CFrame.new(-2.2, 3.3, z * 0.8) * CFrame.Angles(0, 0, -0.55), cream, Enum.Material.Metal)
		end
		mowerPart(mower, "HandleBar", Vector3.new(0.35, 0.35, 4.8), CFrame.new(-4.2, 4.6, 0), cream, Enum.Material.Metal)
		mower.PrimaryPart = deck
		mower:PivotTo(mowerHome(lane))
		mower.Parent = board
		_lawnmowerInstances[lane] = mower
		_lawnmowerArmed[lane] = true
	end
end

local function paintMower(mower, spent)
	for _, p in ipairs(mower:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Transparency = spent and 0.75 or 0
		end
	end
end

local function resetLawnmowers()
	for lane = 1, GridConfig.Lanes do
		_lawnmowerArmed[lane] = true
		local mower = _lawnmowerInstances[lane]
		if mower then
			mower:PivotTo(mowerHome(lane))
			paintMower(mower, false)
		end
	end
end

local function attachEnemyHealthGui(part, displayName)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(78, 30)
	gui.StudsOffset = Vector3.new(0, 6.5, 0)
	gui.AlwaysOnTop = true
	gui.Parent = part

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 0, 16)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextScaled = true
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.4
	nameLabel.Text = displayName
	nameLabel.Parent = gui

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, 0, 0, 7)
	barBg.Position = UDim2.new(0, 0, 0, 20)
	barBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	barBg.BorderSizePixel = 0
	barBg.Parent = gui

	local barFill = Instance.new("Frame")
	barFill.Name = "HealthFill"
	barFill.Size = UDim2.new(1, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(220, 70, 70)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
end

local function buildEnemyVisual(def, lane)
 local board = MapBuilder.GetBoard()
 local model = ModelFactory.Create(def, "Enemies", CFrame.new(GridConfig.SpawnX, 2.2, GridConfig.LaneToZ(lane)))
 attachEnemyHealthGui(model.PrimaryPart, def.Name)
 model.Parent = board and board.Enemies
 return model
end

local function updateHealthBar(enemy)
	local model = enemy.Instance
	if not model or not model:FindFirstChild("Body") then
		return
	end
	local gui = model.Body:FindFirstChildOfClass("BillboardGui")
	local fill = gui and gui:FindFirstChild("HealthFill", true)
	if fill then
		fill.Size = UDim2.new(math.clamp(enemy.Health / enemy.MaxHealth, 0, 1), 0, 1, 0)
	end
end

function WaveService.SpawnEnemy(enemyDefId, lane)
	local def = EnemyDefinitions.ById[enemyDefId]
	if not def or type(lane) ~= "number" or lane % 1 ~= 0 or lane < 1 or lane > GridConfig.Lanes then
		return
	end
	_nextEnemyId += 1
	local id = _nextEnemyId
	local enemy = {
		Id = id,
		Def = def,
		Health = def.Health,
		MaxHealth = def.Health,
		Lane = lane,
		X = GridConfig.SpawnX,
		StatusEffects = {},
		LastSmash = 0,
	}
	enemy.Instance = buildEnemyVisual(def, lane)
	_enemies[id] = enemy
	return id
end

function WaveService.GetEnemiesInLane(lane)
	local result = {}
	for _, enemy in pairs(_enemies) do
		if enemy.Lane == lane then
			table.insert(result, enemy)
		end
	end
	return result
end

function WaveService.GetEnemyCount()
	local count = 0
	for _ in pairs(_enemies) do
		count += 1
	end
	return count
end

local function removeEnemy(id, effect)
	local enemy = _enemies[id]
	if not enemy then
		return
	end
	if effect and enemy.Instance and enemy.Instance.PrimaryPart then
		Net.FireAllClients("Vfx", { Kind = effect, To = enemy.Instance.PrimaryPart.Position, Color = enemy.Def.Color })
	end
	if enemy.Instance then
		enemy.Instance:Destroy()
	end
	_enemies[id] = nil
end

-- Instantly wipes every enemy in `lane` and spends that lane's mower.
-- No kill reward — this is an emergency save, not a combat kill.
local function triggerLawnmower(lane)
	if not _lawnmowerArmed[lane] then
		return
	end
	_lawnmowerArmed[lane] = false

	local mower = _lawnmowerInstances[lane]
	if mower then
		local home = mowerHome(lane)
		local travel = GridConfig.SpawnX + 12 - home.Position.X
		local progress = Instance.new("NumberValue")
		progress.Changed:Connect(function(t)
			if mower.Parent then
				mower:PivotTo(home + Vector3.new(travel * t, 0, 0))
			end
		end)
		local drive = TweenService:Create(progress, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = 1 })
		drive.Completed:Connect(function()
			progress:Destroy()
			if not _lawnmowerArmed[lane] then
				mower:PivotTo(home)
				paintMower(mower, true)
			end
		end)
		drive:Play()
		Net.FireAllClients("Vfx", { Kind = "Mower", To = home.Position, Lane = lane })
	end

	for _, enemy in ipairs(WaveService.GetEnemiesInLane(lane)) do
		removeEnemy(enemy.Id, "Death")
	end
end

-- Called by CombatService when a unit's attack lands.
function WaveService.DamageEnemy(id, amount, creditPlayer, statusEffect)
	local enemy = _enemies[id]
	if not enemy then
		return
	end
	enemy.Health -= amount
	if statusEffect and math.random() <= (statusEffect.Chance or 1) then
		enemy.StatusEffects[statusEffect.Type] = {
			Remaining = statusEffect.Duration,
			Power = statusEffect.Power,
			TickTimer = 1,
		}
	end
	if enemy.Health <= 0 then
		if creditPlayer then
			EconomyService.Add(creditPlayer, enemy.Def.Reward)
		end
		removeEnemy(id, "Death")
	else
		updateHealthBar(enemy)
	end
end

local function processStatusEffects(enemy, dt)
	local speedMult = 1
	for effectType, effect in pairs(enemy.StatusEffects) do
		effect.Remaining -= dt
		if effectType == "Slow" then
			speedMult = math.min(speedMult, effect.Power)
		elseif effectType == "Burn" then
			effect.TickTimer -= dt
			if effect.TickTimer <= 0 then
				effect.TickTimer += 1
				enemy.Health -= effect.Power
				updateHealthBar(enemy)
			end
		end
		if effect.Remaining <= 0 then
			enemy.StatusEffects[effectType] = nil
		end
	end
	return speedMult
end

local function trySmash(enemy, now)
	local def = enemy.Def
	if not def.SmashDamage then
		return
	end
	if now - enemy.LastSmash < def.SmashInterval then
		return
	end
	local candidates = PlacementService.GetUnitsInLane(enemy.Lane)
	for _, unit in ipairs(candidates) do
		local unitX = GridConfig.ColumnToX(unit.Column)
		if unitX <= enemy.X and (enemy.X - unitX) <= def.SmashRange then
			enemy.LastSmash = now
			PlacementService.DamageUnit(unit.TileId, def.SmashDamage)
			break
		end
	end
end

function WaveService.Init()
	buildLawnmowers()

	Net.OnEvent("RequestToggleZombies", function(_player, payload)
 if not RunService:IsStudio() or RoundState.Mode == "Versus" then return end
		local enabled = not _zombiesEnabled
		if type(payload) == "table" and type(payload.enabled) == "boolean" then
			enabled = payload.enabled
		end
		WaveService.SetZombiesEnabled(enabled)
		Net.FireAllClients("ZombiesToggled", { enabled = enabled })
	end)

	RunService.Heartbeat:Connect(function(dt)
		if not _zombiesEnabled then
			return
		end

		local now = os.clock()
		for id, enemy in pairs(_enemies) do
			if enemy.Health <= 0 then
				removeEnemy(id)
				continue
			end

			local speedMult = processStatusEffects(enemy, dt)
			if enemy.Health <= 0 then
				removeEnemy(id, "Death")
				continue
			end

   local blocker
   for _, unit in ipairs(PlacementService.GetUnitsInLane(enemy.Lane)) do
    local x = GridConfig.ColumnToX(unit.Column)
    if enemy.X >= x - 1 and enemy.X - x <= 5 then blocker = unit; break end
   end
   if blocker then
    enemy.LastBite = enemy.LastBite or 0
    if now - enemy.LastBite >= 1 then
     enemy.LastBite = now
     PlacementService.DamageUnit(blocker.TileId, enemy.Def.Damage)
    end
   else
    enemy.X -= enemy.Def.Speed * speedMult * dt
   end
			if enemy.Instance and enemy.Instance.PrimaryPart then
				-- A small waddle while walking, a lean-in while chewing on a defender.
				local phase = now * (3 + enemy.Def.Speed * 0.6) + id
				local bob = blocker and 0 or math.abs(math.sin(phase)) * 0.35
				local sway = blocker and math.sin(now * 9 + id) * 0.12 or math.sin(phase) * 0.09
				enemy.Instance:PivotTo(CFrame.new(enemy.X, 2.2 + bob, GridConfig.LaneToZ(enemy.Lane)) * CFrame.Angles(sway, 0, blocker and 0.12 or 0))
			end

			trySmash(enemy, now)

			if enemy.X <= MOWER_X and _lawnmowerArmed[enemy.Lane] then
				triggerLawnmower(enemy.Lane)
			elseif enemy.X <= GridConfig.BaseX then
				if _onEnemyReachedBase then
					_onEnemyReachedBase(enemy.Def.Damage)
				end
				removeEnemy(id, "BaseHit")
			end
		end
	end)
end

-- Weighted-random pick of an enemy def valid for the given wave number.
local function pickEnemyDef(wave)
	local pool = {}
	local totalWeight = 0
	for _, def in ipairs(EnemyDefinitions.List) do
		if wave >= def.MinWave then
			table.insert(pool, def)
			totalWeight += def.Weight
		end
	end
	local roll = math.random() * totalWeight
	local cursor = 0
	for _, def in ipairs(pool) do
		cursor += def.Weight
		if roll <= cursor then
			return def
		end
	end
	return pool[#pool]
end

-- Spawns a full wave's worth of enemies over time, then waits for the
-- board to clear. Yields (via task.wait) until the wave is fully resolved.
function WaveService.RunWave(waveNumber)
 local generation = RoundState.Generation
 local function cancelled() return not RoundState.Active or RoundState.Generation ~= generation end
	_spawningActive = true
	local spawnCount = 4 + waveNumber * 2
	local interval = math.max(0.35, MatchConfig.SpawnIntervalBase - waveNumber * 0.04)

	Net.FireAllClients("WaveStarted", { Wave = waveNumber, EnemyCount = spawnCount })

	for _ = 1, spawnCount do
		if cancelled() then return end
		while not _zombiesEnabled do
   if cancelled() then return end
			task.wait(0.5)
		end
		local def = pickEnemyDef(waveNumber)
		local groupSize = def.SpawnGroupSize or 1
		local lane = math.random(1, GridConfig.Lanes)
		for _ = 1, groupSize do
			WaveService.SpawnEnemy(def.Id, lane)
		end
		task.wait(interval)
	end

	_spawningActive = false

	while WaveService.GetEnemyCount() > 0 and not cancelled() do
		task.wait(0.5)
	end
end

function WaveService.ClearBoard()
 _zombiesEnabled = true
	for id in pairs(_enemies) do
		removeEnemy(id)
	end
	resetLawnmowers()
end

return WaveService
