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

Each level is a small 2x2 set of rooms. You begin in the guild hall, not the crypt. The hall is smaller than it was. The guild stall sits in the north-east corner, and the oath lectern sits in the south-east corner facing into the room. An east door opens into the training yard. Crossing that door draws or sheathes your weapon with a sound. A mark shows where you arrive once you go down. Clear the enemies and the stairs unlock. Doorways are etched, very faintly, in the middle of the opening: FOES for a room of enemies, ELITE for an elite, CHEST only when a chest is really there, and STAIRS for the way on. Every level has at least one chest. A boss waits on every 5th level, and your health is filled when that level begins.

The crypt is only the first world. Levels 1 to 5 are the Crypt. 6 to 10 are the Tombs, sand and sun-bleached cloth. 11 to 15 are the Basements, pipes and green iron. 16 to 20 are the Choir, pale stone and violet glass. Then the cycle goes deeper and darker, with the same four worlds in order. Each world has its own light, floor, enemies, and boss: the Grave Warden, the Dust Pharaoh, the Boiler King, and the Pale Cantor. When that boss falls you return to the hall. Deeper levels grow harder more slowly, and later levels field fewer shapes instead of crowds. Hits wander a little around their listed damage. Death ends the run and reloads the hall, diamonds included. Quit is on the title, pause, and death menus.

Chests offer three choices. Even levels still keep a treasure room, and from level 5 the odd levels keep an elite room as well as a chest somewhere on the floor. Helms and chestplates from those chests resist melee hits or magic shots, not both at once, and not arrows. Armour, like weapons, starts at level 1 and can be raised to level 3 at the guild stall. The merchant's list is split under Weapons and Armour.

Killing an enemy drops diamonds as well as spirit. In the hall, press E at the stall and spend them. A second stall, marked OATH, lets you swear one drawback for the run: Still Feet seals your dodge, Shallow Well cuts max spirit by 35, Open Vein makes hits hurt 25% more. Kills then drop 50%, 40%, or 60% more diamonds. Break it at the same stall. A weapon or piece of armour starts at level 1 and stops at level 3. Raising a weapon increases its damage. Raising armour increases the protection it already has. Extra maximum health costs 28 diamonds. Extra maximum spirit costs 24. Those bonuses last for the run. Weapons stay sheathed in the hall, and you cannot attack there. In the training yard the weapon comes out, the dummies take the hit and stay standing, and magic spends no spirit.

The crypt has its own sound: a cave bed, a quiet melody under it, dripping stone, footsteps, and a voice for every swing. Low health adds a heartbeat.

You begin with a Rusty Sword, 2 stimpacks, and 1 spirit vial. Attack speed, reach, and arc match the stat bars. Magic and blaze weapons spend spirit. Projectiles list a pierce count: that is how many enemies a shot passes through before it stops. Walls still stop everything.

The player is a small shape. Weapons are drawn beside them, not through the body.