--[[
	PlacementService.lua
	Location in Studio: ServerScriptService > Services > PlacementService (ModuleScript)

	Owns the grid: which tile has which unit on it. Server-authoritative —
	CombatService and WaveService read this table to know what can shoot or
	get smashed, but only this module ever creates/removes a placed unit or
	flips a tile's Occupied attribute. Wires RequestPlaceUnit /
	RequestSellUnit / RequestUpgradeUnit.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GridConfig = require(ReplicatedStorage.Shared.GridConfig)
local UnitDefinitions = require(ReplicatedStorage.Shared.UnitDefinitions)
local Net = require(ReplicatedStorage.Modules.Net)
local AntiExploitService = require(ServerScriptService.Services.AntiExploitService)
local EconomyService = require(ServerScriptService.Services.EconomyService)
local MapBuilder = require(ServerScriptService.Services.MapBuilder)

local RoundState = require(ServerScriptService.Services.RoundState)
local ModelFactory = require(ServerScriptService.Services.ModelFactory)
local PlacementService = {}
local cooldowns = {}

-- [tileId] = { Def, Level, Health, MaxHealth, Damage, OwnerUserId,
--              LastAttack, Lane, Column, TileId, Instance }
local _units = {}

function PlacementService.GetUnit(tileId)
	return _units[tileId]
end

function PlacementService.GetAllUnits()
	return _units
end

function PlacementService.GetUnitsInLane(lane)
	local result = {}
	for _, unit in pairs(_units) do
		if unit.Lane == lane then
			table.insert(result, unit)
		end
	end
	return result
end

local function findTilePart(tileId)
	local board = MapBuilder.GetBoard()
	if not board then
		return nil
	end
	return board.Tiles:FindFirstChild(tileId)
end

local function attachHealthGui(part, displayName)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Info"
	gui.Size = UDim2.fromOffset(140, 44)
	gui.StudsOffset = Vector3.new(0, 4.2, 0)
	gui.AlwaysOnTop = true
	gui.Parent = part

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 0, 18)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextScaled = true
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextStrokeTransparency = 0.4
	nameLabel.Text = displayName
	nameLabel.Parent = gui

	local barBg = Instance.new("Frame")
	barBg.Name = "HealthBg"
	barBg.Size = UDim2.new(1, 0, 0, 10)
	barBg.Position = UDim2.new(0, 0, 0, 22)
	barBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	barBg.BorderSizePixel = 0
	barBg.Parent = gui

	local barFill = Instance.new("Frame")
	barFill.Name = "HealthFill"
	barFill.Size = UDim2.new(1, 0, 1, 0)
	barFill.BackgroundColor3 = Color3.fromRGB(80, 220, 90)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
end

local function buildUnitVisual(tileId, def, tilePart)
 local model = ModelFactory.Create(def, "Defenders", CFrame.new(tilePart.Position.X, 2.2, tilePart.Position.Z))
 model.Name = tileId .. "_" .. def.Id
 model:SetAttribute("TileId", tileId)
 attachHealthGui(model.PrimaryPart, def.Name)
 model.Parent = tilePart.Parent.Parent.Units
 return model
end

local function updateHealthBar(unit)
	local model = unit.Instance
	if not model or not model:FindFirstChild("Body") then
		return
	end
	local info = model.Body:FindFirstChild("Info")
	local fill = info and info:FindFirstChild("HealthFill", true)
	if fill then
		fill.Size = UDim2.new(math.clamp(unit.Health / unit.MaxHealth, 0, 1), 0, 1, 0)
	end
end

local function place(player, tileId, unitId)
 if not RoundState.IsDefender(player) then return false, "Join a round as a defender first." end
	local okTile, tileErr = AntiExploitService.ValidateTileId(tileId)
	if not okTile then
		return false, tileErr
	end
	local okUnit, unitErr = AntiExploitService.ValidateUnitId(unitId)
	if not okUnit then
		return false, unitErr
	end
	if _units[tileId] then
		return false, "TileOccupied"
	end

	local def = UnitDefinitions.ById[unitId]
 cooldowns[player.UserId] = cooldowns[player.UserId] or {}
 local last = cooldowns[player.UserId][unitId]
 if last and os.clock() - last < (def.Cooldown or 0) then return false, "This defender is recharging." end
 if not EconomyService.CanAfford(player, def.Cost) then
		return false, "InsufficientAura"
	end

	local tilePart = findTilePart(tileId)
	if not tilePart then
		return false, "TileNotFound"
	end

	if not EconomyService.Spend(player, def.Cost) then
		return false, "InsufficientAura"
	end

	local lane, column = GridConfig.ParseTileId(tileId)
	local stats = UnitDefinitions.GetScaledStats(unitId, 1)

	local unit = {
		Def = def,
		Level = 1,
		Health = stats.Health,
		MaxHealth = stats.Health,
		Damage = stats.Damage,
		OwnerUserId = player.UserId,
		LastAttack = 0,
		Lane = lane,
		Column = column,
		TileId = tileId,
	}
	unit.Instance = buildUnitVisual(tileId, def, tilePart)
	_units[tileId] = unit
 cooldowns[player.UserId][unitId] = os.clock()
	tilePart:SetAttribute("Occupied", true)

	Net.FireAllClients("UnitPlaced", {
		TileId = tileId,
		UnitId = unitId,
		Level = 1,
		OwnerUserId = player.UserId,
		Removed = false,
	})

	return true
end

-- Called by CombatService/WaveService when a unit's health hits 0 (e.g. the
-- Brute's smash ability), and internally by sell().
function PlacementService.DestroyUnit(tileId)
	local unit = _units[tileId]
	if not unit then
		return
	end
	if unit.Instance then
		unit.Instance:Destroy()
	end
	_units[tileId] = nil
	local tilePart = findTilePart(tileId)
	if tilePart then
		tilePart:SetAttribute("Occupied", false)
	end
	Net.FireAllClients("UnitPlaced", { TileId = tileId, Removed = true })
end

function PlacementService.DamageUnit(tileId, amount)
	local unit = _units[tileId]
	if not unit then
		return
	end
	unit.Health -= amount
	if unit.Health <= 0 then
		PlacementService.DestroyUnit(tileId)
	else
		updateHealthBar(unit)
	end
end

local function sell(player, tileId)
 if not RoundState.IsDefender(player) or type(tileId) ~= "string" then return end
	local unit = _units[tileId]
	if not unit then
		return
	end
	if unit.OwnerUserId ~= player.UserId then
		return
	end
	local refund = math.floor(unit.Def.Cost * 0.5)
	EconomyService.Add(player, refund)
	PlacementService.DestroyUnit(tileId)
end

function PlacementService.ClearBoard()
 cooldowns = {}
	for tileId in pairs(_units) do
		PlacementService.DestroyUnit(tileId)
	end
end

local function upgrade(player, tileId)
 if not RoundState.IsDefender(player) or type(tileId) ~= "string" then return { success = false, error = "NotInMatch" } end
	-- The RequestUpgradeUnit payload addresses the placed unit by TileId,
	-- same as every other placement remote — there's no separate per-unit
	-- instance id in this system, a board only ever has one unit per tile.
	local unit = _units[tileId]
	if not unit then
		return { success = false, error = "NoUnitOnTile" }
	end
	if unit.OwnerUserId ~= player.UserId then
		return { success = false, error = "NotOwner" }
	end
	local cost = UnitDefinitions.GetUpgradeCost(unit.Def.Id, unit.Level)
	if not cost then
		return { success = false, error = "MaxLevel" }
	end
	if not EconomyService.Spend(player, cost) then
		return { success = false, error = "InsufficientAura" }
	end

	unit.Level += 1
	local stats = UnitDefinitions.GetScaledStats(unit.Def.Id, unit.Level)
	local healthGain = stats.Health - unit.MaxHealth
	unit.MaxHealth = stats.Health
	unit.Health = math.min(unit.MaxHealth, unit.Health + healthGain)
	unit.Damage = stats.Damage
	updateHealthBar(unit)

	return { success = true, newLevel = unit.Level }
end

function PlacementService.Init()
	Net.OnEvent("RequestPlaceUnit", function(player, payload)
		if type(payload) ~= "table" then
			return
		end
  local ok, err = place(player, payload.tileId, payload.unitId)
  Net.FireClient("ActionFeedback", player, { Success = ok, Message = err, UnitId = payload.unitId, Cooldown = ok and (UnitDefinitions.ById[payload.unitId].Cooldown or 0) or nil })
	end)

	Net.OnEvent("RequestSellUnit", function(player, payload)
		if type(payload) ~= "table" then
			return
		end
		sell(player, payload.tileId)
	end)

	Net.OnInvoke("RequestUpgradeUnit", function(player, payload)
		if type(payload) ~= "table" then
			return { success = false, error = "BadPayload" }
		end
		return upgrade(player, payload.tileId)
	end)
end

return PlacementService
