# Dark Fantasy Dungeon Crawler

Godot 4.7 top-down roguelike. Open `project.godot`, let the editor import the sprites, then press F5.

If Godot was already open on this folder, close it and open the project again so the new scenes and PNGs import cleanly.

## Controls

- WASD move
- Mouse aim
- Left click quick attack, right click heavy attack
- Space dodge (brief invulnerability)
- E interact (chests, loot, stairs)
- 1 / 2 / 3 weapon slots
- Q use the selected consumable
- R switch between stimpack and spirit vial
- T swap active and backup talisman
- G drop the current weapon
- Esc pause

## Run

Every floor is a new connected set of rooms: safe start, combat, an elite room, a treasure room, a narrow secret room, and a boss. Clear the Grave Warden and the stairs unlock. The next floor is harder. Death ends the run and strips everything you found.

You begin with a Rusty Sword, 2 stimpacks, and 1 spirit vial. Spirit does not regenerate over time. Kills, vials, and some chests restore it. Magic weapons spend it.

Chests offer two rewards. Take one. Rarities run from common to legendary. A full weapon slot replaces the weapon you have selected and drops the old one.

## What you are looking at

Characters are single detailed sprites. Motion is code-driven: aim flip, walk bob, attack lunge, slash arc, hit flash, knockback, and a death fade. Swap in sprite sheets later without touching the combat code.

Lighting is built by the dungeon script: dark ambient, warm torches, a personal light on the player, and bloom. No nodes to place by hand.
