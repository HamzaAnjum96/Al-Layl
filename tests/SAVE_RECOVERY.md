# Save recovery

## Automated restart test

On Linux, import the project with Godot 4.6.1. From the project root run

```sh
godot --headless --script tests/save_file.gd
python3 tests/save_restart.py
```

The second command starts nine fresh Godot processes inside one temporary home. It uses the regular campaign, daily and control serializers. The test worker stops its own process with SIGKILL twice. The parent requires the expected return code and a successful checkpoint message. Any other crash fails the test.

| Interruption | Expected after relaunch |
| --- | --- |
| Primary staged, before rename | Keep the previous print and controls. Discard the staged write. |
| Primary renamed, mirror staged | Keep the new print and controls. Refresh the old mirror. |
| Primary missing on the next launch | Recover the same new generation from the repaired mirror. |
| Primary damaged, valid older temporary file present | Recover the committed mirror. Preserve the exact unreadable bytes as `.damaged`. |
| Primary missing and its repair blocked | Use the mirror in memory, including training progress. Repair on the next writable launch. |

Every read checks the Ferry discovery, grade and time, the daily best, the control layout and the flag that skips completed training. A temporary file is never treated as a committed save. With no valid committed copy, previously corrupt data may still require manual recovery. The test exercises process termination, without simulating a power loss or a hardware storage fault.

## Android check on a disposable test profile

Use the signed test APK on a dedicated test phone or emulator with a fresh, disposable profile. Keep all runs on the same UTC date. Record the device, Android version, build and timestamps. Use the launcher to reopen the game after each stop.

1. Begin training. Pause, mute the game and enable reduced flashes. Force-stop the app. Confirm that training is offered again and both preferences persist.
2. Ring the bell. Force-stop on the result screen before tapping Continue. The next launch should open the first campaign briefing.
3. Set a left-handed layout, enlarge the trigger and complete a campaign route. Record the print, grade and best time from the book. Clear the daily contract and record its best time.
4. Return to the launcher and force-stop the game. Reopen and compare the print, times, layout and training state. Repeat once after improving a grade. Check that the best grade and fastest time remain independent.

To stop only the app in the selected test environment, use Android Settings → Apps → Al Layl → Force stop. Alternatively set `QA_SERIAL` to the dedicated test device's serial and run

```sh
adb -s "$QA_SERIAL" shell am force-stop uk.co.emptylobby.allayl.street
```

For a debuggable test build, the following optional read-only listing shows the primary files and their mirrors.

```sh
adb -s "$QA_SERIAL" shell run-as uk.co.emptylobby.allayl.street ls -l files
```

Leave live saves untouched. Force-stop alone cannot target a particular filesystem operation. Use the Linux test to exercise the exact rename boundaries. Attach the Android observations separately from the headless results.
