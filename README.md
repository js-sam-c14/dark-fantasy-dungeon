# Dark Fantasy Dungeon Crawler

Godot 4.7 top-down roguelike. Open `project.godot` and press F5.

## Controls

- WASD move, Shift sprint, Space dodge
- Mouse aim, left click quick attack, right click heavy attack
- Scroll wheel or 1 / 2 / 3 to change weapon
- E interact (chests, loot, stairs)
- F inventory (drag weapons and talismans to swap, click a weapon to hold it)
- Q use the selected consumable, R switch stimpack / spirit vial
- T swap the active talisman with the backup
- G drop the current weapon
- Esc pause

## Run

Each floor is a small 2x2 set of rooms. Clear the enemies and the stairs unlock. A boss only waits on every 5th floor. Deeper floors add tougher enemy types and colored variants (swift, brutal, warded, hexed). Death ends the run and reloads floor 1, so every foe is back.

You begin with a Rusty Sword, 2 stimpacks, and 1 spirit vial. Spirit does not regenerate. Magic spends it and hits a little harder. Stamina is the green bar: sprint and dodge spend it.

Chests offer two rewards and change shape once opened. A full weapon slot drops the weapon you replaced.

The crypt, the player, and the enemies are simple shapes. Weapon and item icons stay as they are. Torches and the player light stop at the walls.
