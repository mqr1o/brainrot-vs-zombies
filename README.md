# Brainrot vs Zombies (BvZ)

A Roblox lane-defense game by Aansh Bali. Place brainrot defenders on a garden lawn and hold off five lanes of zombies, either together in co-op or head-to-head in versus.

## Modes

- **Co-op**: 1+ players defend the garden through 10 waves. Aura regenerates over time, drops from kills and appears as orbs you can click.
- **Versus (1v1)**: one player defends, the other is the **Zombie Commander**. The commander spends Dread (it regenerates) to send squads down a lane of their choice. Each squad has its own cost and cooldown, and there is a cap on active zombies. The defender wins by holding out for 4 minutes.
- **Lobby**: a garden plaza with a character showcase and walk-in gates for each mode (or use the menu).

## Project layout

This is a [Rojo](https://rojo.space) project.

```
src/ServerScriptService   server services (match flow, waves, combat, placement, economy, data)
src/ReplicatedStorage     shared definitions (units, enemies, grid, versus config) and networking
src/StarterPlayer         the client: menu, HUD, cards, camera, effects, lighting mood
```

Build a place file:

```
rojo build default.project.json -o BvZ.rbxlx
```

## Custom mob models

Built-in procedural art is used by default. To override a character, put a `Model` named after its `Id` (for example `TungWarrior` or `Brute`) in `ServerStorage > MobModels > Defenders` or `Enemies`. It is scaled to fit the tile and turned to face the lane automatically. Set a numeric `FacingYaw` attribute (in degrees) if your model's front isn't -Z.

## Testing in Studio

- DataStores fall back to unsaved, in-memory data when the place isn't published or API access is off.
- Set the attribute `SoloVersus = true` on `Workspace` to practice versus alone. A bot takes the other side. This only works in Studio.

## Security notes

All gameplay authority is on the server. Every remote validates its payload types, the player's round role and ownership, and is rate-limited per player (`ReplicatedStorage/Modules/Net.lua`). Clients only receive a read-only summary of their own save data. Versus wins by early forfeit pay no coins.
