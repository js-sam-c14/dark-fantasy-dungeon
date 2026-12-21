# Dark Fantasy Dungeon Crawler

Godot 4.7 top-down roguelike. Open `project.godot` and press F5.

## Controls

Open the Controls menu from the title, pause, or death screen.

- WASD move, Shift sprint, Space dodge
- Mouse aim. A spotlight follows the cursor. Left click attacks. C is the heavy swing.
- Right click uses the selected item. R switches stimpack and spirit vial.
- Scroll wheel or 1 / 2 / 3 changes weapon
- E interact, F inventory, T talisman, G drop, Esc pause

## Run

Each floor is a small 2x2 set of rooms. A gold sigil marks where you arrive. Clear the enemies and the stairs unlock. A boss only waits on every 5th floor. Deeper floors hit harder and add new enemy types. Death ends the run and reloads floor 1. Quit is on the title, pause, and death menus.

You begin with a Rusty Sword, 2 stimpacks, and 1 spirit vial. Attack speed, reach, and arc match the stat bars. Magic and blaze weapons spend spirit. Projectiles list a pierce count: that is how many enemies a shot passes through before it stops. Walls still stop everything.

The player is a small shape. Weapons are drawn beside them, not through the body.