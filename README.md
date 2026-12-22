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

Each level starts as a small set of rooms and grows as the worlds do. The Crypt is 2x2. The Tombs are wider. The Basements are 3x3. The Pit is 4x3. A map in the corner of the screen shows the floor while you play: gold for the stairs, red for a lever or wheel, blue for a brazier or rune, pale for a gate, and a bright mark for you.

There are four worlds, fifteen levels each, numbered 1 to 15. The Crypt, then the Tombs, then the Basements, then the Pit. Each world hits harder than the last, and the floors inside a world climb as well, so the gear you carried in has something to push against. Later worlds also hide stronger weapons and armour: sand khopeshes, boiler plate, the pit blade, warden plate, and the like. They do not appear in the earlier worlds.

Each of the three bosses in a world is its own fight. The crypt runs Grave Knight, Ossuary Choir, then Grave Warden. The tombs run Scarab Matron, Tomb Guardian, then Dust Pharaoh. The basements run Valve Fiend, Pipe Warden, then Boiler King. The pit runs the Gaoler, the Rack, then the Pit Warden. Sand archers throw fat sand balls. Riveters fire bolts. Grate bowmen throw iron bolts, and drip witches throw slow black water. Ash, steam, and chain replace the plain shots. The floor is not empty: bone snares, scarab charges, valve mines, and chain snares arm off the path, and ribs, geysers, steam vents, and cold drips cycle underfoot. The weather stays in the rooms. It does not follow you.

You begin in the guild hall, not the crypt. The hall wears the colors of the world you are in. The hearth merchant sits in the north-east corner. A gear stall on the west wall sells a weapon or a piece of armour from the world you are in, paid in diamonds. The oath lectern sits in the south-east corner facing into the room. A map marked WORLDS stands on the north side. An east door opens into the training yard. Crossing that door draws or sheathes your weapon with a sound. A mark shows where you arrive once you go down. The line under the level name says what the floor wants: kill every enemy, light a number of braziers, throw the levers, turn the wheel, or step the runes in order. The stairs stay shut until that is done. Doorways are etched, very faintly, in the middle of the opening: FOES for a room of enemies, ELITE for an elite, CHEST only when a chest is really there, and STAIRS for the way on. Every level has at least one chest. A boss waits on levels 5, 10, and 15, and your health is filled when that level begins. After 5 and 10 you return to the hall and continue. Level 15 ends the world. Clearing the Pit opens The Heart, one arena and one boss that fights with bone, sand, steam, and iron together. Guide, on the title screen, the pause menu, and the death screen, explains the hall and the rest of this.

Open Worlds from the title, the pause menu, or the map in the hall. Clearing a world lets you continue into the next one. Press / to toggle a secret debug unlock of every world. It is not saved, and pressing / again puts the locks back. Your campaign file stays where it was while that switch is on. Crossing into a world fills your health and spirit and puts your stims and vials back to 2 and 1. Weapons, armour, diamonds, and oaths stay. If you die, you fall back to the last checkpoint in that world: level 1, then level 6 after the boss on 5, then level 11 after the boss on 10. Worlds you have already opened stay open. Erase campaign, on the world menu, asks before it wipes everything.

Chests offer three choices. Early crypt chests are mostly common and uncommon. Later worlds lean into rare, epic, and legendary pieces from that world, not the rusty leftovers of the first. The inventory lists the rarities in order: common, uncommon, rare, epic, legendary, grey through gold. Even levels still keep a treasure room, and from level 5 the odd levels keep an elite room as well as a chest somewhere on the floor. From the Basements on, a second special room joins them. Helms and chestplates from those chests resist melee hits or magic shots, not both at once, and not arrows. Armour, like weapons, starts at level 1 and can be raised to level 3 at the hearth merchant. The merchant's list is split under Weapons and Armour. The west stall is the one that sells new gear.

Killing an enemy drops diamonds as well as spirit. In the hall, press E at the stall and spend them. A second stall, marked OATH, lets you swear one drawback for the run: Still Feet seals your dodge, Shallow Well cuts max spirit by 35, Open Vein makes hits hurt 25% more. Kills then drop 50%, 40%, or 60% more diamonds. Break it at the same stall. A weapon or piece of armour starts at level 1 and stops at level 3. Raising a weapon increases its damage. Raising armour increases the protection it already has. Extra maximum health costs 28 diamonds. Extra maximum spirit costs 24. Those bonuses last for the run. Weapons stay sheathed in the hall, and you cannot attack there. In the training yard the weapon comes out, the dummies take the hit and stay standing, and magic spends no spirit.

The crypt has its own sound: a cave bed, a quiet melody under it, dripping stone, footsteps, and a voice for every swing. Low health adds a heartbeat.

You begin with a Rusty Sword, 2 stimpacks, and 1 spirit vial. Attack speed, reach, and arc match the stat bars. Magic and blaze weapons spend spirit. If a magic weapon has no spirit left to spend, it makes a short weak strike instead, so you are not stuck. Projectiles list a pierce count: that is how many enemies a shot passes through before it stops. Walls still stop everything.

The player is a small shape. Weapons are drawn beside them, not through the body.