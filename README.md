<p align="center"><img src="Resources/Icon.png" width="92" height="92" alt=""></p>
<h1 align="center">LayoutTap</h1>
<p align="center">Switch keyboard layouts as you press Space, before you release the shortcut.</p>
<p align="center"><strong><a href="https://github.com/geexup/LayoutTap/releases/download/v0.1.0/LayoutTap-0.1.0-macOS-universal.zip">Download for macOS</a></strong> · <a href="README.ru.md">По-русски</a> · <a href="https://github.com/geexup/LayoutTap/releases/tag/v0.1.0">Release notes</a></p>

LayoutTap is a small Mac menu bar app for people who start typing before the keyboard layout has caught up. It asks macOS to select the next input source on key-down. It never rewrites text.

**macOS 13 or later** · Apple Silicon and Intel · English and Russian UI · MIT

## Install

1. Download the [universal ZIP](https://github.com/geexup/LayoutTap/releases/download/v0.1.0/LayoutTap-0.1.0-macOS-universal.zip), unzip it, and drag **LayoutTap.app** to **Applications**.
2. Open LayoutTap. Choose **⌘ Space**, **⌃ Space**, or **⌥ Space** and turn on the switch. Enable at least two input sources in macOS first.
3. Try typing immediately after switching. The **Handled** counter increases when LayoutTap sends a successful switch request. Close the window with **Done** to keep it running in the menu bar.

**First launch.** Version 0.1.0 is ad hoc signed. It has no Developer ID signature or Apple notarization. macOS may block it. You can [build from source](#build-from-source) or review [Apple’s guidance for opening downloaded apps](https://support.apple.com/en-us/102445). Only approve an app if you trust its source.

While active, LayoutTap may replace the shortcut’s usual action, such as Spotlight. Choose **Pause** or quit from the menu bar to release it. System shortcut settings stay unchanged. Launch at login is optional and off by default.

## Try it

With ABC and Russian enabled, start in Russian. Press the shortcut, release it and immediately press the physical A key. Repeat ten times. You should see **aфaфaфaфaф**. Try the same test with LayoutTap paused if your system uses the same shortcut.

In one automated test using two layouts on an Apple Silicon Mac, **39 of 40** first letters matched the intended layout with LayoutTap, compared with **24 of 40** using the system shortcut. One letter still arrived in the old layout in the fastest series. Your results may vary by app and hardware. [Test method and results in Russian](LOCAL-TEST.md).

If you see a missed switch, [report it](https://github.com/geexup/LayoutTap/issues) with your macOS version, app, input sources, shortcut and whether the counter increased. Leave out personal text.

## How it works

- `RegisterEventHotKey` registers just one shortcut. No Accessibility or Input Monitoring permission is required.
- On `kEventHotKeyPressed`, LayoutTap reads the current source with `TISCopyCurrentKeyboardInputSource` and calls `TISSelectInputSource`. It cycles through enabled, selectable keyboard sources in the order macOS provides.
- Holding the shortcut triggers one switch. Releasing it immediately allows the next press.
- No network calls, telemetry or keyboard logging. The test field clears when its window closes.

## Build from source

On a Mac with Xcode or Apple Command Line Tools installed, run these commands from the repository root.

```sh
./Scripts/build.sh
./Scripts/test.sh
open .build/LayoutTap.app
```

The build produces a locally signed universal app with no third-party dependencies. Quit any other running copy before opening it.

The optional integration tests require a logged-in session with only ABC and Russian enabled. Each temporarily switches the system layout and restores it afterwards. Run one at a time and avoid typing until it exits.

```sh
./Scripts/test.sh --layouts
./Scripts/test.sh --observer
./Scripts/test.sh --stress
```

These check the layout mapping immediately and after 160 ms, visibility from a second process, and rapid switches 35 ms apart. They do not generate keystrokes or reproduce the separate end-to-end benchmark.

## License

[MIT](LICENSE)
