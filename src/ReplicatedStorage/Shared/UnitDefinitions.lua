--[[
	UnitDefinitions.lua
	Location in Studio: ReplicatedStorage > Shared > UnitDefinitions (ModuleScript)

	Data-only table describing every placeable Brainrot defender. Original
	stats/names/abilities, not derived from any third-party game. These are
	placeholder names/colors per the design brief; swap in real
	models/animations later without touching any gameplay code that reads
	this table.

	Range is in columns (tiles) ahead of the unit, in the same lane, that it
	can hit. Targeting picks among valid targets in range:
	  "First"     - the enemy furthest along toward the base
	  "Strongest" - the enemy with the highest current health
	  "All"       - hits every enemy in range at once (AoE)
]]

local UnitDefinitions = {}

UnitDefinitions.List = {
	{
		Id = "TungWarrior",
		Name = "Tung Warrior",
		Rarity = "Common",
		Cost = 50,
		Cooldown = 6, -- seconds before this card can be placed again
		Health = 320,
		Damage = 14,
		AttackSpeed = 1.0,
		Range = 1,
		Targeting = "First",
		Color = Color3.fromRGB(120, 170, 90),
		Description = "Sturdy frontline brawler. Cheap, tanky, punches whatever's closest.",
	},
	{
		Id = "TralalaShark",
		Name = "Tralala Shark",
		Rarity = "Common",
		Cost = 75,
		Cooldown = 8, -- seconds before this card can be placed again
		Health = 130,
		Damage = 18,
		AttackSpeed = 1.1,
		Range = 3,
		Targeting = "First",
		Color = Color3.fromRGB(90, 150, 200),
		Description = "Mid-range biter that snaps at the lead enemy in its lane.",
	},
	{
		Id = "BananaGangster",
		Name = "Banana Gangster",
		Rarity = "Common",
		Cost = 60,
		Cooldown = 7, -- seconds before this card can be placed again
		Health = 95,
		Damage = 7,
		AttackSpeed = 0.45,
		Range = 2,
		Targeting = "First",
		Color = Color3.fromRGB(240, 220, 60),
		Description = "Rapid-fire chip damage. Weak alone, dangerous in numbers.",
	},
	{
		Id = "CappuccinoBallerina",
		Name = "Cappuccino Ballerina",
		Rarity = "Rare",
		Cost = 125,
		Cooldown = 14, -- seconds before this card can be placed again
		Health = 150,
		Damage = 11,
		AttackSpeed = 1.5,
		Range = 4,
		Targeting = "All",
		Ability = "LaneSpin",
		Color = Color3.fromRGB(200, 170, 140),
		Description = "Spins through her whole lane, hitting every enemy in range at once.",
	},
	{
		Id = "ScreamingTestSubject",
		Name = "Screaming Test Subject",
		Rarity = "Rare",
		Cost = 90,
		Cooldown = 10, -- seconds before this card can be placed again
		Health = 100,
		Damage = 5,
		AttackSpeed = 1.0,
		Range = 3,
		Targeting = "First",
		StatusEffect = { Type = "Slow", Chance = 1.0, Duration = 3, Power = 0.5 },
		Color = Color3.fromRGB(180, 90, 200),
		Description = "Its scream rattles enemies, slowing their approach.",
	},
	{
		Id = "EspressoNinja",
		Name = "Espresso Ninja",
		Rarity = "Rare",
		Cost = 110,
		Cooldown = 12, -- seconds before this card can be placed again
		Health = 75,
		Damage = 42,
		AttackSpeed = 1.7,
		Range = 2,
		Targeting = "Strongest",
		Color = Color3.fromRGB(80, 55, 40),
		Description = "Fragile but hits hard, focusing the toughest enemy in range.",
	},
	{
		Id = "CrocodileBomber",
		Name = "Crocodile Bomber",
		Rarity = "Epic",
		Cost = 100,
		Cooldown = 12, -- seconds before this card can be placed again
		Health = 170,
		Damage = 10,
		AttackSpeed = 1.3,
		Range = 2,
		Targeting = "First",
		StatusEffect = { Type = "Burn", Chance = 0.6, Duration = 4, Power = 5 },
		Color = Color3.fromRGB(70, 140, 70),
		Description = "Sets its target alight, dealing damage over time.",
	},
	{
		Id = "BombardinoBird",
		Name = "Bombardino Bird",
		Rarity = "Epic",
		Cost = 150,
		Cooldown = 18, -- seconds before this card can be placed again
		Health = 140,
		Damage = 30,
		AttackSpeed = 2.2,
		Range = 5,
		Targeting = "First",
		Ability = "Splash",
		Color = Color3.fromRGB(220, 90, 60),
		Description = "Lobs a bomb that splashes onto the enemy behind its target.",
	},
}

UnitDefinitions.ById = {}
for _, def in ipairs(UnitDefinitions.List) do
	UnitDefinitions.ById[def.Id] = def
end

-- Per-level stat multipliers (levels 1-3), and the Aura cost to upgrade
-- FROM a given level (index 1 = cost to go 1->2, index 2 = cost to go 2->3).
UnitDefinitions.MaxLevel = 3
UnitDefinitions.LevelStatMultiplier = { 1, 1.35, 1.8 }
UnitDefinitions.LevelUpgradeCostMultiplier = { 0.6, 1.0 }

function UnitDefinitions.GetScaledStats(unitId, level)
	local def = UnitDefinitions.ById[unitId]
	if not def then
		return nil
	end
	local mult = UnitDefinitions.LevelStatMultiplier[level] or 1
	return {
		Health = math.floor(def.Health * mult),
		Damage = math.floor(def.Damage * mult),
	}
end

function UnitDefinitions.GetUpgradeCost(unitId, currentLevel)
	local def = UnitDefinitions.ById[unitId]
	if not def then
		return nil
	end
	local mult = UnitDefinitions.LevelUpgradeCostMultiplier[currentLevel]
	if not mult then
		return nil -- already at max level
	end
	return math.floor(def.Cost * mult)
end

return UnitDefinitions
