<p align="center">
  <img src="Documentation/Images/hs-reconnect-readme-icon.png" width="112" alt="HS Reconnect icon">
</p>

<h1 align="center">HS Reconnect and lobby ratings for Mac</h1>

<p align="center">
  English · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.ru.md">Русский</a>
</p>

<p align="center">
  Reconnect to Hearthstone Battlegrounds with a shortcut or one click. See Solo lobby ratings in a movable overlay.
</p>

<p align="center">
  <a href="https://ko-fi.com/kulibabka"><img src="Documentation/Images/support-kofi-button.svg" width="280" alt="Buy me a coffee on Ko-fi"></a>
</p>

<h3 align="center">
  <a href="https://github.com/kulibabkaaa/Hearthstone-Reconnect-MacOS/releases/latest/download/HS-Reconnect-2.2.2.dmg">Download HS Reconnect</a>
  &nbsp;·&nbsp;
  <a href="https://kulibabkaaa.github.io/Hearthstone-Reconnect-MacOS/">Visit the website</a>
</h3>

<p align="center">
  <img src="Documentation/Images/hs-reconnect-window-rounded.png" width="760" alt="HS Reconnect showing ready status, reconnect controls, and lobby info">
</p>

## What it does

- **Reconnect:** Press **Command-Shift-W** during a Battlegrounds match to restart its connection without quitting Hearthstone. You can change the shortcut.
- **Reconnect button:** Click the button that floats near the top right of the board during Solo and Duos matches. It does the same as the shortcut and leaves the keyboard with the game.
- **Lobby ratings:** See player names, public leaderboard ranks and ratings, and an estimated Solo lobby average.
- **Layout mode:** Press **Command-Shift-L** to move or resize the lobby overlay and the Reconnect button. Press Enter to save or Esc to cancel.
- **Stay ready:** Open with Hearthstone and keep the app in the menu bar, the Dock, or both.
- **Languages:** English, Simplified Chinese, and Russian. The app follows your Mac, or choose one under **Language** in Settings.

HS Reconnect requires **macOS 13 or later** and the **native Mac version of Hearthstone**. It supports Apple silicon and Intel Macs.

## Install

1. [Download the DMG](https://github.com/kulibabkaaa/Hearthstone-Reconnect-MacOS/releases/latest/download/HS-Reconnect-2.2.2.dmg), open it, and run **Install HS Reconnect.pkg** inside.
2. Open HS Reconnect and choose **Set Up Reconnect**. Follow the app's directions to allow its Network Extension and proxy configuration in macOS.
3. To use lobby info, open Hearthstone and approve the macOS prompts when they appear. If you cancel, the app offers a retry.

The lobby overlay works while HSTracker is running. Reconnect works independently of the overlay.

HSTracker stops tracking a match when Hearthstone reconnects. Turn on **Keep HSTracker working** in the Reconnect card to bring its panels and Bob's Buddy back after each reconnect. It works by adding one line to Hearthstone's loading log on your Mac. Opponent boards HSTracker saved before the reconnect stay lost. The option is off by default.

The **Overlays** card in the app turns **Lobby info** and the **Reconnect button** on or off, and sets the position shortcut, opacity, and **Reset Layout** for both. The button is on by default and shows only during a Battlegrounds match. The app tells from Hearthstone's log files and the list of its open connections on your Mac, with no extra permission; turn off the button to stop this. If it can't read Hearthstone's connections, the button shows whenever Hearthstone is in front.

## Updates and privacy

The app checks for updates automatically. You can change this or select **Check for Updates…** in Settings. Your shortcuts and layout remain saved when you update.

Reconnect and lobby capture run on your Mac. The app uses TelemetryDeck to count app sessions and feature use, without sending player names, ratings, game traffic, or logs. See [Privacy and permissions](PRIVACY.md) for details.

GitHub's `download_count` tracks downloads of each release file; it does not count installed users.

## Help and source

Use **Report a Bug…** in the app, [open an issue](https://github.com/kulibabkaaa/Hearthstone-Reconnect-MacOS/issues), or email `hsreconnect@gmail.com`. To remove the app and its local setup, use **Uninstall** in Settings.

To build from source, install Xcode 16 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen), then run `swift test` and `Scripts/build-local.sh`. See [Security](SECURITY.md) and the [MIT License](LICENSE).

HS Reconnect is an independent project and is not affiliated with Blizzard Entertainment.
