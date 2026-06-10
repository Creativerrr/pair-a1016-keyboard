# Pair Apple A1016 Wireless Keyboard on Modern macOS

Pair the **Apple Wireless Keyboard (A1016)** — model `A1016`, `MC184LL/A` — on Macs running **macOS Monterey (12) and later**, where normal Bluetooth pairing fails.

Apple changed the Bluetooth stack in recent macOS releases. The A1016 uses legacy pairing behavior that conflicts with the new stack. This project automates the workarounds documented in the [blueutil A1016 issue thread](https://github.com/toy/blueutil/issues/71).

## Tested on

| Machine | Chip | macOS | Status |
|---------|------|-------|--------|
| Mac mini (2024) | Apple M4 | macOS Tahoe 26.x | ✅ Paired and connected |
| — | Apple M1 / M2 | macOS Ventura – Sequoia | ✅ Reported working by community |

> **Note:** Results may vary by macOS version and keyboard battery health. Fresh alkaline AA batteries strongly recommended.

## The problem

If you own an A1016, you may see:

- Keyboard appears in Bluetooth scan but **Connect** does nothing
- `blueutil --pair` fails with `0x02 (No Connection)`, `0x1f (Unspecified Error)`, or `0x04 (Page Timeout)`
- A PIN dialog flashes for a split second and disappears
- Keyboard shows a previous owner's name (e.g. from another Mac)

The A1016 sends PIN `0000` when you press Return, which fights macOS's newer pairing flow unless **classic pairing** is re-enabled and the right sequence is followed.

## What this project does

1. **Enables classic Bluetooth pairing** via system plist flags
2. **Restarts Bluetooth** to apply settings
3. **Scans** until your A1016 is visible (auto-detects `00:0a:95` OUI or accepts a MAC address)
4. **Pairs** using [blueutil-empty](https://github.com/jolshin/blueutil-empty) (keyboard-hosted PIN) with fallback to standard `0000` pairing
5. **Retries** up to 6 times with timing guidance
6. **Connects** and prints device status

## Requirements

- macOS 12 (Monterey) or later
- [Xcode Command Line Tools](https://developer.apple.com/xcode/resources/) (`xcode-select --install`)
- `git` and `python3` (pre-installed on macOS)
- `expect` (pre-installed on macOS)
- Terminal **Bluetooth permission**: System Settings → Privacy & Security → Bluetooth → Terminal ✅

## Quick start

```bash
git clone https://github.com/Creativerrr/pair-a1016-keyboard.git
cd pair-a1016-keyboard
./install.sh
```

Put **fresh batteries** in the keyboard, turn it **ON** (green LED blinking), close the Bluetooth settings window, then:

```bash
pair-a1016
```

Or with a known MAC address:

```bash
pair-a1016 00-0a-95-3c-12-12
```

### During pairing

When prompted, on the **A1016 itself** (not your other keyboard):

```
0 0 0 0  →  Return
```

The script may auto-enter `0000` in Terminal via `expect`; you still must confirm on the physical keyboard.

## Manual install

If you prefer not to use `install.sh`:

```bash
brew install blueutil          # fallback only — use blueutil-a1016 for best results
git clone https://github.com/jolshin/blueutil-empty.git
cd blueutil-empty && make
cp blueutil ~/bin/blueutil-a1016
chmod +x pair-a1016.sh
```

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| `No Connection` / `Page Timeout` | New alkaline batteries; keyboard within 30 cm; LED blinking |
| Never see "Input pin" prompt | Grant Terminal Bluetooth permission; close Bluetooth settings pane |
| Shows another user's keyboard name | Forget device on the other Mac first |
| Inquiry finds nothing | Toggle keyboard off/on; run `pair-a1016` again |
| Pairing broke after macOS update | Re-run `pair-a1016` — classic pairing flags may need resetting |

### Reconnect later (already paired)

```bash
blueutil-a1016 --connect 00-0a-95-xx-xx-xx
# or by name:
blueutil-a1016 --connect "A1016 keyboard"
```

### Enable classic pairing manually

```bash
sudo defaults write /Library/Preferences/com.apple.Bluetooth.plist EnableClassicDiscovery -bool true
sudo defaults write /Library/Preferences/com.apple.Bluetooth.plist ClassicPairingEnabled -bool true
```

## How it works

```
┌─────────────────┐
│ Enable classic  │
│ pairing (plist) │
└────────┬────────┘
         ▼
┌─────────────────┐
│ Restart         │
│ Bluetooth       │
└────────┬────────┘
         ▼
┌─────────────────┐
│ Inquiry scan    │◄── retry loop
│ for A1016 OUI   │
└────────┬────────┘
         ▼
┌─────────────────┐     ┌──────────────────┐
│ blueutil-empty  │────►│ Type 0000+Return │
│ --pair empty    │     │ on A1016         │
└────────┬────────┘     └──────────────────┘
         │ fail
         ▼
┌─────────────────┐
│ blueutil --pair │
│ ADDR 0000       │
└────────┬────────┘
         ▼
┌─────────────────┐
│ --connect       │
└─────────────────┘
```

## Credits

- [toy/blueutil](https://github.com/toy/blueutil) — Bluetooth CLI for macOS
- [jolshin/blueutil-empty](https://github.com/jolshin/blueutil-empty) — `empty` PIN pairing for A1016
- [blueutil issue #71](https://github.com/toy/blueutil/issues/71) — community research and workarounds
- [Apple Discussions thread](https://discussions.apple.com/thread/253902346) — original Monterey pairing recipe

## License

MIT — see [LICENSE](LICENSE).
