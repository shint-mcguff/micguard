# micguard

Know when your microphone is live, and mute it in one click. A menu bar icon turns red the moment any app starts listening — and a single click (or `micguard mute`) cuts it off.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)
![Swift 6.0](https://img.shields.io/badge/Swift-6.0-orange)
![License](https://img.shields.io/badge/license-MIT-green)

```console
$ micguard status
Mic:    MacBook Pro Microphone
In use: yes
Muted:  no
```

## Why

You never quite trust that the mic is off. `micguard` makes it visible: a red 🎙️ in the menu bar whenever something is capturing audio, a slashed icon when you've muted it — and a CLI you can bind to a hotkey for instant mute.

## Install

### Homebrew

```sh
brew install shint-mcguff/tap/micguard
```

### From source

```sh
git clone https://github.com/shint-mcguff/micguard
cd micguard
swift build -c release
cp .build/release/micguard /usr/local/bin/
```

## Usage

### Menu bar

```sh
micguard
```

A microphone icon appears in the menu bar:

- **Gray mic** — idle, nothing is listening.
- **Red mic** — an app is capturing from your microphone right now.
- **Slashed mic** — muted.

Click it to mute or unmute. To keep it running, add `micguard` as a Login Item
in **System Settings → General → Login Items**.

### Command line

```sh
micguard status     # current input device, whether it's in use, and mute state
micguard mute       # mute the microphone
micguard unmute     # unmute
micguard toggle     # flip the mute state — great bound to a hotkey
```

### Exit codes

| Code | Meaning |
|------|---------|
| `0`  | Reported status, or changed mute state successfully. |
| `1`  | No microphone, or the device doesn't support muting via CoreAudio. |
| `2`  | Unknown option. |

## Notes

- "In use" reflects CoreAudio's `DeviceIsRunningSomewhere` for the default input device — it lights up whenever any process is actively capturing.
- Muting prefers the device's hardware mute; for devices without one, it drops the input volume to zero (and restores it to full on unmute).

## License

MIT — see [LICENSE](LICENSE).
