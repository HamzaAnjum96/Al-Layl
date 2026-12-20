# Al Layl

Four fixed-camera 2D puzzles. Stop a letter leaving the quay, guide a courier past rooftop searchlights, identify a smoker across a New York avenue and follow a Tokyo courier to his two associates.

## Play

On a fresh install, tap the opening case to practise at **The Bell Tower**, or choose **Skip training**. The porter's route, the urn and the suspended hammer respond to the same controls as the campaign. Replay from **Contracts → Training**. Practice has two solutions and never changes your campaign record.

A decisive shot briefly turns the scene into black silhouettes on white, then monochrome with red accents. Choose **Reduce flashes** on the briefing or pause screen to disable the white frames and the full-screen muzzle flash. The setting carries across sessions. Tap the scene to dismiss the effect. The pause button still freezes it.

On Android phones with a vibration motor, **Pause → Haptics** controls feedback. You feel a short recoil, two extra taps on contact and a longer pulse at the result. Pausing or switching away cancels the current pattern. The setting carries across sessions.

Choose **Pause → Controls** to move the trigger and lens to your left hand, enlarge the trigger, or switch from 60 fps to 30 fps to save battery. These settings are stored separately from your campaign progress.

**Scope sway** is off by default. Turn it on for a gentle breathing motion at 2× and 4×. Hold **Steady** with your other thumb or hold **B** for up to three seconds. The ring drains while you hold, then fills as you recover. At full depletion the clock symbol lasts 2.4 seconds. The wide view stays still.

Open `project.godot` in Godot 4.6.1 and press F5. Open **Contracts** to browse the four illustrated missions and their clues, or use the arrows to switch briefings. Choose **Begin** to read a short dispatch the first time you play each contract. Tap to dismiss it and start the clock. Replays go straight into play. Each new solution earns a seal. There are twelve to discover.

| Contract | Objective |
| --- | --- |
| The Last Ferry | Prevent the sealed letter from leaving the quay. Everyone must survive. |
| The Crossing | Cover the courier at night. Take out the watchmen, break the searchlights or distract the guards with shattering clay. Keep the courier alive. |
| [Five Thousand Windows](NEW_YORK.md) | At the Marlowe in New York, find and kill the smoker. Spare the other guests. |
| [Neon Rain](TOKYO.md) | Follow the red case, identify two contacts and take out all three before they escape. |

| Control | Touch | Desktop |
| --- | --- | --- |
| Aim | Tap the scene or drag | Click, drag or use arrow keys |
| Zoom | Pinch or tap the dial for 1×, 2× and 4× | Z, right click or wheel |
| Shoot | Large crosshair, also usable with a second finger | Space or Enter |
| New York | Case file to pause, room grid to jump while zoomed | Click the same controls |
| Pause | Objective, pause icon or Android Back | P or Escape |
| Photo mode | Pause, tap Photo mode, pinch up to 4× and drag to frame. Tap to return | H while paused, wheel to zoom, drag to frame, click to return |
| Replay or mute | Pause menu | R or M |
| Change mission | Contracts or the side arrows | Left and right arrows during briefing |

At 2× and 4× the lens follows the depth of the subject under the reticle. Moving people and vehicles cross the focal plane. The wide view and Photo mode keep the whole scene sharp. Zoom slows the action for precision. Pause holds the current shot, aim, magnification, weather, actors and soundtrack. Tap the same corner again or choose **Resume**. Switching apps pauses a live round until you resume. **Restart** and **Contracts** ask before discarding a paused attempt.

A red cross warns of a protected person at the harbor or on the rooftops. In New York the reticle stays neutral. Use the case file, observe the guests and check the cigarette. Visible people can be hit, including the deckhands and passengers behind glass. A wrong shot shows the reaction before the failure screen. The harbor timer counts down to a quiet escape. Once the alarm sounds the carrier chooses a route and may leave sooner. The trigger ring shows recovery between shots. An early press during recovery cannot fire later.

After a win, **Next** opens the following briefing. Replay any contract to discover other solutions. The game saves solutions, preferences and Grey’s last room locally. Each replay puts him at a different window. On the next launch it opens the first uncleared contract, or the book if all four are clear. No account or network connection is needed.

### Prints and grades

Tap an earned print in **Contracts** to see its illustration, your best grade, your fastest mission time and any feats you’ve earned on that route. A lead beneath the print hints at a remaining solution. Undiscovered prints stay blank. Earlier saves unlock their prints immediately. Replay those routes to record a time and grade.

Each campaign win earns **S** for finishing within the route’s shot allowance, **A** for one extra shot or **B** for two or more extra shots. Broken seal and Smoke break allow one shot each. Each Neon Rain ending allows three. The other routes allow two. Grade and fastest time are saved independently, so experimenting on a replay can never lower your best grade. The Crossing awards *Nobody noticed* only if the courier never entered either beam.

### Daily contracts

Open **Contracts → Daily** for a challenge that changes at midnight UTC. The date and both modifiers appear above the briefing. Pause shows the active modifiers. Returning from Training restores the same deal. Everyone gets the same hotel rooms or Tokyo route that day, even after a retry. The 2× limit applies to photos too. Double speed changes the action and mission clock together, while the menus and scope controls stay at normal speed.

Daily solutions and best times are saved on the device in `user://layl_daily.cfg`. The twelve campaign seals, room rotation and Tokyo history are separate. Choose any of the four regular contract cards to return to campaign play.

A completed or deliberately skipped lesson stays complete. Changing preferences during an unfinished lesson no longer ends it. Campaign, daily and control files use separate verified writes. A missing or damaged primary can be restored from the adjacent `.bak` copy. A damaged original is retained with a `.damaged` suffix. A legacy save with no usable copy may require manual recovery.

### Listen for the music

The market steps, the ledge under the striped awning and the pharmacy display each have a working radio. Pan past one while zoomed in and listen for the direction of the melody. A hit stops the music and draws the same attention as a shot into the scenery. The weather and the pursuit rhythm carry on. In Tokyo, look for the turntable on the ramen counter.

## Make a mission

Use the **Missions** dock in Godot to duplicate a contract and its stage, edit a condition or marker, and playtest it independently. [The authoring guide](MISSIONS.md) walks through a new playable rule, object placement, testing and adding a draft to the campaign.

## Landscape framing

On taller tablets, Tokyo extends the skyline and near road vertically to show the bridge and all three meeting floors at 1×.

All four contracts place their clues and starting marks within 1600×900. A wider phone reveals the rest of the pier, rooftops, avenue and rail line. At 19.5∶9 the camera sees 1950×900, at 21∶9 it sees 2100×900. The aiming surface covers the whole scene. Display cutouts and gesture bars move the HUD and its touch targets together. Recompute the field, scope and safe area whenever the display changes.

## Test

### Measure frame times on a phone

Open **Contracts**, hold the **Contracts** heading for two seconds, then release. Choose **Run test**. Keep the game in front. Pause or Android Back cancels the run and discards partial results. The test uses temporary progress and returns to the book with the original campaign or daily briefing selected.

The camera runs each scene at 1× and 4×. At 1× it shoots a lantern on the quay, the western searchlight, a hotel transformer and the Tokyo power line. At 4× it follows the sedan lights and deckhand, the watchman, a row of suites and the ramen counter. Check whether the glass stays distinct from its glow and whether the deckhand stays in front of the headlight haze.

Each view skips 36 warm-up frames and measures 300 consecutive frame intervals in milliseconds. The simulation advances one 60 Hz step per draw to keep the work identical across displays. The results include the median, the 95th percentile and the mean of the three slowest frames. The clock includes display pacing and the selected frame limit. Choose **Run again** to compare under the same conditions. The last column shows the largest percentage change among the three measurements for each view. Amber flags changes above 5%. Screenshot the card to keep it. Android also writes one JSON line per completed view to logcat under `AlLaylBench`.

### Automated checks

```sh
mkdir -p build
godot --headless --import
godot --headless --script tests/check.gd
godot --headless --script tests/benchmark.gd
godot --headless --script tests/aftershot.gd
godot --headless --script tests/room_motion.gd
godot --headless --script tests/daily.gd
godot --headless --script tests/motion_rates.gd
godot --headless --script tests/prop_contacts.gd
godot --headless --script tests/tokyo_street.gd
godot --resolution 1600x900 --script tests/screen.gd
godot --resolution 1600x900 --script tests/planes.gd
godot --resolution 1600x900 --script tests/skyline.gd
godot --resolution 1600x900 --script tests/new_york.gd
godot --resolution 780x360 --script tests/squint.gd
godot --headless --script tests/tokyo_routes.gd
godot --resolution 780x360 --script tests/tokyo.gd
godot --resolution 780x360 --script tests/options.gd
godot --resolution 1024x768 --script tests/options.gd
godot --resolution 780x360 --script tests/phone.gd -- --left-hand
godot --resolution 1600x900 --script tests/tokyo.gd
godot --resolution 1600x900 --script tests/marlowe_print.gd
godot --resolution 1600x900 --script tests/marlowe_relief.gd
for size in 640x360 780x360 800x360 840x360 2340x1080
do
  godot --resolution "$size" --script tests/phone.gd
done
```

The simulation suite checks rules, targeting, reset and props. It also measures hand movement and tests the arch and far-side boarding at 30, 60 and 120 simulation steps per second. The aftershot suite follows the birds, lights, disturbed water and delayed sound across shots, pause and retry. The screen suite sends touch events to the viewport and writes frames into `build/`. It compares rendered pixels before pausing and immediately after resuming with cargo in free fall, rain falling over a broken lamp and an active searchlight lock. It solves the first six paths. The skyline test compares window addresses against GPU output and checks hits on the moving tug and its reflected lights. The New York test plays all three hotel solutions and checks touch controls, pause, wrong-room shots, obstructions and the sliding fire escape.

The motion tests compare the same hands, heads and carried objects at 30, 60 and 120 simulation steps per second. The room test follows the sash and telephone and probes the visible edges of handheld objects. The contact test checks when a case, newspaper and cup meet the ground or counter. Regenerate these three sounds with `python3 -m tools.prop_foley` and reimport in Godot.

The controls test plays all twelve solutions with scope sway enabled. It uses the large left trigger at 30 Hz and the standard right trigger at 60 Hz, with a simulated display cutout. It checks the touch targets, pause, recovery and saved preferences. Frame caps are limits, and device frame times depend on hardware.

The exit review tracks the full cast before camera zoom and saves `build/lanes-1x.png` and `build/lanes-4x.png`. The green line marks the original foot line and the gold line marks the first pose’s height. A separate fixture checks that a full exit permits a new plane, while a crouch, an occlusion or a change in zoom keeps the previous plane.

The squint test renders the first three contracts across the full 780×360 display. It checks local grayscale contrast around the letter, ropes, guards and other targets. Inspect `build/squint-*.png` alongside `build/ink-*.png` from the touch run. The contrast checks are a regression aid. Device timing and readability still need a handheld review.

The phone suite simulates an asymmetric cutout and gesture bar, checks the outer edges for letterboxing, exercises touch and zoom and wins the first three contracts. The Tokyo suite checks identification, all three shot orders, the escape timer and street interactions, including shots through broken glass. The Marlowe print test measures pier flames, wall highlights and desk-lamp colour. See [camera review](NEW_YORK.md#camera-review) for repeatable motion captures.

For rendered tests on a headless Linux runner, prefix the Godot command with `env LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a -s "-screen 0 2400x1080x24"`. All suites disable writes to player progress.

## Result prints

On a standard campaign win, **Share** opens the Android chooser with a 1200 × 900 PNG. The print uses the city art, contract name, solution title and grade. It leaves out the route description, player data and device information. The app grants read access only to the selected image. On desktop, **Save card** writes a copy to Pictures.

## Android

Install Godot 4.6.1 Android templates, JDK 17, SDK platform 35 and build tools 35.0.1. Set the SDK, JDK and a debug keystore in Godot's Android export settings. Keep signing keys outside the repository.

```sh
mkdir -p build
godot --headless --import
godot --headless --export-debug Android build/Al-Layl.apk
```

The preset targets Android 7 or newer on ARM64 with OpenGL ES 3.0. The GitHub build uses the existing application ID and signing identity. Al Layl Preview uses a separate package and signing key. The editor plugin and tests stay outside the APK.

## Weather and optics

**The Last Ferry** has silver rain, low mist and moonlight. **The Crossing** catches the rain in two searchlight beams. Their reflections move with the guards, turn red on alert and vanish individually when a lamp goes out. The courier’s heels and stray shots break the water on the roof. **Five Thousand Windows** looks across a rain-soaked New York avenue at the Marlowe. The 6×3 directory covers all 18 street-facing rooms. All six windows on each floor face the camera squarely, set back behind projecting stone lintels. Panning changes the visible walls and ceiling behind each desk. The alley wall has no windows: a fire escape climbs it past steel doors, and a caged bulb hangs over the kitchen door. The alley between the hotel and the pharmacy on the right holds two transformers. Either one can knock out the entire hotel. The telephone junction box has a separate supply. Ordinary glass cracks without cutting the lights. Breaking a lamp or sign changes its reflection on the pavement.

**Neon Rain** follows a red suitcase through a Tokyo railway district. The courier alternates his approach and changes both contacts on replay. Rest the reticle on each greeting until the gold seal appears. The case file holds your observations. The [Tokyo guide](TOKYO.md) covers the escape, shot orders, lighting and street interactions.

The quay and rooftop stages each share one [64×36 light map](src/lighting/light_map.gd) across its actors, props and airborne effects. The map follows moving fixtures and searchlights. A struck lamp stops contributing on the same frame. The three soft halo textures ship with the game. Rebuild them with `godot --headless --script tools/halos.gd`, then reimport.

All four contracts sample the [same travelling gust](src/air/breeze.gd) at each attachment point. The wind reaches the right side first. Heavy fabric and steam lag behind. Shoot the ties of the silk pennants on the ferry mast or above the eastern tower and follow them to the water or rooftop. The camera can move while photo mode holds the gust still.

A shot at the chain above the dhow’s lantern drops it over the side. Its reflection moves with the flame until it touches the water. A hit through the glass breaks it in mid-air. The silk merchant’s awning on the western rooftop has seven panels. Cut one and its neighbours keep moving in the wind. On the Marlowe, the ends of the marquee have separate circuits. The centre feeds the entire sign. Watch the pools of light on the pavement to see which lamps still have power.

The rain is a single mesh of streaks. Its shader samples each working lamp and the sedan headlights per drop. The quay reflects the moving cast, suspended loads and the open gate in a narrow render strip. Footfalls, tyres and dropped cargo break up the surface. Rain around the rim of a magnified scope refracts the scene without crossing the aiming point. The weather, sight and splash animations use the round clock, so they resume on the same frame after pause.

The Marlowe uses a [night lens](missions/new_york/night.gdshader) that scatters light from the current frame. Four layers of towers recede into mist. [Lamp glow](missions/new_york/lamplight.gd) falls behind pedestrians and the train. The [Queens local](missions/new_york/street_train.gd) picks up the changing colours of the windows, marquee and pharmacy sign as it crosses the block. The [cab paint](missions/new_york/taxi_coach.gdshader) reflects light from the canopy, the hanging river lamp, each headlight and the storm. Puncture either tyre to hear the air escape and watch the suspension drop. Each tyre holds its own damage until retry.

The first shot disturbs the neighbourhood. On the quay and rooftops, watch for birds scattering and shutters opening across the water or behind the bridge. In New York, pigeons leave the elevated line, lights come on across the river and someone pulls back a curtain above the pharmacy. A dog answers from offscreen. These details preserve the nine solutions across those three contracts.

Watch the alley as the ladder drops. A hit anywhere on the fire escape's steel, from the slide up to the gooseneck over the parapet, releases it once. The ring carries to rooms 206, 306 and 406 and the pedestrians below. At the river, follow the steam tug below the bridge and try hitting its running lights individually.

The brass ring beside the objective counts down the quiet approach. The trigger ring shows when the next shot is ready. A red cross warns when a protected person blocks your shot.

## Artwork and audio

The skyline, weather, props and lighting are layered Godot scenes. Repeated static shapes use [indexed vector batches](src/batch/plane.gd) so zoom preserves their outlines. The five harbor performers share an articulated rig. Their wardrobe atlas and picking mask can be regenerated from [the source drawings](src/rig/source/tailor.py) using Python and Inkscape.

The moving scarf is drawn in `src/cast.gd`. The envelope uses `src/actors/seal.svg`. The quay and skyline use separate layers, with the paper grain anchored to the stage. The lamp, basket and crate share the paint routines in `src/props/body.gd`. Pottery uses the same contours for drawing and picking, including the open spaces in its handles.

After editing the cast, rebuild the artwork and the picking mask together. The simulation suite checks the entire mask against the new atlas.

```sh
python3 src/rig/source/tailor.py
godot --headless --script src/rig/source/mask.gd
godot --headless --import
godot --headless --script tests/check.gd
godot --headless --script tests/aftershot.gd
```

The music and effects are original syntheses. The Ogg files are included. Use `python3 tools/score.py`, `python3 tools/foley.py`, `python3 tools/echoes.py`, `python3 -m tools.synth_city`, `python3 tools/scope_sound.py` and `python3 tools/shot_sound.py` with NumPy, SciPy and FFmpeg to regenerate them.

The Noto fonts use the [SIL Open Font License](art/OFL.txt). See [Godot's license](art/GODOT-LICENSE.txt) and [third-party notices](art/GODOT-COPYRIGHT.txt). The APK includes these notices.
