--[[
	MapBuilder.lua
	Location in Studio: ServerScriptService > Services > MapBuilder (ModuleScript)

	Builds the lane-defense board geometry at server startup: baseplate,
	base wall, spawn edge, and one Part per placeable tile. Everything here
	is primitive-part placeholder geometry sized/positioned from GridConfig
	so it can be swapped for real map art later without touching any
	gameplay code — nothing outside this module creates board geometry.
]]

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GridConfig = require(ReplicatedStorage.Shared.GridConfig)

local MapBuilder = {}

local BOARD_NAME = "MainBoard"

function MapBuilder.Build()
	local boardsFolder = Workspace:FindFirstChild("Boards")
	if boardsFolder then
		local existingBoard = boardsFolder:FindFirstChild(BOARD_NAME)
		if existingBoard then
			return existingBoard
		end
	else
		boardsFolder = Instance.new("Folder")
		boardsFolder.Name = "Boards"
		boardsFolder.Parent = Workspace
	end

	local board = Instance.new("Model")
	board.Name = BOARD_NAME
	board.Parent = boardsFolder

	local totalWidth = GridConfig.Columns * GridConfig.CellSize
	local totalDepth = GridConfig.Lanes * GridConfig.CellSize

	local baseplate = Instance.new("Part")
	baseplate.Name = "Baseplate"
	baseplate.Anchored = true
	baseplate.Size = Vector3.new(totalWidth + 20, 1, totalDepth + 20)
	baseplate.CFrame = CFrame.new(totalWidth / 2, -0.5, 0)
	baseplate.Color = Color3.fromRGB(60, 100, 60)
	baseplate.Material = Enum.Material.Grass
	baseplate.TopSurface = Enum.SurfaceType.Smooth
	baseplate.Parent = board

	local baseWall = Instance.new("Part")
	baseWall.Name = "BaseWall"
	baseWall.Anchored = true
	baseWall.CanCollide = false
	baseWall.Size = Vector3.new(2, 12, totalDepth)
	baseWall.CFrame = CFrame.new(GridConfig.BaseX - 1, 6, 0)
	baseWall.Color = Color3.fromRGB(90, 60, 150)
	baseWall.Material = Enum.Material.Neon
	baseWall.Parent = board

	local spawnMarker = Instance.new("Part")
	spawnMarker.Name = "SpawnEdge"
	spawnMarker.Anchored = true
	spawnMarker.CanCollide = false
	spawnMarker.Transparency = 0.7
	spawnMarker.Size = Vector3.new(2, 0.2, totalDepth)
	spawnMarker.CFrame = CFrame.new(GridConfig.SpawnX, 0.2, 0)
	spawnMarker.Color = Color3.fromRGB(180, 40, 40)
	spawnMarker.Material = Enum.Material.Neon
	spawnMarker.Parent = board

	local tilesFolder = Instance.new("Folder")
	tilesFolder.Name = "Tiles"
	tilesFolder.Parent = board

	for lane = 1, GridConfig.Lanes do
		for column = GridConfig.MinPlaceableColumn, GridConfig.MaxPlaceableColumn do
			local tile = Instance.new("Part")
			tile.Name = GridConfig.TileId(lane, column)
			tile.Anchored = true
			tile.CanCollide = false
			tile.Size = Vector3.new(GridConfig.TileSize, 0.4, GridConfig.TileSize)
			tile.CFrame = CFrame.new(GridConfig.ColumnToX(column), 0.2, GridConfig.LaneToZ(lane))
			tile.Color = Color3.fromRGB(80, 130, 80)
			tile.Material = Enum.Material.SmoothPlastic
			tile:SetAttribute("Lane", lane)
			tile:SetAttribute("Column", column)
			tile:SetAttribute("Occupied", false)
			tile.Parent = tilesFolder
		end
	end

	local unitsFolder = Instance.new("Folder")
	unitsFolder.Name = "Units"
	unitsFolder.Parent = board

	local enemiesFolder = Instance.new("Folder")
	enemiesFolder.Name = "Enemies"
	enemiesFolder.Parent = board

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "MainSpawn"
	spawn.Anchored = true
	spawn.CanCollide = true
	spawn.Transparency = 1
	spawn.Size = Vector3.new(12, 1, totalDepth)
	spawn.CFrame = CFrame.new(GridConfig.BaseX - 10, 0.5, 0)
	spawn.Duration = 0
	spawn.Parent = board

	return board
end

function MapBuilder.GetBoard()
	local boards = Workspace:FindFirstChild("Boards")
	return boards and boards:FindFirstChild(BOARD_NAME)
end

return MapBuilder
