--[[
	PickupService.lua
	Location in Studio: ServerScriptService > Services > PickupService (ModuleScript)

	Spawns a collectible Aura/Coin orb somewhere on the board every few
	seconds. Any player whose character touches one collects it instantly:
	+100 Aura and +100 Coins, credited straight to that player. Runs on its
	own timer independent of match state or the Aura regen loop — a simple,
	always-on side income so there's always a way to earn resources.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GridConfig = require(ReplicatedStorage.Shared.GridConfig)
local MapBuilder = require(ServerScriptService.Services.MapBuilder)
local EconomyService = require(ServerScriptService.Services.EconomyService)
local PlayerDataService = require(ServerScriptService.Services.PlayerDataService)

local RoundState = require(ServerScriptService.Services.RoundState)
local PickupService = {}

local SPAWN_INTERVAL = 5
local AURA_REWARD = 25
local COINS_REWARD = 0
local ORB_LIFETIME = 20

local function randomBoardPosition()
	local lane = math.random(1, GridConfig.Lanes)
	local column = math.random(GridConfig.MinPlaceableColumn, GridConfig.MaxPlaceableColumn)
	return GridConfig.ColumnToX(column), GridConfig.LaneToZ(lane)
end

local function collect(player, orb)
	if not RoundState.IsDefender(player) or RoundState.Mode ~= "Coop" or orb:GetAttribute("Generation") ~= RoundState.Generation or orb:GetAttribute("Collected") then
		return
	end
	orb:SetAttribute("Collected", true)

	EconomyService.Add(player, AURA_REWARD)
	PlayerDataService.AddCoins(player, COINS_REWARD)

	orb:Destroy()
end

local function spawnOrb()
 if not RoundState.Active or RoundState.Mode ~= "Coop" then return end
	local board = MapBuilder.GetBoard()
	if not board then
		return
	end

	local x, z = randomBoardPosition()
	local baseY = 3

	local orb = Instance.new("Part")
	orb.Name = "AuraOrb"
 orb:SetAttribute("Generation", RoundState.Generation)
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(3, 3, 3)
	orb.Anchored = true
	orb.CanCollide = false
	orb.Material = Enum.Material.Neon
	orb.Color = Color3.fromRGB(255, 225, 60)
	orb.CFrame = CFrame.new(x, baseY, z)
	orb.Parent = board

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 230, 120)
	light.Range = 12
	light.Brightness = 2
	light.Parent = orb

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120, 24)
	gui.StudsOffset = Vector3.new(0, 2.4, 0)
	gui.AlwaysOnTop = true
	gui.Parent = orb

	local text = Instance.new("TextLabel")
	text.Size = UDim2.new(1, 0, 1, 0)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(255, 230, 100)
	text.TextStrokeTransparency = 0.3
	text.Text = "+25 Aura"
 local click = Instance.new("ClickDetector")
 click.MaxActivationDistance = 256
 click.Parent = orb
 click.MouseClick:Connect(function(player) collect(player, orb) end)
	text.Parent = gui

	orb.Touched:Connect(function(hit)
		local character = hit.Parent
		local player = character and Players:GetPlayerFromCharacter(character)
		if player then
			collect(player, orb)
		end
	end)

	-- Cosmetic bob/spin so it's easy to spot on the board.
	task.spawn(function()
		local t = 0
		while orb.Parent and not orb:GetAttribute("Collected") do
			t += RunService.Heartbeat:Wait()
			if orb.Parent then
				orb.CFrame = CFrame.new(x, baseY + math.sin(t * 2) * 0.6, z) * CFrame.Angles(0, t, 0)
			end
		end
	end)

	task.delay(ORB_LIFETIME, function()
		if orb.Parent and not orb:GetAttribute("Collected") then
			orb:SetAttribute("Collected", true)
			orb:Destroy()
		end
	end)
end

function PickupService.Init()
	task.spawn(function()
		while true do
			task.wait(SPAWN_INTERVAL)
			local ok, err = pcall(spawnOrb)
			if not ok then
				warn("[PickupService] spawnOrb failed: " .. tostring(err))
			end
		end
	end)
end

return PickupService
