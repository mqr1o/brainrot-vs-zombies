--[[
	EnemyDefinitions.lua
	Location in Studio: ReplicatedStorage > Shared > EnemyDefinitions (ModuleScript)

	Data-only table describing every enemy archetype. Original creatures,
	not derived from any third-party game.

	Speed is in studs/second. Reward is Aura granted (mid-match) to the
	player whose unit lands the killing blow. MinWave gates when an
	archetype starts appearing in WaveService's spawn pool. Brute also
	carries Smash* fields: periodically it swipes the nearest defender
	ahead of it in its lane for SmashDamage, handled in WaveService.
]]

local EnemyDefinitions = {}

EnemyDefinitions.List = {
	{
		Id = "Shambler",
		Name = "Shambler",
		Health = 80,
		Speed = 4,
		Damage = 8,
		Reward = 6,
		Color = Color3.fromRGB(140, 160, 110),
		Weight = 10,
		MinWave = 1,
	},
	{
		Id = "Sprinter",
		Name = "Sprinter",
		Health = 45,
		Speed = 8,
		Damage = 6,
		Reward = 6,
		Color = Color3.fromRGB(200, 120, 90),
		Weight = 6,
		MinWave = 2,
	},
	{
		Id = "Brute",
		Name = "Brute",
		Health = 260,
		Speed = 2.5,
		Damage = 20,
		Reward = 14,
		Color = Color3.fromRGB(90, 70, 100),
		Weight = 4,
		MinWave = 3,
		SmashDamage = 40,
		SmashInterval = 3,
		SmashRange = 9, -- studs
	},
	{
		Id = "SwarmImp",
		Name = "Swarm Imp",
		Health = 22,
		Speed = 5.5,
		Damage = 4,
		Reward = 3,
		Color = Color3.fromRGB(210, 200, 60),
		Weight = 8,
		MinWave = 2,
		SpawnGroupSize = 3,
	},
}

EnemyDefinitions.ById = {}
for _, def in ipairs(EnemyDefinitions.List) do
	EnemyDefinitions.ById[def.Id] = def
end

return EnemyDefinitions
