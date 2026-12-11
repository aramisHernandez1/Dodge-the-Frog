# Dodge the Frog

A small 2D arcade boss-fight built in **Godot 4.6**. It started from the official
["Dodge the Creeps"](https://docs.godotengine.org/en/latest/getting_started/first_2d_game/index.html)
tutorial and grew into a dodge-and-parry duel against a three-phase Frog Boss.

Survive the stray creeps, read the boss's attacks, and **parry his bubbles back at him**. That is the only way to hurt him.

## How to play

You start each run with 3 health. The Frog Boss appears two seconds after the "Get Ready" message, while creeps drift across the screen. Dodge everything, collect dash pickups, and reflect the boss's red bubbles back at him until he's defeated.

- **Score** ticks up by 1 each second you survive, and defeating the boss adds a **+100** bonus.
- **Win** by depleting the boss's health bar. **Lose** when your health reaches zero.

### Controls

| Action | Keys |
| --- | --- |
| Move | `WASD` or the arrow keys |
| Dash | Hold `Space`, aim with the mouse, release to dash |
| Parry | `Shift` |
| Start / restart | `Enter` (or click the Start button) |

**Dash.** Holding `Space` briefly triggers a short slow-motion "bullet time" window and shows an aim arrow around the frog. Release to dash toward the cursor. You're invulnerable for the first part of the dash. You hold up to 2 charges, which recharge over time. Blue pips in the HUD show how many you have left.

**Parry.** `Shift` opens a brief parry window with a radius around you. Any **red-tinted** bubble inside it is reflected toward your cursor, faster than before, and can damage the boss. A successful parry refunds a dash charge. Normal (white) bubbles can't be parried, so dodge those.

**Pickups.** Dash-charge pickups spawn at random spots and flash faster as they're about to despawn.

## The boss

The Frog Boss moves through three phases as his health drops, and each phase makes him faster and adds an attack. His behavior runs on a state machine.

| Phase | New attack | What it does |
| --- | --- | --- |
| 1 | Slow bubble spread | Fan of slow bubbles aimed at you |
| 1 | Ground slam | Telegraphed slam that leaves a damaging patch for a moment |
| 2 | Dash | Winds up, locks onto your position, then charges in a straight line |
| 3 | Fast bubble burst | Short-telegraph burst of quick bubbles (a reaction test) and an enraged red tint |

Once his health falls low enough he can also channel a **heal** once per phase. The interrupt logic is already written, but the player has no direct attack yet, so for now it can't be broken.

## Running the project

1. Install [Godot 4.6](https://godotengine.org/download) (the project uses the Mobile renderer).
2. In the Godot Project Manager, choose **Import** and select `project.godot`.
3. Press **F5** to run. The main scene is `scenes/main.tscn`.

The `export/` folder holds a prebuilt **Web** export (`dodge_the_creeps.html` plus its `.wasm`, `.pck` and `.js` files). Serve that folder over HTTP to play it in a browser, for example:

```sh
cd export
python3 -m http.server 8000
# then open http://localhost:8000/dodge_the_creeps.html
```

The window is 480x720 (portrait). A web export must be served over HTTP, not opened straight from disk.

## Project structure

```
scenes/
  main.tscn              Game loop: timers, spawners, HUD, music
  player.tscn            The frog you control
  mob.tscn               Ambient creeps that drift across the screen
  hud.tscn               Score, health bars, dash pips, messages
  health.tscn            Reusable health component
  resource_node.tscn     Base pickup
  dash_charge_resource.tscn
  frogBoss/              Boss, state machine, states, projectiles, slam effect
scripts/
  main.gd                Run lifecycle: new game, game over, victory, boss spawn
  player.gd              Movement, dash and aim bullet time, parry, hit i-frames
  health.gd              Health component with signals (damaged, healed, died)
  hud.gd                 Binds to player and boss to drive the bars
  resource_node.gd       Pickup base class (flash and despawn); dash_charge_resource.gd extends it
  mob.gd                 Creep behavior
  frog boss/             FrogBoss, PhaseManager, StateMachine and one script per attack state
art/                     Sprites, Aseprite sources (.ase), effect packs, sound effects and music
fonts/                   Xolonium font
export/                  Prebuilt Web build
```

### How it fits together

- **Health** is a standalone component. The player and boss each own one, and the HUD reads from them.
- **`StateMachine` and `State`** drive the boss. Each attack is a `State` node that emits `transitioned` when it finishes, and every attack hands off to `recoveryState`, then `idleState`, which picks the next attack.
- **`PhaseManager`** listens to the boss's health and calls `FrogBoss.enter_phase()`, which unlocks attacks in `attackPool`.
- **`Projectile`** supports parrying. A parried bubble flips ownership to the player, speeds up, and can then damage the boss.
- Tuning values (dash speed, parry window, telegraph times, bubble counts and so on) are `@export` variables, so you can adjust them in the Godot Inspector without touching code.

## Credits

- Base project and creep/player art: the Godot ["Dodge the Creeps"](https://docs.godotengine.org/en/latest/getting_started/first_2d_game/index.html) tutorial assets (`art/givenArt`).
- Item sprites (`art/assestPack/platformer items - free assets`): by **Dani Maccari**. Free to use with attribution, but not to be repackaged or redistributed. See the README in that folder.
- Retro Impact Effect Pack and background art in `art/assestPack`.
- Font: Xolonium (see `fonts/LICENSE.txt`).
- Sound effects and music in `art/sound Efx` come from various free sources. The filenames hint at the origin (Freesound and similar sites), so check each source's license before redistributing.

## License

No license has been chosen for this project yet. Add a `LICENSE` file if you plan to share it publicly, and double-check that the licenses of the bundled third-party assets above allow redistribution.
