# Author a contract

A contract is a Godot resource in `missions/`. It points to one stage scene. The stage contains the world and publishes facts. The contract specifies which facts change the objective, win or lose. Launching a contract gives it a fresh rules session.

## Try a new objective

1. Open the **Missions** dock at the left of the Godot editor. If hidden, enable **Al Layl · Mission Workshop** under Project Settings → Plugins.
2. Select **The Last Ferry** and choose **Duplicate mission**. Enter `dry_dock`. The dock saves `missions/dry_dock.tres` and `missions/dry_dock/stage.tscn`. The copy owns its rules and stage layout. Actor and prop templates stay linked.
3. Choose **Rules**. In the Inspector set the title to *Dry Dock*, the objective to *Lower the sail*, and the brief to *Cut the dhow's rigging. Spare the crew.* Set Rounds to 2.
4. Expand **Endings**. Keep the civilian failure first. Change the success rule named `paper` to ID `lowered`, Requires containing only `sail.down`, Success on, title *Sail lowered*, description *The dhow stays in port.* Remove both the `spill` and `trapped` rules. Set the new success clue to *Look at the two lines from the mast.* Keep the escape, spent and time failures. Clear **Hints** so the old instructions cannot interrupt the new objective.
5. Choose **Stage**. Change `Waterfront/Harbor → Berth` slightly to move the ship. Its sail, stays, deck lamp and hit regions travel with it. Save the scene and resource.
6. Choose **Playtest**. A hull shot makes a hole. A shot on a diagonal stay lowers the sail and completes the contract. Return to the original mission to check that it still requires the letter or both routes. Editor previews never overwrite saved play progress.
7. To ship the draft, add its resource to **Catalog** on the root of `main.tscn`. Run F5 to test the briefing and campaign navigation. Keep IDs stable once shipped.

## Layout and timing

- In the **2D** view, expand `Company/People`. Drag a person to change their spawn. The Station and Fallback properties point to markers. Move the markers horizontally to change the route. Each actor keeps the ground height and scale of its spawn. Place both participants at the same height for the handoff. Set Exchange Time, Departure Time and Deadline on People in increasing order. Its deadline controls when the buyer reaches the gate undisturbed. The contract deadline is the absolute limit, including a chase.
- Place instances of `src/actors/person.tscn` under People. Select the wardrobe with Role and the behavior with Job. A port exchange needs one deliverer and one receiver. Add patrols with independent speeds, dwell times and reaction delays.
- Expand `Rigging/Wharf` to move or duplicate a load, pot or pane. A hanging load's origin is the payload. Drop Length locates its anchor, Tether sets the other end of the line and Floor Y sets the impact height. Keep MarketLight and GateLight for the two architectural light sources.
- Move `Transport/Sedan` to change both the parked and boarding positions. Adjust the surface polygons for water, wood and masonry when changing the set. Those polygons are hidden during play.
- The Last Ferry uses `missions/harbor/ferry.tscn` for its silver shower. Its shared base `missions/harbor/stage.tscn` remains dry.

## Visible people and cover

If a player can see a person, they can hit them. This includes bystanders, passengers behind clear glass, crew, people in motion and any exposed part of a silhouette. Trace hits through the same transforms used to draw the figure. Resolve opaque cover in front-to-back order. A window frame can stop the shot, but a room rectangle or the empty space between wheels cannot.

A second report can extend cover or change an escape destination. Keep the elapsed time of the ongoing flinch, duck, run or fall. A character already coming up reverses from the current pose. A direct hit can interrupt that motion. Keep dropped objects on their own clocks and restore them on retry. Test a second shot at the earliest legal interval, another during recovery, and a direct hit on a moving person.

Play the hit and any dropped prop before presenting failure. Lock further shots as soon as the outcome is known. Test a moving limb, a partially obscured actor and a fully covered actor at normal and maximum magnification. Characters stay on one depth plane as long as any part is visible. They can enter a different plane only after a complete exit.

## Landmarks

A fictional landmark can closely resemble a real one. Give it its own design. Exact copies of real buildings are out of scope.

## Light and exits

Build one `src/lighting/light_map.gd` per stage. Clear it at presentation, stamp each working lamp with `pool()` or `cone()`, then call `publish()` once. Bind the same texture to the materials and share the map with Effects. Use stage coordinates for both the stamps and the receivers so zooming cannot slide the light across a costume. Check that shadows, light catches on rain and the corresponding puddle streak vanish when a fixture breaks.

Choose a separate fog tint and strength for each distance layer. Compare the `build/squint-*.png` frames at native size after changing the backdrop. If a target blends into the skyline, quiet the shapes behind it.


Keep each NPC on one plane until the whole silhouette, including loose cloth, leaves the full frame. A pillar, car door or edge of the scope can cover a character without changing its plane. Only after a complete screen exit may a new entrance use a different height or scale. Animate crouches, turns and boarding through the joints.

- Move a lamp in `Rigging/Wharf` to move its halo, pool, nearby insects and light on the cast. Set **Projection** on a window to position the lattice pattern on the pavement. In play, break one pane and check that the other pattern stays lit.
- Adjust **Per Lamp** on `Fireflies` to control swarm size. **Banks** places small independent groups over the water. Rain removes those groups and reduces the number at each lamp. Keep the center of the exchange clear of bright points.
- In the harbor, the stage’s **Rain** switch also enables [reflections](src/lighting/wet_quay.gd). Instance `src/sky/rain.tscn` at the stage root as **Rain**. On that node, **Intensity** sets the streak brightness, scope droplets and rain mix. Tune **Wind**, **Speed** and **Drops** separately. Position the wet edge along the paving and check the heel splashes at both ends. Adjust **Storm** on the Harbor node to change the cloud bank. The sky and arch are painted into a 1024 × 128 strip. The current costumes, pottery, car and lights supply the moving parts. If you change the shape of the quay, adjust the painted masses in `_paint()` and the front and rear boundaries in [puddles.gdshader](src/lighting/puddles.gdshader) together.
- On the ferry quay, compare a direct hit to cutting the basket loose. The nine oranges inherit the position and velocity at the instant the wicker opens. A second shot can split an orange on its own. Check both the scattered weave and the lamp fragments in world coordinates after landing.
- At the Crossing, the lantern under the western awning has three separate responses. Brass swings, broken glass puts out the light, and a cut cord drops the lantern. The crash can pull the western beam away from the runner. Check the timing of the middle jar against the runner at different frame rates.
- When a ferry lantern breaks, its pierced brass hood inherits the swing and lands on the wet quay. Test a chain cut and a direct hit separately. A shot through the open eyelet passes through, and another strike to the spinning rim relaunches it.
- Check the exchange at 1× and 4× in grayscale. The brightest small shape between the hands should be the envelope. Use the `shade`, `light` and `gold` settings on each [distant plane](src/sky/harbor.tscn) to quiet competing highlights. Leave the interactive objects in the foreground legible.
- Break each lamp in turn and pause after the first impact. Check the air, clothing, reflections and shadows against the same frame on resume. Rain and surface motion follow the stage clock.
- Move the **Gate** marker with the arch and set **Jamb Offset** on People to the horizontal distance from the marker to the inside edge of the right pillar. A single plane clips the carrier, letter and hit region when they pass behind that edge. Check at 1× and 4×.
- Set **Door Offset** on People in sedan-local units. Place the car in front of the cast and keep the near door shut. The carrier boards on the far side. A courtesy lamp comes on behind the glass while the suspension takes the weight. Hit a wheel during boarding and check the reverse movement. Check the trailing bumper clears the frame after scaling the car.
- Sample the supplied mission clock for animation and shader parameters. The game pauses the world subtree, but the pause menu still receives input. A shader using global `TIME` would keep moving behind the menu.

At the Ferry, track the seal as the two hands raise the letter into the light. A direct hit separates the paper and wax. The wet quay follows the same fragments. Aim at a sleeve to check that a near miss still catches a visible person.

## Rooftop escort

Open `missions/crossing/stage.tscn`. Place the Courier, Arch and both light hinges in the same 1600 × 900 space. **Run Delay** controls the departure. **Lock Time** controls how long the runner can stay exposed before the watch spots him. A lamp’s **Phase** shifts its sweep. **Diversion Time** determines how long it looks toward a shattered pot. The same beam geometry drives lighting and detection.

Each watchtower has two independently targetable parts. The lens is at the root. **Side** places the guard to its left or right. Both the figure and the aiming test follow the pose of the watchman’s head and hands. The courier is protected at every magnification.

- **The watch falls** requires a guard casualty and a safe crossing. An unattended lamp tips down toward its own tower. Mixed solutions with a guard casualty earn this seal.
- **Shattered glass** requires a safe crossing with a broken lens and both guards alive. The operator recoils and the beam goes dark.
- **Ghost walk** keeps both guards and lamps intact. A jar draws the nearest active guard within 391 stage units. The guard takes 0.42 seconds to turn, then can detect the courier in the new beam. Try the left jar as the runner approaches the first light and the middle jar when he passes it. A precision variant knocks the brass lid off the middle urn while leaving the clay intact. Strike the moving or landed lid again to draw the guard nearest its new position.

Keep the saved IDs `safe` and `ghost` when revising the clues. Test each path with different briefing lengths so every player gets the same opening sweep.

Watch the operator after a diversion. The free arm points toward the crash while the steering hand keeps hold of the lamp. When checking a new jar position, follow the beam and its reflection until the operator grips the lamp with both hands again.

## Campaign and timing

- Each success rule has a stable ID. Saved progress is keyed by contract and rule. Give success rules distinct titles and a **Clue** that hints at the route. Put a specific route before a broader one that would also match it.
- For a campaign solution, add its shot allowance in `src/runtime/record.gd` under `PAR` and its artwork key in `src/ui/solution_plates.gd` under `ORDER`. Columns in `src/ui/plates/solutions.svg` map to contracts and rows to their solution keys. Each print occupies 160 × 200 drawing units at twice that size on import. Widen the sheet and its viewBox when adding columns. The order of discovery never changes which print is unlocked.
- Run `godot --headless --script tests/dossiers.gd` to verify grading, save migration, print privacy and touch controls. Run the same script with a 780×360 display and GLES to capture the book, a stamped win and the enlarged prints.
- The dial, wheel and pinch gestures share the same stops across all missions at 1×, 2× and 4×. Paused photo mode allows continuous framing over the same range. See [Five Thousand Windows](NEW_YORK.md) for room geometry, gesture timings and picking priority.
- **Motif** selects a drawing for the book and briefing. The shipped options are `letter`, `watch`, `city` and `tokyo`. The watch motif also selects the rooftop wind mix. The Tokyo motif uses neon lighting and the rail ambience. The book paginates after four missions.
- **Decisive Fact** can name a fact that becomes true on a route-clearing shot before the mission ends. For example, The Crossing uses `clear`. The impact panel plays only on a shot that changes this fact, while the courier must still reach cover to win. For immediate wins or delayed load impacts leave the field blank. The 0.36-second effect runs alongside the game and never changes the rule clock.
- **Skip To** is an optional time in seconds. **Skip Label** names the button. Use it for a quiet period with no essential player input. The simulation runs every intermediate step with incidental sounds suppressed. The button disappears after a shot.
- A stage can expose a nonmutating `sight(point)` for the reticle, `quiet_deadline()` for a shorter escape clock or `exposure_fraction()` for a danger meter. For physical effects already in motion, set `pending` until they settle. Firing stops at the contract deadline and resolution can wait up to 1.5 seconds for a committed shot.

## Daily variants

`src/runtime/daily.gd` selects by UTC day and contract ID. The regular catalog and rule resources stay unchanged. Each row below contributes three days to the repeating twelve-day calendar. The days interleave in campaign order. Hotel room pairs and Tokyo journeys advance separately from the modifiers.

| Contract | Modifier pairs | Available solution IDs |
| --- | --- | --- |
| The Last Ferry | Fog + one round, 2× limit + double speed, fog + 2× limit | One round keeps only `paper`. Both other days keep `paper`, `spill` and `trapped`. |
| The Crossing | Double speed + 2× limit, fog + 2× limit, double speed + fog | Every pair keeps `safe`, `watch` and `ghost`. |
| Five Thousand Windows | Fog + 2× limit, one round + double speed, fog + double speed | One round keeps only `smoke`. Both other days keep `phone`, `match` and `smoke`. |
| Neon Rain | Moonless + fog, moonless + 2× limit, fog + 2× limit | Every pair keeps `lead`, `middle` and `tail`. |

Run `godot --headless --script tests/daily.gd` to play all 32 available solutions across the rotation. It also checks room and route stability on retry, photo and scope limits, pause, timing and isolated best-time saves. A daily round uses the date on its briefing through the last shot.

## Rules

The first matching ending is final. Order safety failures before wins, then exhaustion and escape. Hints are checked separately. A rule matches when every required fact is true and every excluded fact is absent or false. Use two success rules for two different solutions. Name each rule once per contract.

| Fact | Becomes true when |
| --- | --- |
| `phase.approach`, `phase.exchange`, `phase.departure`, `phase.chase` | The indicated phase is active. These facts change as people move. |
| `passed`, `alarm`, `escaped` | The receiver takes the document, the first shot sounds, or the carrier escapes. |
| `shot.body`, `shot.paper`, `shot.glass`, `shot.rope` | A shot hit the specified material or target. Other hit names follow the same pattern. |
| `cargo.released`, `gate.blocked` | The hoist breaks, then the crate lands in the arch. |
| `car.disabled`, `riding` | The engine or a wheel fails, or the carrier is aboard. |
| `out.market_light`, `out.gate_light` | A lamp breaks directly or after its line is cut. Other lamp names turn into snake case. |
| `spilled`, `dropped` | Fruit reaches the ground, or the carrier drops the envelope. |
| `cut.market_light`, `cut.gate_light` | The corresponding suspension was severed. Require both `out.*` facts too if the lamps must hit the ground. |
| `letter.exposed`, `letter.loose` | The intact envelope is visible, or the carrier has dropped it and has yet to pick it up. |
| `shot.operator`, `shot.lamp` | A watchman was hit or a lens was broken. The courier still registers as `shot.body`. |
| `west.out`, `east.out`, `clear` | A tower lost its operator or lens, or the runner cleared both threats. |
| `diversion`, `in.beam`, `detected`, `sheltered` | A guard heard breaking clay or a brass lid, the runner is exposed, the meter filled, or the runner reached the arch. |
| `sail.down`, `bunting.cut` | The sail support breaks, or the string of flags is cut. |
| `spent`, `timeout` | The last shot and pending cargo have resolved, or the contract clock runs out. |

## Check motion and light at 4×

- Keep an actor on the same depth plane for the entire time they are visible. Only change scale or switch planes after the whole figure has left the screen. Check trailing cloth at 1× as well as through the scope.
- Review a turn in motion. The rig switches the head, chest and coat to separate frontal drawings in sequence. The coat and scarf share their silhouettes with picking and shadows. If you edit the wardrobe, rebuild both the texture and the opacity mask using the instructions in [tailor.py](src/rig/source/tailor.py).
- Anchor props to `rig.hand` and use `rig.wrist` to orient the fingers. Both are local to the rig. Use `rig.sole(i)` for the contact shadow of each shoe. Lifted shoes should cast a weaker contact shadow.
- Scrub a cut chain from release to impact. The silhouette beneath the crate should sharpen as it drops and the gate light should narrow. Destroy one window and verify that only its patch of light goes dark. On the roof, check the moon shadow and the second shadow cast by each searchlight. Pause during a guard reaction and check both poses on resume.
- Pause midway through a pan and resume. The reticle and the targeted object should remain aligned. A second finger can fire while the camera is catching up.

## Extend the stage

A new location can extend `src/runtime/stage.gd`. Direct children opt into the following methods. For a compound object, the parent can delegate to whichever children it owns.

| Method | Responsibility |
| --- | --- |
| `begin_round()` | Restore starting state on initial play and replay. |
| `resolve_shot(local_point)` | Return an empty string for a miss. On a hit, mutate the target once and return a material name. The stage checks children in reverse tree order. |
| `on_report(point, kind)` | Respond to any shot, even a miss, in stage coordinates. |
| `simulate(dt, clock)` | Advance behavior and physics using the supplied simulation step. |
| `render_world(clock, drift)` | Update time-based visual motion and depth. This can run multiple times per simulation step. |

A custom shot picker that bypasses the default picker should return `report(point, kind)` once it has resolved the hit. The default `super(point)` already calls it. This keeps scenery listening on early returns such as the rooftop jars. Set the optional `yard` position for a distant reply to the first report. Use the stage clock for delays so pause holds them and retry clears them.

Use `get_parent().publish("switch.open")` from a direct component to add a condition. See [the pennants](src/props/festoon.gd) for a self-contained example using the same links for drawing, picking and falling. Actors and props remain independent of the UI.

For regression tests, instantiate the main scene, set `persistent = false`, add it to the tree, disable automatic processing and call `_process(1.0 / 60.0)` for each simulated frame. Check both intended and unintended shots. Use [the touch harness](tests/screen.gd) for magnification, simultaneous input and replay.

## Checking light and rain

Give each breakable fixture a single power state. Update the cast, shadow, wet image, air and rain before presenting the frame, including when the clock is paused. Use the same transformed centre as the visible lens. Keep shop, street, vehicle and hotel circuits independent. A moving ripple can distort what it reflects but must stay inside its surface.

For a new mission, include a test at a fixed clock with one light removed. Check a nearby receiver and an area beyond the light’s reach. Repeat after reset. The Android workflow runs both pixel suites on Mesa OpenGL ES 3.0 at 1600 × 900. In a graphical Linux session, run them locally with the following commands.

```sh
godot --headless --script tests/ferry_light.gd
for test in wet_lights tokyo_light; do
  LIBGL_ALWAYS_SOFTWARE=1 MESA_GLES_VERSION_OVERRIDE=3.0 godot --audio-driver Dummy \
    --rendering-driver opengl3_es --resolution 1600x900 --script "tests/$test.gd"
done
```

Check the moving scene on a phone too. The software renderer can catch shader and lighting regressions, but cannot establish mobile frame pacing or thermal performance.
