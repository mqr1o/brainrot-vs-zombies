--[[
	GridConfig.lua
	Location in Studio: ReplicatedStorage > Shared > GridConfig (ModuleScript)

	Single source of truth for the lane-defense board layout: lane/column
	counts, world-space sizing, and the TileId string format every service
	and the client use to address a tile ("L{lane}C{column}").
]]

local GridConfig = {}

GridConfig.Lanes = 5
GridConfig.Columns = 8
GridConfig.TileSize = 14
GridConfig.TileGap = 2
GridConfig.CellSize = GridConfig.TileSize + GridConfig.TileGap

-- Columns 1 and Columns(last) are reserved as the base buffer / spawn
-- buffer; only columns in between are placeable.
GridConfig.MinPlaceableColumn = 2
GridConfig.MaxPlaceableColumn = GridConfig.Columns - 1

function GridConfig.ColumnToX(column)
	return (column - 0.5) * GridConfig.CellSize
end

function GridConfig.LaneToZ(lane)
	local totalWidth = GridConfig.Lanes * GridConfig.CellSize
	return (lane - 0.5) * GridConfig.CellSize - totalWidth / 2
end

-- X position of the base wall; enemies at or past this deal damage.
GridConfig.BaseX = 0

-- X position where enemies spawn (just past the last column).
GridConfig.SpawnX = GridConfig.Columns * GridConfig.CellSize

function GridConfig.IsPlaceable(column)
	return column ~= nil and column >= GridConfig.MinPlaceableColumn and column <= GridConfig.MaxPlaceableColumn
end

function GridConfig.TileId(lane, column)
	return string.format("L%dC%d", lane, column)
end

function GridConfig.ParseTileId(tileId)
	local lane, column = tileId:match("^L(%d+)C(%d+)$")
	if not lane then
		return nil
	end
	return tonumber(lane), tonumber(column)
end

return GridConfig
