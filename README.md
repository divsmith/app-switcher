# App Switcher

A macOS menu bar app: hold the leader, press a key, and that app is focused (launched if needed).

## Build and install

    ./scripts/build.sh --install   # build, copy to /Applications, launch
    ./scripts/test.sh              # unit tests

Needs Xcode Command Line Tools; Xcode itself is not required.

## Use

- Menu bar icon → **Settings…** to add or remove apps, record keys and choose the leader.
  Opening the app again from Spotlight also shows Settings.
- **Launch at Login** is in the menu.
- The leader is any mix of ⌃ ⌥ ⇧ ⌘ (not Shift alone). The default is Hyper, all four.
  No Accessibility permission is needed.
- Pressing the shortcut of the app already in front does nothing, unless it has no window open.

## Config

`~/Library/Application Support/App Switcher/config.json`, read at launch (quit before editing by hand).
`keyCode` is the macOS virtual key code and `key` is only its label. An unreadable file is
renamed to `config.corrupt-<time>.json` rather than overwritten.

## Limits

- A single key (Caps Lock, Right ⌘) cannot be the leader.
- macOS may not report that another app uses the same combination; both will then react.

## License

[MIT](LICENSE)
