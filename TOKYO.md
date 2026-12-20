# Neon Rain

The fourth contract follows a courier across a rainy Tokyo block. He carries a red case and wears a red scarf. He has two associates among the six people upstairs. Other people in the street and ramen shop are civilians.

## Playing the contract

1. Watch the bridge or the foot of the stairs. Follow the courier to a meeting. He bows and lifts the case. His contact shows a brass seal with red lacquer. Watch the courier touch its rim with his free hand.
2. Rest the reticle on the greeting for 0.30 seconds at any zoom. A gold pin stays on the contact and the case file records their appearance and floor. The courier repeats his route if you miss a greeting.
3. Identify both contacts within 90 seconds. The case file pauses the entire scene. Use it to review your observations and choose an order.
4. After both identifications, the first shot starts the escape. It takes about 6.6 seconds for a runner to get through the stairwell door. Take out all three in the same attempt. Use the wide view to change floors quickly.
5. The courier's position in the order determines the seal. Earn **Head of the ring** for first, **Between two fires** for second and **Last man standing** for last. Either order of the two associates works.

A civilian hit, an early takedown, an escape, running out of ammunition or reaching the deadline ends the attempt. Shots against scenery before both meetings disturb the neighbourhood and spend ammunition. A missed shot after identification starts the same escape as a hit. Shooting again never restarts the pursuit.

## What can change the chase

Three copper valves run beside the stairwell. Look for a small wisp of steam where each landing meets the inn. After identifying both contacts you can spend a round to rupture a valve. Anyone still running toward that particular door checks their stride for 1.6 seconds. The timer tracks the earliest remaining escape. Other exits stay clear, a second hit on a broken valve does nothing and the 90-second mission deadline still applies.

Try a run in which the first associate waits upstairs while the courier meets the second downstairs. Open the upstairs valve, take the two downstairs first and return to the first associate. A fifth round gives you room for one miss.

## Replay and staging

[The itinerary](missions/tokyo/itinerary.gd) alternates the approach between the bridge and the street. It chooses one associate per floor from two different floors. It excludes both contacts from the last attempt and changes the ordered floor route. There are 24 ordered pairings and two approaches. [The profile](src/runtime/record.gd) stores the last played route when an attempt starts.

[The network](missions/tokyo/network.gd) records sightings, irreversible hits and individual departure times. The stage and the [contract rules](missions/tokyo.tres) resolve outcomes together. The three previous Tokyo seals belong to the former exchange puzzle and remain in the settings file. The new contract reads its own three keys. The other three contracts retain their records.

[The cast](missions/tokyo/person.gd) has fifteen articulated adults. The courier walks the same side elevation as the stair flights without changing size. People can cross a boundary behind a jamb or walk offscreen. The same transformed triangles and clipping planes govern drawing and picking. Clear umbrella fabric lets a visible person take the hit first. The solid red canopy, the case and the hidden space under the counter have their own coverage.

The two outside diners turn toward their bowls. The clerk sits square to the counter, with his right arm free to raise the cup. Their hips stay on the seats and their soles rest on the floor or the brass rungs. The first report sets one clock for the counter. Each diner takes cover on a different beat. The near sleeve stays in front of the body throughout the lift. The brass hoop of an occupied stool can be hit through a gap between the shoes. The guest pulls the resting foot clear and sets it back while the supporting shoe stays planted. A shoe in front of the rail takes the shot first. A second nearby impact makes the guests flinch away with their shoulders. The feet, set-down cup and original cover clock stay in place. At the right seat, the palm follows the crown even as the worker peeks out. Keep the seat, rung and service lip aligned with [the counter](missions/tokyo/yatai.gd) when changing the furniture.

Each counter lamp paints a separate patch of lacquer and reflected light. To check the spill, break the middle strip while the outer strips stay live, then hit the other two. Watch the bevel, the shadow on the panels behind the guest and the metal just under the raised heel.

The cook moves the ladle from the stockpot to the service bowl. At 3.4 s the ladle should pour over the bowl at x = 1124. The steel ladle can spin free while the cook pours. Its turn follows where it was struck and the bar masks it as it drops. A shattered serving bowl leaves its former outline clear. The clerk lifts a tea cup around 2.1 s. Exposed ceramic breaks on a hit and a hand in front of the cup takes a body hit. The clerk returns the cup to the bar before shielding his ear. Breaking it frees that hand immediately.

Watch the tips of the chopsticks as the diners lift a bite. At 1× the clerk drinks first, then the guest in the scarf eats around 4.2 s and the worker in the cap around 6.6 s. Only one utensil reaches a mouth at a time. The lacquer can break separately from the hand. If the bowl is still intact the sticks rest across the rim during cover. Break the rim and the pair drops onto the bar. The reflection uses the same pose.

The motor coach runs with a single-arm pantograph. Its shoe tracks the straight copper wire while the upper cable sags between supports. The same splice produces a brief arc on selected trips. Reduced flashes disables the arc.

When a prop is released, the actor keeps one snapshot of both arms relative to the feet. The prop takes its own trajectory immediately. The fingers uncurl, then the elbow and wrist return to the moving pose. Keep that snapshot through subsequent reports. The street test samples the hand on the exact frame of release, checks a case dropped during a pivot and checks the tableware.

## Light and sound

- The [rooms](missions/tokyo/inn.gd) separate interior depth, actors, glass, rails and the lit eaves. Warm shoji, crimson karaoke and cyan washers provide the three visual addresses. A lamp can go out independently of its glass.
- The [scope](missions/tokyo/focus.gd) uses a small second viewport only when magnified. It redraws the real posed silhouettes and uses the screen mip chain already available for bloom. The railway plane follows the line itself: the trestle, both wires, the signal, the parapet, the roosting crows and each carriage in view with its collector share one depth. The sky seen through the lattice and under an empty line stays on the sky's plane. The reticle and the shot coordinates stay sharp. The unscoped view skips this pass.
- The [road](missions/tokyo/crosswalk.gd) receives individual light levels from the station, lantern, inn and restaurant. Its texture stays in street coordinates. Moving train lights, foot contact, ripples and broken lamps change the reflection.
- The [ramen counter](missions/tokyo/yatai.gd) plays the original instrumental *After the Last Train*. Shooting the player lifts the needle and silences the record. Rebuild it and the local foley with `python3 -m tools.tokyo_music`.
- Try the two supports on the bar sign, the paper lantern cords, a vending cabinet, platform lamps, a bicycle tyre and the stage spots. Each has an independent response.

- Lightning strikes far out over the bay on a fixed timetable: first at 23 seconds, then about every 31. Every third strike stays inside the cloud. Thunder follows 2.7 to 3.6 seconds after each flash. [The storm](missions/tokyo/storm.gd) sits between the cloud deck and the skyline, in open sky clear of the moon, the lamp post and the HUD. Reduced flashes leaves one slow, dim glow and no bolt. Between strikes, sheet lightning flickers inside the cloud deck about every ten seconds, with no bolt and no thunder. Its light spreads through baked cloud billows, and every third sheet sends a thin crawler along the cloud base. Sheets keep at least three seconds clear of any strike. They reach the street's wet edges and the scud more faintly than a bolt. The crossing's reflection moves under the sheet's own cell. Sheets are off with reduced flashes. A flash also leaves a cold streak of glare down the glass spire and the setback tower.
- Rain lands on everything open to the sky. [Rain contact](missions/tokyo/spatter.gd) throws a small crown wherever a drop meets the inn's roofs and rails, the stair roofs and handrails, the counter's tiles, the parapet, the truss and the carriage roofs. Each crown takes the colour of the nearest lamp, so a shot-out light also darkens the water around it. Water gathers along the deck's drip edge, falls across the mouth of the arcade and rings on the kerb. When lightning fires, every wet edge returns a thin line of cold light. Every splash is computed from the stage clock: a pause, a seek or a replay shows the same water. On the carriage roofs, a subtractive layer first dents the bright sheen where each drop lands, so the crown has something dark to rise out of. The contact sits just inside the roof's edge, on the train's depth plate, so it stays sharp when the scope focuses on the train. Nothing a player can shoot gets wet: the signal, the karaoke blade, the stair lamps, the collector and the crows' perch stay dry, though the perch gets wet once the crows have left. The 1× view draws only the flat contact flash, at a third of the density. The 2× and 4× views add the rising sheet and its beads.
- [Airliners](missions/tokyo/airliner.gd) work the bay on a timetable. Four seconds in, an arrival appears from behind the stair house and descends to the left with its gear down and its landing lights on. It crosses the moon at about 25 seconds. At 42 seconds a departure climbs out of the skyline, higher and smaller, and passes behind the tower. Both show the usual lights: red on the left wingtip, green on the right, white at the tail, a red beacon and a white double strobe. With reduced flashes the beacon and strobes swell slowly instead of flashing.
- The tall towers carry red [obstruction lamps](missions/tokyo/viaduct_city.gd) on their parapet corners, mast tops and rooftop plant. The tallest also have a pair partway down their edges. The lamps flash about thirty times a minute. Each flash swells, holds and fades, as on a medium-intensity red lamp. Two thirds of the city's lamps share one clock, so most of the skyline flashes together while the rest drift in and out of step. The older steady marker lights stay on between flashes. A lamp shows only where nothing painted in front of it would cover it, so none shines through the tower's lattice, the glass spire or a nearer building. With reduced flashes every lamp holds a steady half glow.
- Ragged [scud](missions/tokyo/viaduct_city.gd) drifts under the cloud deck, past the tower's top, the moon and the aircraft, with grey rain shafts hanging beneath it. It passes in front of the far city and behind the near towers. Each wisp is a soft band, shadowed on top and warm underneath from the city's light. Lightning lights it from behind. The layer is painted once and slides, repeating every five minutes or so, and it stops with the clouds when reduced flashes are on.
- An elevated [expressway](missions/tokyo/expressway.gd) crosses in front of the waterfront, seen under the catenary truss between trains. Near traffic heads west with its headlamps leading, and far traffic heads east: cars, station wagons, boxy vans, trucks with amber side markers and buses with lit windows. Each lane is painted once and slides along the deck at about 85 km/h, so a frame costs two transforms. Every vehicle trails a mist of spray off the wet road, lit by the deck lamps and red behind its tail lamps, and trucks and buses throw the most. The far lane's lamps streak the wet asphalt under it. A green direction sign hangs from a gantry, and white lamps light the wet carriageway and the delineators on the parapet. Lightning flashes in the wet road and along both parapets' tops.
- An original [video screen](missions/tokyo/billboard.gd) hangs on the tower under the crane. It shows a rain forecast with 雨, a soda advert and a koi pond, each held for six seconds. The programmes cross-fade, with a refresh line wiping down the panel, and each spills its own colour onto the facade and blooms past the bezel into the wet air. Through the scope the picture resolves into a grid of LEDs. At 1× the grid's mipmaps blend it into an even tint rather than stripes. A vertical hotel sign in pink neon hangs between the glass spire and the tower. Its glow lights the rain around it and the edge of the spire's glass, and one of its tubes stutters every few seconds. With reduced flashes the fades slow down, and there is no refresh line or stutter.
- [Steam](missions/tokyo/rooftops.gd) billows off a squat cooling tower on a near roof. Each puff is a lumpy sprite baked when the scene loads, lit warm from the streets below and cool from the sky. The puffs churn as they climb, then stretch and thin on the wind, leaning downwind clear of the screen.
- A station just out of shot plays one of two original approach phrases 2.4 seconds before each train. The phrase changes with the direction of travel. Rebuild the crows, the phrases and the thunder with `python3 -m tools.tokyo_street crows chimes thunder`.

The quiet wait across glass takes a cue from *Lost in Translation*. The passing train takes its rhythm from *High and Low*. All artwork and sounds are original.

## Street reactions

- The inn has twelve panes. The first shot leaves a star, the second drops that sheet onto the sill. A shot through the gap can strike the rear wall. The room keeps its light until a fixture is hit. Try the vase, pendant cord, microphone, clock, blind cord or any of the six washing machines.
- The street lamp and four stair sconces share a supply wire. Cut the chain to drop the lantern onto the wet street. Its light moves over the road and the rain, then goes out on the first splash. The lamp bounces and comes to rest. The stair sconces keep burning.
- The station signal, individual train lights and bathhouse sign are independent. The bathhouse shutter comes down when its sign breaks. The ramen counter has three lighting circuits, a stockpot, loose bowls and two empty stools. Try shooting an ejected drink can as it rolls.
- Rain, room shadows and glass highlights follow the local lighting. A passing train sends a glint through the facade. Use the valves, hanging lantern and street reflections to check that pause, replay and reduced flashes agree. Rebuild the steam release and broth sounds with `python3 -m tools.tokyo_street`.
- The first report also reaches the street. Three crows lift off the catenary truss above the tracks and call once. [The stray](missions/tokyo/stray.gd) on the left vending machine runs along both machine tops and leaps out past the edge of the widest phone view, so it never vanishes in sight. It sits in profile with its tail hanging over the lit glass, takes its edge light from the paper lantern, the sky and the cabinet (each dims when shot out) and gallops on jointed legs. While it waits it lifts its head to watch every train go over the viaduct. About every 23 seconds it shakes the rain off its head with its ears pinned back, and the drops fly off its face and crown, lit by the lantern and the sky, and fall in front of the machine. A dog answers from a yard behind the inn about a second later. A second shot restarts none of them and pause holds the delayed sound.

Watch the three guests when a second shot follows the first. The left guest grips the stool, the middle guest lowers a cup and the worker on the right covers a cap. Look for the glove against the dark peak. Above it, two shots crack and then clear the frosted cabinet door. The exposed bottles can now take hits. A direct hit on the extractor stops the blades separately.

Break a bowl to see pieces of the painted rim rebound on the service board. Broth runs over the lip and the broken edge picks up the surviving kitchen lamps. Cutting a lamp while the liquid is moving should change its colour without starting the spill again.

## Reviewing a frame

All four missions use 1×, 2× and 4×. The dial returns directly to 1× after 4×. A wheel or outward pinch stops at the maximum. Pause and select **Photo mode** to review the whole image without the HUD, scope, weapon or contact pins. Drag to compose and pinch or scroll to change magnification continuously between 1× and 4×. The guide disappears when framing starts or after 2.6 seconds. Use the device screenshot shortcut. Tap or press Back to return to pause, then resume to restore the same shot.

Check the approach with the train behind the courier, the moment a seal rises, and the alley after a lamp breaks. Look for the rim on the wet fenders, the pool of light behind each row of bottles and the reflected bulbs below the viaduct. Keep the far windows quieter than the three meeting rooms on expanded phone screens. The [night shader](missions/tokyo/night.gdshader) reuses the scene mip levels for diffusion. Its highlight curve keeps the red, green and blue channels separate so the warm and cool sources retain their colour.

## Lighting the rooms

The [room shader](missions/tokyo/inn.gdshader) lights the surfaces behind the six guests. Check the opening at 1× before adjusting the glow. The people and the case should read against the walls even when the lamps themselves are hidden behind a rail.

- Upstairs, the paper screens transmit warm light. The lattice interrupts it and the lanterns leave narrow reflections on the floor.
- The [karaoke beams](missions/tokyo/inn_beams.gdshader) occupy a single rectangle behind the performers. Three lamps share two circuits. A direct hit on one spot removes its shaft. Breaking a pane leaves the beams in place. Pause freezes the dust and reduced flashes holds the light steady.
- The laundry strips illuminate the wall and washer enamel. The shelf casts a shadow and the desk lamp lights the blinds across the partition.
- The seven [noren panels](missions/tokyo/noren.gd) above the counter catch the same gust as the scarves, lanterns and kettle steam. A low shot tears a hole you can aim through. Hit the top seam to release a single panel onto the counter. The fabric keeps falling if you fire again.
- At the [ramen counter](missions/tokyo/yatai.gdshader), switch off the centre light to see the change in the stockpot, steam and polished wood.

## Reading

- [The Level Design Book on lighting fixtures and light sources](https://book.leveldesignbook.com/process/lighting#fixture-vs-light-source)
- [Godot on light falloff, shadows and additive sprites](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)
- [Cyanilux on shaping and fading light shafts](https://www.cyanilux.com/tutorials/god-rays-shader-breakdown/)

- [Godot screen-reading shaders](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html)
- [Godot 2D lights and shadows](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)
- [LearnOpenGL on bloom](https://learnopengl.com/Advanced-Lighting/Bloom)
- [Sébastien Lagarde on wet surfaces](https://seblagarde.wordpress.com/2013/03/19/water-drop-3a-physically-based-wet-surfaces/)

## Verification

```sh
godot --headless --import
godot --headless --script tests/tokyo_routes.gd
godot --headless --script tests/tokyo_street.gd
godot --resolution 780x360 --script tests/tokyo.gd
godot --resolution 1600x900 --script tests/tokyo.gd
godot --resolution 1024x768 --script tests/tokyo.gd
```

The reaction test (`tests/aftershot.gd`) also covers the crows, the stray (including that every outline it paints triangulates and that its reach stays inside the bounds its exit checks use), the dog, the approach phrases and the storm. It also checks rain contact: the layer order, the same water for the same clock, splash sites inside their strips, no splash on a prop, the perch staying dry until the crows leave and the collector's base staying dry. For the airliners it checks the timetable, the crossing of the moon, the separation between the two aircraft, which way is up when flying west and the slow swell with reduced flashes. For the stray it checks that shaken drops never land on its body and that it watches the train. For the obstruction lamps it checks that each skyline plane flashes its own lamps, that most of the lamps share one clock, that none shows through the tower or the spire, that they stay on the rooftops and clear of the HUD, the flash rate and dark phase, and the steady glow with reduced flashes. For the scud it checks the layer order and that it repeats seamlessly over the widest view. For the expressway it checks the layer order, opposite directions, a seamless repeat over the widest view at either drift, the traffic count, that the deck and gantry stay in the gap under the truss, and that lightning flashes in the wet road and along the near parapet. For the video screen it checks its place on the tower's face, the hold and cross-fade of all three programmes, the reduced-flash behaviour and the neon's brief stutter. It also checks that the steam rises, leans downwind and clears the screen, that the glare follows only lightning, and that sheet lightning keeps clear of strikes, reaches the street faintly, moves the road's reflection to its own cell and stays off with reduced flashes. The rain-contact layer order now includes the subtractive dents under the train's splashes. The route test covers 288 combinations of contact order, approach and shot order. The street test checks interaction chains, lamp circuits, the lantern landing, pane breakage, cover and refire at the counter, case grip through a turn and a timed escape with a blocked landing. The touch test covers the case file, registration, replay, reactions, failure paths, zoom, the railway's focus depth (read back from the plate at the collector, the wires, the crows and the signal, and through the steel between trains) and all three seals. On a real phone, check the readability of the unmarked greeting at 1×, the focus pull and frame time at 4×, and the positional music on headphones and the built-in speaker.

## Wet street and light checks

The foreground puddles catch the train windows and two independent headlights. Clip both the emitter and the receiving pavement at the stair tower. Ripples move the sampled image while the building edge stays fixed. The sliver of road behind the bridge catches light from the far windows and a moving band of shadow. Keep the grate, piers and shop threshold out of that reflection.

The pedestrian reflections use one transparent 2048 × 192 strip. Each mirrored mesh pivots around its own foot line. The asphalt samples that strip with the displacement from the neon, rain, heel contacts and the two most recent impacts. Keep the character ink premultiplied and apply the water distortion once, after the triangles have been combined. The rail and road share the carriage window mask.

Each fixture contributes colour and direction on the actor’s current plane. Keep the local shadow, clothing, accessories and wet image on that same sample. After cutting one lamp, the remaining sources should still light the actor from their own positions. Check this under the stair lamp, next to the vending machines and at the counter.

Run the pixel comparisons in a graphical session with the compatibility renderer.

```sh
godot --audio-driver Dummy --rendering-method gl_compatibility --resolution 1600x900 --script tests/tokyo_light.gd
```

This freezes the clock, moves the train past the corner in both directions and compares the road by itself. It also checks the handrail after a coach window breaks, isolates the stair light on a coat and its reflection, and measures what a road shot changes in the reflected cloth. Upstairs it checks the stage beam, lacquer, shattered glass and replay. For the final composite, use photo mode at 4× to inspect the stair foot and at 1× to check the direction of the moving glints.

### The lounge and the red case

- Watch the singer through the left pane of the karaoke lounge. Her free hand rises on the longer note. The microphone follows the other hand, with its own grille and a grip covered by her fingers. A direct hit sends it spinning. A hit on the singer lets it fall. The upright microphone on the empty stage remains a separate prop.
- Either corner of the case can take a hit. The hand lifts with the handle, then the shoulder absorbs the swing. Repeated impacts add to the same movement. After the case lands, a corner strike tips it on the opposite foot and moves it across the ground. Chipped lacquer moves with the case in both the main view and its reflection.
- Run `godot --headless --script tests/tokyo_street.gd` for grip, hit order, rebound and replay checks. The route and the time allowed for the chase stay the same.

## Rain from the bay to the pavement

- Lightning over the bay reaches the crossing on the same frame. The reflection follows the position of the storm cell and breaks over ripples. The railway deck and covered curb stay in shadow. **Reduce flashes** gives the street the same soft rise and fall as the clouds.
- At 2×, follow a train in either direction. A darker wet patch makes the brief bright spray visible where large drops strike the roof.
- Look beside the vending machines for the copper rain chain. Water runs between seven cups and splashes at the foot of the chain. A single cup can be knocked loose. A second strike keeps the original arc intact.
- Each aircraft has a delayed engine sound. Listen in headphones as the low rumble follows the aircraft across the bay and falls back under a station call or thunder. The sound shares the pause state of the stage.
