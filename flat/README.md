# Al Layl Flat

One level of Al Layl in a flat cut-paper look. It is a separate Godot project and a separate app with its own name, icon and save. The main game doesn't use this folder, and this folder doesn't use the main game's files.

![The street at 1×](docs/street-1x.jpg)

![The handoff at 4×](docs/handoff-4x.jpg)

## Play

Open this folder in Godot 4.6.1 and press F5, or run `godot --path flat` from the repository's root.

**The Handoff.** A courier is bringing a letter to the balcony. It must not leave by the gate. You have three rounds, and nobody may be hurt. Time slows a little at 2× and more at 4×.

| | Touch | Desktop |
| --- | --- | --- |
| Aim | Tap at 1×, drag at any zoom | Click or drag |
| Zoom | Pinch, or tap the zoom | Wheel, right click, Z |
| Shoot | The round button, also with a second finger | Space or Enter |
| Pause | The pause button or Android Back | P or Escape |
| Play again, sound | On the cards | R, M |

<details>
<summary>The four ways to win (spoilers)</summary>

1. **Nothing left to read.** Shoot the letter while it is out in the open.
2. **The gate is down.** After the handoff, cut the crane's rope so its load drops and the gate shuts.
3. **Caught in the dark.** After the handoff, shoot out the lamp over the balcony. The guard comes up to see and finds the buyer.
4. **Up in smoke.** Cut that lantern's chain while the letter is under it. It falls on the letter and burns it.

The endings and their order are in `src/level/handoff.tres`.
</details>

## How it is made

Nothing in the scene is a picture file. Every wall, person and prop is a flat polygon drawn by code when the level opens. The only images in the app are its icon and the paper, and both come from scripts in `tools/`.

| Folder | What is in it |
| --- | --- |
| `src/paint` | `Paper` collects polygons and makes one mesh from them. `Sheet` puts that mesh on the stage. |
| `src/light` | The four lamps, and the moving shadows that people and lanterns throw. |
| `src/set` | The town, from the far roofs to the rifle in front. `town.gd` holds the draw order. |
| `src/cast` | The people: one shared rig, one costume file each, and the code for walking, cloth and springs. |
| `src/props` | Everything that swings, falls, breaks, burns or flies away. |
| `src/level` | Who does what and when, what a round hits, and the rules. |
| `src/runtime` | Touch and keyboard, rounds, rules, haptics and the save file. |
| `src/ui`, `src/view` | The scope, buttons and cards, and the last step that prints the picture on paper. |

### Paint

Each shape has two colours: one for moonlight and one for lamplight. It also says which lamps reach it. The shader mixes the two from how bright those lamps are now, so a lamp that flickers, falls or goes out changes everything it lit without any redrawing.

```gdscript
var p := Paper.new()
var wood := Paper.tone("#3c1d42", "#8a4650", Paper.HALL)   # by moonlight, by lamplight, which lamp
p.shape([100, 100, 220, 92, 232, 260, 96, 268], wood)
add_child(Sheet.new(p, SET))
```

`p.brush` lays dry strokes over a wall and `p.grain` runs them along a piece of wood. Keep them quiet: a wall should never look busier than the things standing in front of it.

Edges are feathered over one screen pixel in the shader, so they stay clean at every zoom. Use `Paper.ramp` for a slow change of tone across a large shape. Don't outline shapes, and don't use blurred shadows.

### Light

The coffee house, the yard lantern, the balcony lantern and the gate each have a lamp in `src/light/lamps.gd`. Each lamp throws its own shadow of every person, as one bold shape, and a swinging lantern moves its shadows. When a lamp dies the people near it turn to moonlight colours at once. The lantern on the gate tower only lights its own wall, so its light is painted as a halo that fades with the lamp.

### People

A person is 335 points that the shader looks up, so a figure is one mesh and one draw. `gait.gd` places the feet on the ground and keeps them there. Cloth, arms and heads follow with springs. Some rules that kept the movement readable:

- A gesture has to show outside the body's outline. Dark hands in front of a dark coat can't be seen.
- People stay on one depth plane while they are in view. They never walk towards or away from the camera.
- Every move starts from the pose the person is in. A second shot carries on from there.

![A shot takes the guard's cap. The hand goes up to check.](docs/motion-hat.jpg)

### Props

A prop never looks special before it is hit. If something looks like it would swing, ring, spill, break or fall, it should.

`Handoff._find()` in `src/level/handoff.gd` decides what a round hits, nearest first. New props need a place in that list, a sound, a mark or some pieces, and a reset in `start()`.

## Check your work

These run from this folder. The ones that save pictures need a screen, so use `xvfb-run -a` on a server.

```sh
# A whole game from a list of moves, with pictures at the times in "at"
godot --resolution 1600x900 --script tests/play.gd -- out=/tmp/shot_ at=2.5,4.6 \
  do="0.6:start;3:zoom;3.1:pan:470:520;3.7:track:server.hat;4.3:fire"

# One view of the stage without buttons or scope
godot --resolution 1600x900 --script tests/scene.gd -- out=/tmp/view_ view=1290,620,2.5 shots=1:guard.hat at=1.5,2,3

# Any hand, foot, knee, head or hem that jumps. Prints only "done" when the movement is smooth.
godot --headless --script tests/smooth.gd -- to=26 limit=13

# Outlines of cloth and limbs that run the wrong way round, which makes their edge jagged
godot --headless --script tests/edges.gd -- to=24

# The rules: every ending, every prop, a clean reset, random rounds, touch, screen shapes and saving
godot --headless --script tests/check.gd
```

The last one takes about a minute. Add `-- only=endings,props` to run part of it.

`tests/aim.gd` lists the names you can aim at, such as `letter`, `rope`, `hall`, `hall.chain` and `guard.hat`.

## Build

- **Android:** use the Android preset in `export_presets.cfg`. The package is `uk.co.emptylobby.allayl.flat`, so it installs beside the main game. Godot needs a signing key from you. Keep keys out of the repository.
- **Web:** `tools/web.sh` builds into `build/web`. `tools/engine.sh` makes a smaller web engine with only the parts this game uses.

## Licences

The fonts are Layl Serif, a lighter cut of Source Serif 4, and Reem Kufi, both under the SIL Open Font License (`art/OFL.txt`). Godot's licence and credits are in `art/`. The sounds come from the main game.
