# Five Thousand Windows

Contract 03 takes place across the street from the Marlowe Hotel in New York. Grey smokes at his window. Kill him and spare every other guest. The player has five rounds and 96 seconds on the mission clock. At 4×, 8× or 12× the world advances at 62% speed. The clock in the corner shows remaining simulation time.

## Staging conversation

This is an edited design dialogue from the production review. Each voice represents a discipline on the project.

**Director** — Can the first view hold the street, every guest floor, the roof tank and the sky? I want to choose a window before I zoom in.

**Cinematography** — Frame a narrow brownstone between the two jambs of the shooter’s open window. Leave room to see across the river. The local train can act like a moving curtain across the third floor. Give it a warning sound and make a shot stop at the carriage.

**Environment art** — One building gets to be bright. Set a green copper cornice over carved sandstone. Leave the water tank and chimneys in silhouette. Warm brass picks out the awning. Pair every clear window with a curtained side window. Both panes share a wall and a pool of light. Take out one of the four entrance sconces and watch its reflection disappear.

**Lighting** — A perfectly lit grid makes it hard to find a person. Leave some rooms empty, let others switch off, and put warm light behind the silhouettes. Hold the green of the desk lamp through a searchlight pass. A match should light a hand, a collar and the wall behind them.

**Puzzle design** — Let two rooms fit the description. Put a visitor in the right one first. It should take an observation to clear him. A player who misses a visit can try the phone, the floor circuit or another break.

**Character art** — Give Grey a swept crest, a white shirt with dark suspenders and a hand that carries a burning cigarette between rests. The visitor wears a fedora. Move the sash above the face so the flame stays in view. Keep the reticle neutral on both.

**Street and sound** — Cab yellow, a diner and steam from a grating carry the foreground. A short bell and the scratch of a match give the player cues when looking through the scope. Give the train its own audio channel so a shot cannot interrupt it.

**Playtest** — At long magnification, dragging from one corner to another costs time. Keep the sill at the waist and let the player tap any room in a directory. Show the current room and dead lights. Leave the identities for the player to work out.

## Field guide and spoilers

- Open **Case file** to pause and review the witness sketch. The two full suites have both a green desk lamp and a brass birdcage. Other rooms have one of those clues. Confirm Grey by his profile, suspenders and cigarette. Shooting the visitor or a civilian ends the attempt.
- **Smoke break** — The visitor crosses between 2.6 and 10.8 seconds. Grey first enters at 19.8 seconds, opens the window and lights up. A visit lasts 11.8 seconds. Uninterrupted visits repeat roughly every 16 seconds. A near miss sends him sideways out of view. Wait for another visit.
- **One last match** — Two small transformers sit just left of the lobby at street level. A shot to either cuts power to the entire hotel. Watch for the single warm light among the dark panes. If Grey is behind the wall he gives the visitor time to leave, then walks in. A flare peaks a few seconds later. A dark room can also bring out his match on a later visit.
- **A call for Mr. Grey** — Hit the blue switchboard to the right of the lobby while the suite has power. Follow the ringing line, watch who answers and wait for the cigarette if uncertain. The phone line still rings in a power cut, but Grey will need a match.
- The Queens local appears 14 seconds into the street loop, clears by 19.52 and repeats every 26 seconds. Street time includes time spent on the briefing. Grey's schedule begins on **Begin**. No one moves between visible planes.
- A new solution changes the room assignment on the next attempt. A failed attempt keeps the same address. Earn all three seals in any order.

## Scene construction

[The contract](missions/new_york.tres) owns the rules and optics. [The stage](missions/new_york/marlowe.gd) assembles a 1600×900 world. Keep the room centers, masonry, directory and sill heights aligned when editing geometry. The first row starts at (575,155). Four suites across and six floors down use a pitch of (116,85). The clear pane clips a 108×88 illustration at 60% scale. Its curtained neighbor starts 70 points to the right and measures 31×52.8. The doorway, clothes and furniture stay in the same plane.

At 1× the open casement frames the brownstone from the street to its rooftop water tank. Zoom to clear the near window frame. The scope directory shows the paired panes and centers the clear pane on selection. At 12× the clear pane occupies 778×634 screen points. A shot at the [curtains](missions/new_york/curtain.gd) breaks only that glass, disturbs the fabric and alerts the guest. The light, sash breeze, passing shadow and match reflect events in the same room. A shot through the clear pane uses the inverse scale to recover the local impact point. Actor drawing and silhouette picking share the same joint transforms. The shoe line sits below the sill. Only the visible upper body can take a hit. The flame lights the plaster and glass from its moving position in the hand.

Both [transformers](missions/new_york/service.gd) share a mains circuit. Its first trip turns off the hotel lights, sign, lobby and entrance sconces, cools the trim and removes the warm spill on rain, wet asphalt and passing cabs. Residents react at staggered intervals. Repeated hits leave marks without restarting the reveal. The train, city windows, streetlights and telephone line run independently. A retry restores the circuit and clears physical damage.

[The skyline](missions/new_york/skyline.gd) draws 5,000 addressable window cells on 39 facades in four mesh layers. Some are behind other buildings. Only the 24 foreground rooms run occupant and furnishing logic. The street takes hit priority over the rooms. A train can shield a guest. Breaking a light changes both the surface and nearby spill. A broken cage releases a bird. Static planes keep their geometry until damaged.

The authored cutouts, shaders and synthetic audio are original. Run `python3 -m tools.synth_city` from the project root with NumPy, SciPy and FFmpeg to regenerate the city sounds. Preserve the loop setting on the city bed.

## Reading and verification

- [Godot on 2D lights and shadows](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html) informed the painted light pools and local halos.
- [GPU optimization](https://docs.godotengine.org/en/stable/tutorials/performance/gpu_optimization.html), [custom drawing](https://docs.godotengine.org/en/stable/tutorials/2d/custom_drawing_in_2d.html) and the [CanvasItem shader reference](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/canvas_item_shader.html) informed the mesh layers, cached shapes and address checks.
- [The Three Clue Rule](https://thealexandrian.net/wordpress/1118/roleplaying-games/three-clue-rule) informed the independent ways to find and confirm the target.

Run the [rendered suites](README.md#test). The skyline test compares 1,000 CPU addresses with GPU samples. The mission test plays each solution and checks failed shots, window pairing, curtain damage, all five zoom stops, obstructions, pause, recovery, the room grid and the reset boundary. The 780×360 test measures both transformers, the switchboard, lamp, bird and match. Measure sustained frame time, heat, touch accuracy and audio on a physical Android phone separately.
