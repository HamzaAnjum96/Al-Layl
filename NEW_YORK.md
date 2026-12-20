# Five Thousand Windows

Contract 03 takes place across the street from the Marlowe Hotel in New York. Grey smokes at his window. Kill him and spare every other guest. The player has five rounds and 96 seconds on the mission clock. At 4× the world advances at 62% speed. The clock in the corner shows remaining simulation time.

## Staging conversation

This is an edited design dialogue from the production review. Each voice represents a discipline on the project.

**Director** — Can we see the entrance, every guest floor and a stretch of New York sky at once? I want to be able to choose a window before I zoom in.

**Cinematography** — Look across the avenue from under a steel trestle. Keep the river and moon on the left. Keep the facade square to the camera. Run the ledges level across all six rooms on each floor. Keep all the guests on the front elevation. The side wall has no windows. A fire escape climbs it to the roof, and the alley lamp throws its shadow up the brick. The local train cuts across the second floor. Give it a warning sound and make a shot stop at the carriage.

**Environment art** — Put a bright brass marquee over the revolving door. Pick out wet edges in the stone, let the iron escape go dark and leave gaps of closed curtain between guests. Follow the angle of each sill when you place the furniture.

**Lighting** — Let some rooms switch off. Keep the green of the desk lamp legible in the warm rooms. After an outage the match should light Grey’s hand, his shirt and the glass while the river lights stay on.

**Puzzle design** — Let two rooms fit the description. Put a visitor in the right one first. If the player misses a visit, there is time to try the phone, cut the mains or wait for the next break.

**Character art** — Give Grey a swept crest, a white shirt with dark suspenders and a hand that carries a burning cigarette between rests. The visitor wears a fedora. Move the sash above the face so the flame stays in view. Keep the reticle neutral on both.

**Street and sound** — The cab, umbrella, bellhop and steam should establish the size of a person on this street. Give the phone, approaching train and striking match different sounds so the player can follow events outside the scope.

**Playtest** — At long magnification, dragging from one corner to another costs time. Keep the sill at the waist and let the player tap any room in a directory. Show the current room and dead lights. Leave the identities for the player to work out.

## Field guide and spoilers

- Open **Case file** to pause and review the witness sketch. The two full suites have both a green desk lamp and a brass birdcage. Other rooms have one of those clues. Confirm Grey by his profile, suspenders and cigarette. Shooting the visitor or a civilian ends the attempt.
- **Dropped ember** — An exposed match or cigarette can take a shot. The falling coal lights the sill and its smoke drifts away. This spends a round and alerts Grey. His fingers still take a hit before any object behind them, and the smoke itself provides no cover.
- **Smoke break** — The visitor crosses between 2.6 and 10.8 seconds. Grey first enters at 19.8 seconds, opens the window and lights up. A visit lasts 11.8 seconds. Uninterrupted visits repeat roughly every 16 seconds. A near miss sends him sideways out of view. Wait for another visit.
- **One last match** — Look down the alley between the hotel and the pharmacy on the right. Two transformers stand in front of the fire escape. A shot to either cuts power to the entire hotel. Watch for the single warm light among the dark panes. If Grey is behind the wall he gives the visitor time to leave, then walks in. A flare peaks a few seconds later. A dark room can also bring out his match on a later visit.
- **A call for Mr. Grey** — Hit the metal junction box on the wall to the right of the lobby while the suite has power. Look for the twin conduits. The handset rattles on its cradle. Listen for the ring, watch who answers and wait for the cigarette if uncertain. The phone line still rings in a power cut, but Grey will need a match.
- **Rail signal** — The Queens local crosses floor 2 every 26 seconds, first appearing 14 seconds into the street loop. Break the green signal on the elevated line left of the hotel to hold future trains. A train already in the block keeps going. Street time includes time spent on the briefing. Grey's schedule begins on **Begin**. No one moves between visible planes.
- Each attempt puts Grey in a different window. The hotel shuffles rooms 201, 204, 303 and 404 and uses all four before reshuffling. The next group cannot start with the last room you played, even after relaunch. Only starting a round consumes a room. The other furnished suite is chosen independently from the three remaining addresses. Earn all three seals in any order.

## Scene construction

[The contract](missions/new_york.tres) owns the rules. [The stage](missions/new_york/marlowe.gd) keeps all 18 guest rooms in the central 1600×900. The service alley and the pharmacy sign fit inside that view too. Wider displays reveal more of the bridge to the west and the shopfront to the east. The directory has three rows numbered 4, 3 and 2 from top to bottom. Each row has six rooms facing the avenue. Tap one of the 18 cells while zoomed in. The alley side has no windows. A fire escape climbs it past a steel door on each guest floor, and a kitchen door faces the alley at street level. All four doors stay shut. The side has no directory entries or occupants.

The [viaduct](missions/new_york/viaduct.gd) carries the train on a riveted steel deck. Its posts are behind the cab and the pedestrians. The [Queens local](missions/new_york/street_train.gd) carries its own compartment lights. Its [steel, glass and wheel assemblies](missions/new_york/train_steel.gdshader) sample different amounts of light from the six second-floor rooms, marquee, river lamp, alley lamp and neon sign as the cars pass. Break the front or rear lamp and its reflection goes out. The cab and wet road catch the light of passing windows. Bridge traffic on the far bank has its own lights and moving reflections.

The [headlight](missions/new_york/rail_weather.gdshader) catches drops in front of the train and illuminates spray at the wheels. Look above the track at 4× to see carriage lights move across the third-floor glass. Opening a sash lifts the beads of rain with it. The passing reflection stays level. The shot result is still a blocked shot whether it strikes a window or the frame. The material at the point of contact determines the sound, shards or sparks. Ordinary cracks leave the lights on. Each new train arrives intact.

The river [lantern](missions/new_york/trestle.gd) swings from a riveted arm. Break its glass to turn off the warm glint on the steel. The cap and bracket take dents. A hit on the short chain drops the entire lantern, and its outline turns with it until it lands. Beyond the trestle, the suspension bridge and traffic lights reflect in the moving river. Shoot one of the bridge bulbs and watch its streak disappear.

A water tower, service yard and gate mark the far end of the [alley](missions/new_york/passage.gd). The hanging lamp lights the hotel return, transformer housings, opposite wall and pavement. The [pharmacy](missions/new_york/neighbour.gd) has four independently lit shop windows and a breakable red sign. Its lights and the alley lamp stay on during a hotel outage.

Hit any steel of the [fire escape](missions/new_york/fire_escape.gd) on the alley wall, from the slide to the gooseneck over the parapet, to drop the lower section. Further hits dent the steel. Water shakes off the rails and the steel rings against the stop. The landing startles 206, 306 and 406 and anyone near the mouth of the alley. The slide uses its own transform for aiming, including during the fall and the bounce. A shot between the rungs reaches the brick behind. The landing doors and the kitchen door only dent. The caged bulb over the kitchen door is on the hotel circuit and breaks once.

**After a shot** — Six [pigeons](src/air/roost.gd) perch on the river span. A shot or the first approaching train sends them above the frame in a single flight. Each bird stays on the track plane. The train runs while the case file is open, so the perch can already be empty when play starts.

A few dark apartments beyond the bridge light up at different times. Subsequent shots can wake other households while the first lights go out. A cracked dark pane stays dark. Upstairs at the pharmacy, a lamp comes on behind the grille and a curtain pulls back, then falls into place. Wide phones reveal the same reaction behind the front blinds. A dog answers once from the alley. These responses are independent of the guest list, hotel mains and telephone.

A hit inside a guest window knocks rain off that sill. The [droplets](missions/new_york/gutters.gd) follow the window plane, pick up the room's colour and pass behind the elevated train. A carriage that takes the shot protects the sill as well as the person behind it.

The [steam tug](missions/new_york/skyline_tug.gd) holds one course below the bridge. Cabin glass and portholes crack independently of its three navigation lamps. Watch the wake at 4× as the bow light passes under the towers. A lamp hit changes the reflection at the same point on the moving hull. Pause freezes the boat, its wake and its plume together.

The [avenue](missions/new_york/street_avenue.gd) separates the river rail, walkway, raised curb and wet road. The [taxi](missions/new_york/street_taxi.gd) sits in front of pedestrians. The cab blocks a shot only where its body covers a person. Exposed parts of a pedestrian still take a hit. Shots can nick the railing or pass between the bars. Hits on the pavement leave chips or disturb a puddle. On retry the rail and paving are clean again.

Both cab tyres can lose pressure. The front and rear have separate hit tests, air bursts and compression. A second shot on the same flat hits metal. The headlamps, tail lamp, roof sign, windows and body also react. Cut the hotel power and the amber reflection disappears from the front wing while the independent river lantern still lights the roof.

A shot between the headlights above the plate punctures the [radiator](missions/new_york/taxi_radiator.gd). Each lamp lights the escaping steam independently. Flatten a tyre during the spray and watch the new drops leave the lowered grille while the old ones finish their arcs. Repeated hits cannot restore pressure.

At the [entrance](missions/new_york/hotel.gd), the door's brass posts and glass take different hits. A hit jams the revolving door in place. The crack stays on the struck pane. On the upper floors, aim for the hanging gold cords in 403 and 205. Cutting a cord lifts the blind and leaves the glass behind it intact. Pause freezes the movement. Retry closes both blinds and repairs all the glass.

[Projection](missions/new_york/projection.gd) uses a constant scale across the front. The sills stay level and the 18 playable windows stay the same size from the river corner to the alley. Only the receding side uses perspective foreshortening. Both walls share the same corner. The [hotel shader](missions/new_york/hotel.gdshader) applies the same matrices to the cached geometry and interpolates masonry coordinates with perspective correction. The projection also sets the horizontal depth gradients used in [the common lens shader](missions/new_york/depth.gdshaderinc). A point moves by the camera drift times (7, 2) times its depth.

The [pavement mesh](missions/new_york/street_avenue.gd) splits where the depth gradient changes. The alley slope ends on a diagonal between the building line and the first row of feet. The flags at y = 765–777 share the walkers’ depth of −0.22. Across the kerb this changes linearly to −0.74 at the tyre line, y = 813. The cab, grate and rest of the asphalt hold that depth to the bottom of the frame. Pick impacts by reversing the same projection. Keep ripples on the road and align reflected highlights horizontally with their light sources.

Each 80×92 opening holds a 108×88 [room](missions/new_york/room.gd) just behind the reveal. Every frame, the room pose and its inverse update together. Curtains and glass use that pose directly. The guest and the furnishings each use a constant depth within it. Take the inverse of the current layer transform before checking a projectile against a pane, fixture or animated joint. Keep NPCs on their own plane until they have fully left view.

A shot to the [desk phone](missions/new_york/desk_phone.gd) sends the receiver bouncing in its cradle. A hit to the base knocks the brass dial loose. Neither rings the suite or cuts the incoming line. Aim for the junction box outside to place the call. During a call, a hit to the exposed receiver knocks it out of the caller’s hand. The fingers over the grip still take the shot.

Repeated shots near a guest extend the time in cover. A guest still rising turns back from the current height. A nearby report cannot rewind a prop already in free fall. A power cut during a call preserves the approach to the window. If Grey is already leaving, he finishes his exit before returning. The guest and Grey always cross the jamb separately.

Photo mode can change the world transform while the simulation is paused. On a transform change, update the clipping matrices for the room and the guest together. Apply the same rule to perspective-dependent street details and the lighting on the furniture in Tokyo. The tests pan a paused camera, move to 4×, then return to the original view without running the mission clock.

The [interior shader](missions/new_york/interior.gdshader) sends a ray from the glass into a box. Which surface it hits depends on the window's position in the viewport. The side walls trade places as a window crosses the lens. More ceiling shows on the upper floors. The guest's shadow and matchlight follow the same moving local coordinates. At 1×, the furniture recedes into the wall colour. At 4×, the five green desk shades and brass cages remain distinct. Changing a room's decoration never changes its address.

The stepped copper cornice, carved lintels and fluted piers cast shadows into the brickwork. Moonlight catches their wet edges. The fifteen pier cups have independent flames, damage and light falloff. Sills and the innermost two units of jamb catch room light. Rows of brick line up across the Marlowe’s corner. The longer face of each corner stone alternates between the two walls. On the return, the hotel shader traces the alley lamp past each rail, deck bar, brace and stair of the escape and widens the penumbra with the steel's distance from the brick. Brick whose ray never crosses the ironwork's box skips the test. Under the lowest landing an old painted sign reads HOTEL MARLOWE FIREPROOF. Its stems are cut heavy because the return foreshortens every width, and the paint lifts along the joints. Rust weeps from the escape's brackets and the cast-iron tie stars. Grease runs from the kitchen vent, where only a dull warmth shows between the blades.

The [masonry shader](missions/new_york/masonry.gdshaderinc) samples the wall in local building coordinates. The [packed relief map](missions/new_york/clay.png) carries two slopes, a clay tone with recessed joints and a separate mineral grain for the cut stone. Shallow blue light catches chips on the alley side. The caged bulb over the kitchen door warms the brick round it until the mains go off. Mipmaps soften mortar as it recedes. Regenerate the map with `python3 -m tools.masonry` using NumPy, SciPy and Pillow. Keep the import in data mode with mipmaps enabled.

Run `godot --resolution 1600x900 --script tests/marlowe_relief.gd` to check the contrast between courses at 1× and 4×. It aligns samples on two brick piers under opposing lens offsets to catch a texture sliding across the wall. With the rain clock held still, it also checks that the grate and asphalt move with the tyres during a pan. The separate facade print check limits bright hairlines and measures the size of the flame and green lamp clues.

Striking ordinary glass leaves a fracture and preserves the lighting and reflections. This applies to the guest rooms, pharmacy and skyline. A lamp shot needs to land on the fixture itself. Aim at the green shade, pendant or wall lamp in a guest room, or a bulb in the strip above the pharmacy windows. Breaking a bulb in that strip takes out its own bay. The red sign has a separate circuit.

Both [transformers](missions/new_york/service.gd) and the exposed feed share a mains circuit. Its first trip extinguishes the hotel’s rooms, lobby, kitchen bulb, sconces and marquee and removes their warm reflections from the avenue. Residents react at staggered intervals. Repeated hits leave marks without restarting the reveal. The train, bridge lights and telephone line run independently. A retry restores the circuit and clears physical damage.

[The skyline](missions/new_york/skyline.gd) draws 5,000 addressable window cells on 39 core facades. The wider view adds 3,294 cells on 37 more buildings using the same four mesh layers. The original buildings retain their IDs. Only the 18 front rooms run occupant and furnishing logic. A shot checks the hanging lamp, sidewalk, moving vehicles and service equipment before the hotel. A train car can shield a guest. A gap under the carriage leaves a clear line of sight. Hit the lamp chain to drop the light, nick the grille to vent steam or shoot a pedestrian’s prop to start a panic. The umbrella rides the wind past the left edge of the widest phone view. The cloth, hook, reflection and hit area share the same motion. Breaking a light changes its reflection. A broken cage releases a bird.

The lens and rain glow use the same source states as the playfield. The [night shader](missions/new_york/night.gdshader) reads three sizes of the rendered scene before the HUD is drawn. Small highlights on enamel and glass scatter more tightly than the door light. [Mist](missions/new_york/lamplight.gdshader) catches light in front of the rooms, behind the moving pedestrians. Gaps and shadows survive because the hotel shader checks each fixture independently.

The porter's suitcase pivots at the pavement as he lifts it. The reader lowers his newspaper and the two ends of the silk scarf catch the wind separately. Coat highlights and reflected figures sample the same four entrance sconces and marquee. Shoot individual lamps to see how much light comes from each side.

The [sash](missions/new_york/sash.gd) carries a cached [fracture mesh](missions/new_york/fracture.gd) for each hit. The chips and fine edges change colour with the room light, but their positions stay fixed on the moving pane. At 4× the cigarette gives two separate cues. Watch the ember brighten at Grey's mouth and the exhaled smoke slip past the narrower thread rising from his hand. A match casts a moving pool over his cuffs and shirt during the outage.

The authored cutouts, shaders and synthetic audio are original. Run `python3 -m tools.synth_city` from the project root with NumPy, SciPy and FFmpeg to regenerate the city sounds. Preserve the loop setting on the city bed.

For a 1× check, ring the phone and find the small amber pool at the desk. At 4×, follow the receiver out of the cradle and watch the cable bow between it and the base. Trip the building feed during the call. The lamp and brass highlights should cool as the guest lowers the receiver.

## Keeping light and impact marks in place

Build a projecting prop in wall coordinates and use the same visible triangles for aiming. Each triangle carries its depth at all three corners. On impact, interpolate the depth under the shot and subtract the current lens offset. The dent belongs to that piece of steel. It moves with the ladder through the bounce and follows the camera through a pan. The steel only needs fresh vertex lighting when it moves or a light changes.

The kitchen bulb, the alley lamp and the transformer indicators can fail separately. The kitchen light catches the near drum, the conduit bends and a small patch of wet pavement below the step. Its broken reflection uses the bulb’s depth, while the uneven surface stays on the street. Once the glass breaks, the metal cage still takes hits and its gaps are open. The vent takes a dent without dropping the ladder. A power cut lets the kitchen exhaust thin for 2.4 seconds before it stops.

## Camera review

Run `godot --resolution 1600x900 --script tests/alley_capture.gd -- "$PWD/build/alley"` for scope-free Photo mode captures at 1×, 2× and 4×. Compare the bracket shadows, the landing, the wet step and the vent before and after the ladder falls and the circuit trips.

Run these commands after import. Each pass advances the same simulation at 30 steps per second. Use the same script on both revisions.

```sh
godot --resolution 800x450 --script tests/marlowe_clip.gd -- "$PWD/build/clip"
ffmpeg -framerate 30 -i build/clip/A_%03d.jpg -pix_fmt yuv420p build/drift.mp4
ffmpeg -framerate 30 -i build/clip/B_%03d.jpg -pix_fmt yuv420p build/pan.mp4
godot --resolution 800x450 --script tests/marlowe_clip.gd -- "$PWD/build/clip" refire
ffmpeg -framerate 30 -i build/clip/C_%03d.jpg -pix_fmt yuv420p build/refire.mp4
godot --resolution 800x450 --disable-vsync --script tests/marlowe_clip.gd -- timing
```

A sweeps the aim across the whole street at 1× for four seconds. B pans along rooms 201–206 and back at 4× for five seconds. C holds the camera on room 401 at 4× and fires into the upper corners on frames 22, 58 and 94. Check for one startle, one continuous duck and three impacts. Timing mode skips image saves and reports the median and 95th percentile between rendered frames after a warmup. Report the renderer, resolution and device alongside the numbers. For the Android comparison, use the same handset, display refresh rate and 1× framing on both builds, with all 18 rooms in view. Record frame timing in Android Studio System Trace and inspect both cutout orientations.

## Reading and verification

- [Joost van Dongen on interior mapping](https://www.gamedeveloper.com/programming/interior-mapping-rendering-real-rooms-without-geometry) describes how to intersect a view ray with a room box.


- [Godot on 2D lights and shadows](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html) informed the painted light pools and local halos.
- [GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html), [custom drawing](https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html) and the [CanvasItem shader reference](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/canvas_item_shader.html) informed the mesh layers, cached shapes and address checks.
- [The Three Clue Rule](https://thealexandrian.net/wordpress/1118/roleplaying-games/three-clue-rule) informed the independent ways to find and confirm the target.

Run the [rendered suites](README.md#test). The skyline test compares 1,000 central and 810 outer addresses with GPU samples. The mission test compares the same frame of a passing carriage with the marquee lit and dark. It plays each solution and checks failed shots, level window rows, glass and fixture hit areas, moving masks, sidewalk props, curtain damage, all three zoom stops, obstructions, pause, recovery, the room grid and the reset boundary. The 780×360 test measures both transformers, the recessed telephone cabinet, lamp, bird, match, backlit silhouettes and tyre contrast. Measure sustained frame time, heat, touch accuracy and audio on a physical Android phone separately.
