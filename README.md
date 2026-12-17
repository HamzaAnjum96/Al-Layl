# Al Layl

A fixed-camera 2D puzzle game set on a moonlit quay. Watch the carrier, the people crossing your sightline and the escape routes. The first shot alerts the crowd. How they react depends on where they are and what is still standing.

## Play

Open `project.godot` in Godot 4.6.1 and press F5. Use the arrows in the upper right to switch contracts, then **Begin**. The briefing holds the mission clock. After launch, the exchange runs on its own.

| Contract | Objective |
| --- | --- |
| The Last Ferry | Prevent the sealed letter from leaving the quay. Everyone must survive. |
| Blackout | Wait for the buyer to take the letter, then darken both sides of the arch. Keep the letter intact. |

| Control | Touch | Desktop |
| --- | --- | --- |
| Aim | Tap the scene or drag | Click, drag or use arrow keys |
| Zoom | Tap the dial to cycle 1×, 2× and 4× | Z, right click or wheel |
| Shoot | Large crosshair, also usable with a second finger | Space or Enter |
| Pause | Objective, pause icon or Android Back | P or Escape |
| Replay or mute | Pause menu | R or M |
| Change mission | Missions, then side arrows | Left and right arrows during briefing |

Zoom slows the action for precision. Pause holds the current shot, aim, magnification, weather, actors and soundtrack. Tap the same corner again or choose **Resume**. Switching apps pauses a live round until you resume. **Restart** and **Missions** ask before discarding a paused attempt.

Completed solutions and the mute setting persist locally. No account or network connection is needed.

## Make a mission

Use the **Missions** dock in Godot to duplicate a contract and its stage, edit a condition or marker, and playtest it independently. [The authoring guide](MISSIONS.md) walks through a new playable rule, object placement, testing and adding a draft to the campaign.

## Test

```sh
mkdir -p build
godot --headless --import
godot --headless --script tests/check.gd
godot --resolution 1600x900 --script tests/screen.gd
```

The simulation suite checks rules, targeting, reset and props. It also measures hand movement and tests the arch and moving car door at 30, 60 and 120 simulation steps per second. The second suite sends touch events to the viewport and writes frames into `build/`. It compares rendered pixels before pausing and immediately after resuming in two situations, with cargo in free fall and with rain falling over one broken lamp. On a Linux runner use `xvfb-run -a -s "-screen 0 1600x900x24"` before the last command. Both suites disable writes to player progress.

## Android

Install Godot 4.6.1 Android templates, JDK 17, SDK platform 35 and build tools 35.0.1. Set the SDK, JDK and a debug keystore in Godot's Android export settings. Keep signing keys outside the repository.

```sh
mkdir -p build
godot --headless --import
godot --headless --export-debug Android build/Al-Layl.apk
```

The preset targets Android 7 or newer on ARM64 with OpenGL ES 3.0. The GitHub build uses the existing application ID and signing identity. Al Layl Preview uses a separate package and signing key. The editor plugin and tests stay outside the APK.

## Artwork and audio

The skyline, weather, props and lighting are layered Godot scenes. The five performers share an articulated rig. Their wardrobe atlas and picking mask can be regenerated from [the source drawings](src/rig/source/tailor.py) using Python and Inkscape.

The music and effects are original syntheses. The Ogg files are included. Use `python3 tools/score.py` and `python3 tools/foley.py` with NumPy, SciPy and FFmpeg to regenerate them.

The Noto fonts use the [SIL Open Font License](art/OFL.txt). See [Godot's license](art/GODOT-LICENSE.txt) and [third-party notices](art/GODOT-COPYRIGHT.txt). The APK includes these notices.
