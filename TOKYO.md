# Neon Rain

Contract 04 is a fifteen-second exchange in a fictional Tokyo shopping street. The two principals trust the pink fish as their signal. Everyone must survive. The first play should invite watching until the two hands meet.

## Blocking

| Mission time | On the street |
| --- | --- |
| Briefing | The weather and signs run. The exchange and train clock wait for Begin. |
| 0–8.37 s | The buyer checks his watch. The courier adjusts the case. A train crosses from right to left at 2.2–5.7 s. |
| 8.37–11 s | The pair close the gap and reach for the same handle. The return train crosses at 10.5–14 s. |
| 11 s | The grip changes. The objective becomes **Stop the car**. A blackout alone can no longer cancel the exchange. |
| 13–15 s | The buyer reaches the rear door along the shopfront, signals at 13.9 s and runs after the car as it rolls at 14.32 s. The shot window closes at 15 s. |

These are simulation seconds. Magnification slows time down to 62%. Pausing holds the entire simulation, including a falling billboard, the bolt and any shot in flight. The shopfront, nearer walkers, sedan and train stay on four distinct planes. All street contact points and their reflected images share a stable origin. Only distant architecture and the foreground frame drift.

## Three seals

- **Lights out**. Follow the supply from the fish down to the metal cabinet. Cutting it before the transfer takes out both arcade signs and calls off the deal. The kitchen stays lit. Shooting an individual tube leaves a dark chip in the glass.
- **Cloudburst**. Breach the rooftop tank. A jet loads the awning and spills over the lip. Water has to reach the case before the pair split at 13 s. The physical delay is 0.85 s. The case bounces and settles on the far pavement.
- **No way out**. Strike the barrier arm or its motor. It drops or stays locked across the exit. Alternatively, flatten both tyres on the black car. One flat slows it. Hitting the same tyre twice earns nothing. Either method earns the escape seal. A jam or second flat takes 0.68 s to settle, including on the last legal shot.

A visible person takes the hit before the round fails. The picker tests articulated triangles and lets shots pass through the clear areas of umbrellas. The case can deflect a shot. Panicked walkers remember their first reaction time. Shooting the steel support above the cinema poster cuts one cable at a time. The second cut inherits the first swing’s speed. Other interactive surfaces include the train, station glass, crossing lights, soda cabinets, kitchen lanterns, bottles, headlights and street water.

## Direction and implementation

The quiet wait across glass takes a cue from *Lost in Translation*. The train interrupts the image on a rhythm inspired by *High and Low*. The rooftop print for the fictional noir *雨の街* is original. The station carries a small mountain print. The cast, sound, glyphs and scenery were made for this game.

- [The stage](missions/tokyo/avenue.gd) owns the event order. [The contract](missions/tokyo.tres) owns the ending priorities, clues and timing. [The cast](missions/tokyo/cast.gd) shares the same deformed geometry between drawing and picking.
- [The signs](missions/tokyo/neon.gd) build retained tube meshes and damaged sections. Amber, pink and cyan are independent weights. The same three numbers drive the storefronts, rain, train, people, car, asphalt and hum. Saturated light in the [Tokyo lens](missions/tokyo/night.gdshader) comes from the current frame’s mip chain. Keeping the bright core separate from wider spill preserves shape through the scope.
- [The road](missions/tokyo/asphalt.gdshader) samples a small repeating noise texture at several scales. The roughness and curb joints stand still. Surface waves displace the coloured streaks. Mirrored actor geometry follows each foot, and interrupted highlights suggest moving water without tracing rays.
- The four-contract book and reticle use the existing HUD. The bolt, casing and aperture track the accepted shot’s recovery interval. Shot reports use a rotating close take plus a location return. Magnification attenuates the ambient mix and introduces breath and pulse.

### Technical reading

- [Godot · Screen-reading shaders](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html) explains mipmapped reads and the cost of additional screen copies.
- [Godot · 2D lights and shadows](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html) covers additive textures as a lower-cost alternative for illustrated pools of light.
- [LearnOpenGL · Bloom](https://learnopengl.com/Advanced-Lighting/Bloom) describes isolating bright energy and recombining it with the sharp scene.
- [Sébastien Lagarde · Physically based wet surfaces](https://seblagarde.wordpress.com/2013/03/19/water-drop-3a-physically-based-wet-surfaces/) informed the darker road, roughness changes and uneven reflection widths.

## Playtest

Run the following on a display that fits each requested resolution. The test writes stills under `build/tokyo-*` and checks both ways to strand the car, material hits, last-round reactions, the change of ownership, touch placement, zoom, replay, pause and safety.

```sh
godot --headless --import
godot --resolution 780x360 --script tests/tokyo.gd
godot --resolution 1600x900 --script tests/tokyo.gd
godot --resolution 1024x768 --script tests/tokyo.gd
```

On a physical phone, check whether a new player can trace the wire at 1×, follow the case at 4× and tell a locked arm from a normal train stop. Check rapid zoom changes on headphones and the speaker. Measure frame time and thermal behaviour through repeated rounds.
