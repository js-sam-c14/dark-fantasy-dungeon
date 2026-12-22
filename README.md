# Dungeons and Shapes

Godot 4.7 top-down roguelike. Open `project.godot` and press F5.

## Controls

Open the Controls menu from the title, pause, or death screen.

- WASD or the arrow keys move. Shift sprints. Space dodges.
- Mouse aim. A short, wide light sits on you and follows the cursor. Left click attacks. Pressing the scroll wheel is the heavy swing.
- Right click uses the selected item. R switches stimpack and spirit vial. Items cannot be used in the guild hall.
- Scroll wheel or 1 / 2 / 3 changes weapon
- E interact, F inventory, T talisman, G drop, Esc pause

## Run

Each level is a small 2x2 set of rooms with a mood: dark, cursed, or rich. You begin in the guild hall, not the crypt. The hall is smaller than it was, and an east door opens into the training yard. A gold sigil marks where you arrive once you go down. Clear the enemies and the stairs unlock. Doors in the crypt are marked when the next room is special: ELITE, CHEST, or STAIRS. A different boss waits on every 5th level. When the warden falls you return to the hall. Deeper levels grow harder more slowly, and later levels field fewer shapes instead of crowds. Death ends the run and reloads the hall, diamonds included. Quit is on the title, pause, and death menus.

Chests offer three choices. The first level has one. Later, even levels keep a treasure room, and from level 5 the odd levels keep an elite room instead. Helms and chestplates from those chests resist melee hits or magic shots, not both at once, and not arrows. Armour, like weapons, starts at level 1 and can be raised to level 3 at the guild stall.

Killing an enemy drops diamonds as well as spirit. In the hall, press E at the stall and spend them. A second stall, marked OATH, lets you swear one drawback for the run: Still Feet seals your dodge, Shallow Well cuts max spirit by 35, Open Vein makes hits hurt 25% more. Kills then drop 50%, 40%, or 60% more diamonds. Break it at the same stall. A weapon or piece of armour starts at level 1 and stops at level 3. Raising a weapon increases its damage. Raising armour increases the protection it already has. Extra maximum health costs 28 diamonds. Extra maximum spirit costs 24. Those bonuses last for the run. Weapons stay sheathed in the hall, and you cannot attack there. In the training yard the weapon comes out, the dummies take the hit and stay standing, and magic spends no spirit.

The crypt has its own sound: a cave bed, a quiet melody under it, dripping stone, footsteps, and a voice for every swing. Low health adds a heartbeat.

You begin with a Rusty Sword, 2 stimpacks, and 1 spirit vial. Attack speed, reach, and arc match the stat bars. Magic and blaze weapons spend spirit. Projectiles list a pierce count: that is how many enemies a shot passes through before it stops. Walls still stop everything.

The player is a small shape. Weapons are drawn beside them, not through the body.