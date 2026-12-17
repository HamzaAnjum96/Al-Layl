# Al Layl · The Last Ferry

An envelope changes hands on the quay. Keep it from leaving the harbor with three shots and everyone alive.

The round opens on a fixed view. Watch as long as you like before the first shot. The buyer will look for a way out once the crowd scatters. Lanterns, rigging, pottery, glass, the boat and the car all react to hits. Replay to find both endings.

## Controls

| Action | Touch | Desktop |
| --- | --- | --- |
| Aim | Tap the scene or drag | Click, drag or use the arrow keys |
| Cycle 1×, 2× and 4× | Magnifying glass | Z or right click |
| Fire | Large crosshair, including with a second finger | Space or Enter |
| Brief and pause | Objective, pause button or Android Back | P or Escape |
| Restart or mute | Pause menu | R or M |

## Run the game

Open `project.godot` in Godot 4.6.1 and press F5. The landscape canvas is 1600 × 900. The Compatibility renderer uses OpenGL ES 3.0 on Android. The game runs offline.

```sh
mkdir -p build
godot --headless --import
godot --headless --script tests/check.gd
godot --resolution 1600x900 --script tests/screen.gd
```

The first suite checks the round, actor reactions, hit detection and reset behavior. The second requires a display, sends touch events through the viewport and saves frames in `build/`. On a Linux runner use `xvfb-run -a -s "-screen 0 1600x900x24"` before the last command.

## Build for Android

Install the matching Android export templates, JDK 17, Android SDK platform 35 and build tools 35.0.1. Configure the SDK, JDK and a debug keystore in Godot's Android export settings. Keep signing keys outside the repository.

```sh
mkdir -p build
godot --headless --import
godot --headless --export-debug Android build/Al-Layl.apk
```

The preset targets ARM64. The repository build keeps the existing Android application ID and signing identity. A separate preview uses its own package ID and key.

## Art and sound

The harbor, characters, lighting and props are drawn in Godot with layered geometry and shaders. The score and effects are synthesized from notes and seeded noise. The Ogg files are included. Run `python3 tools/score.py` with NumPy, SciPy and FFmpeg to regenerate them.

The Noto fonts are covered by [the SIL Open Font License](art/OFL.txt). See [Godot's license](art/GODOT-LICENSE.txt) and [third-party notices](art/GODOT-COPYRIGHT.txt). All three notices are bundled in the APK.
