# Wakebreakers

A co-op pirate-sea game for Roblox. Four crews, sixteen original characters, one ocean.

![The sixteen characters](preview-characters.png)
![The harbour](preview-harbour.png)

## Play it
1. Open `Wakebreakers.rbxlx` in Roblox Studio.
2. Press **Play** (F5). The sea and islands are built when the server starts, so wait a few seconds.
3. To save gold between sessions: publish the game, then turn on
   Game Settings > Security > Enable Studio Access to API Services.

## The loop
Take a voyage from the board, sail to the island, dig up the X, fight off the Drowned, carry the chest
to your ship, sell it at Lanternfall, upgrade the ship. The Unlit, a ghost ship, hunts anyone at sea.

## Controls
| Key | Action |
| --- | --- |
| Click / Q / R | Attack, ability 1, ability 2 (click also fires a cannon) |
| E | Helm, cannons, anchor, bail, patch, dig, carry, shops |
| A D / W S | At the helm: steer / raise or lower sail |
| X or jump | Leave the helm or cannon |
| G / M | Drop chest / map |

## Where things are
- `src/shared/Config.luau`: every balance number, island and price
- `src/shared/Characters.luau`: crews, stats and abilities
- `src/shared/Costume.luau`: what each character looks like
- `src/server`: ships, combat, enemies, treasure, saving
- `src/client`: menus, HUD, effects, input

If you edit files in `src`, rebuild with `rojo build -o Wakebreakers.rbxlx`.
Tests (need [Lune](https://github.com/lune-org/lune)): `lune run tests/run.luau`, `lune run tests/smoke.luau`.
