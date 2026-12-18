# Tivvel

**A desk companion for Claude Code**

Tivvel is a free, open-source macOS app that puts a tiny animated cable reel in the corner of your screen. It follows your local Claude Code sessions while you work in other windows. When a session needs an answer, Tivvel raises its plug and shows a red exclamation mark. Click the character to jump back to the waiting terminal.

![Tivvel in its night outfit, showing idle, thinking, working, input and done on light and dark backgrounds](docs/images/states.png)

## Features

- **Five states across sessions.** Tivvel shows `idle`, `thinking`, `working`, `input` (waiting for you), and `done`. Questions take priority. If several sessions need input, clicking Tivvel takes you to the oldest waiting question first.
- **Jump to the terminal.** Tivvel selects the matching tab in Terminal or session in iTerm2 when the hook supplies its identity. For other supported host apps, it brings the app forward. You can also enable a notification and a sound for questions.
- **Keep awake while Claude works.** Tivvel can prevent idle sleep during active work. An optional permission extends this to a closed MacBook lid.
- **Seasonal outfits.** Let the local calendar dress Tivvel, choose a favorite outfit, or use the bare character. The floating pet can be dragged and resized. Menus and settings are available in English and Thai.
- **Everything stays local.** The hook server listens only on `127.0.0.1:47900`. Hook payloads can contain prompt text and tool input. Tivvel processes them on your Mac, keeps session status in memory, and renders the character with bundled three.js assets.

## Build and connect

You'll need macOS 14 or later, the Swift toolchain from Xcode or its Command Line Tools (Swift 5.10 or later), and Claude Code. Download and extract the source from [PuditC/Tivvel](https://github.com/PuditC/Tivvel).

From the extracted source directory, run:

```sh
cd app
swift test
bash scripts/build-app.sh
open build/Tivvel.app
```

The build produces an ad-hoc-signed `app/build/Tivvel.app`. To keep it in Applications, move the bundle there and open that copy. In Tivvel's **Settings**, press **Connect to Claude Code**, then start a fresh Claude Code session. Restart any sessions already open. macOS may ask for Automation permission the first time you jump to a terminal tab.

If you're upgrading from DeskPet, turn off its **Launch at login** option if enabled and quit it first. Open Tivvel and press **Connect to Claude Code** in Settings to replace its hooks. Tivvel also understands the old terminal headers during the transition.

## What Connect changes

Connect adds one command hook to each of eight events in `~/.claude/settings.json`: `SessionStart`, `SessionEnd`, `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `Notification`, `PermissionRequest`, and `Stop`. Each command posts the event JSON and terminal identifiers to `http://127.0.0.1:47900/hook`. The request times out after one second and ends with `|| true`, so Claude Code can continue if Tivvel is closed.

If the settings file exists, Tivvel copies it to `settings.json.bak-tivvel-<timestamp>` in the same directory before writing. If the file is missing, Tivvel creates it. Connecting again replaces Tivvel and legacy DeskPet entries and preserves your other hooks and settings.

To undo the connection, choose **Disconnect from Claude Code…** in Tivvel's menu bar menu and confirm. Disconnect backs up the file before removing either generation of hooks. Restart open Claude Code sessions to pick up the change. The backup contains the complete settings file as it was before that edit.

## Optional closed-lid keep-awake

Use **Keep Mac awake with lid closed while Claude works** in Settings to control keep-awake. To enable closed-lid operation, click **Set up permission…** and approve the macOS administrator prompt. The helper writes `/etc/sudoers.d/tivvel`, granting your macOS user passwordless sudo for exactly these two commands:

```text
/usr/bin/pmset -a disablesleep 1
/usr/bin/pmset -a disablesleep 0
```

The first disables sleep across power sources. The second restores it. An existing `/etc/sudoers.d/deskpet` grant already covers both. Tivvel uses `sudo -n` and can use that grant without reinstalling the helper.

Tivvel allows a 60-second grace period after work finishes. It releases keep-awake at serious or critical thermal pressure, or below 20% charge while running on battery. It also requests normal sleep on launch and quit. On launch it installs the per-user `com.crafnia.tivvel.watchdog` LaunchAgent and retires the DeskPet watchdog. Every minute the watchdog checks whether sleep is disabled and restores it if Tivvel's heartbeat is over 120 seconds old.

## Outfits

In **Outfit**, choose **Auto** to follow local time. Tivvel wears its morning outfit early in the day, goes without an outfit during the day, and changes into nightwear in the evening. Festivals take precedence, including Songkran, Loy Krathong, Chinese New Year, and Halloween. To make an outfit, export a JavaScript module with a `build(ctx)` function and attach the clothing to the character's anchors. [Outfit API and examples](pet/outfits/OUTFIT-API.md)

## Uninstall

1. In Tivvel's menu, choose **Disconnect from Claude Code…** and confirm. Restart running Claude Code sessions.
2. Turn off **Launch at login** if enabled. Turn off keep-awake and choose **Quit** so Tivvel can restore normal sleep while its permission is still available.
3. Unload the watchdog and remove its plist and heartbeat. A missing service or file means that part is already gone.

   ```sh
   launchctl bootout "gui/$(id -u)/com.crafnia.tivvel.watchdog"
   rm -f "$HOME/Library/LaunchAgents/com.crafnia.tivvel.watchdog.plist"
   rm -f "$HOME/Library/Application Support/Tivvel/heartbeat"
   ```

4. If you installed the optional helper, remove its grant with `sudo rm -f /etc/sudoers.d/tivvel`. If you upgraded and also want to retire DeskPet's grant, remove `/etc/sudoers.d/deskpet` the same way.
5. Move `Tivvel.app` to the Trash. To clear saved preferences, run `defaults delete com.crafnia.tivvel`. You can keep the timestamped settings backups for your records or delete them individually.

## Support

Tivvel is free and open source. If it saves you a few trips back to the terminal, you can support it on [Buy Me a Coffee](https://buymeacoffee.com/crafnia). A star, a bug report or a new outfit helps too.

## Credits and license

Tivvel is an original character and app by Pudit Chokmeesuk. The app and character are free and MIT licensed. [MIT License](LICENSE)

The character is rendered with three.js by the three.js authors, distributed under the MIT License. [three.js license](pet/vendor/LICENSE)

Tivvel is made for Claude Code. It is not affiliated with or endorsed by Anthropic. Claude is a trademark of Anthropic.
