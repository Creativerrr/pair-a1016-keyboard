#!/bin/bash
# Pair Apple Wireless Keyboard A1016 on modern macOS (Monterey and later)
# https://github.com/toy/blueutil/issues/71

set -euo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly DEFAULT_BLUEUTIL="${HOME}/bin/blueutil-a1016"
readonly A1016_OUI="00-0a-95"

usage() {
  cat <<EOF
Usage: ${SCRIPT_NAME} [MAC_ADDRESS]

Pair an Apple Wireless Keyboard (A1016) on modern macOS.

  MAC_ADDRESS   Optional. Format: xx-xx-xx-xx-xx-xx
                If omitted, the script scans for an A1016 (OUI ${A1016_OUI}).

Examples:
  ${SCRIPT_NAME}
  ${SCRIPT_NAME} 00-0a-95-3c-12-12

Requires: blueutil-a1016 (run ./install.sh) or Homebrew blueutil
EOF
}

normalize_addr() {
  local raw="${1,,}"
  raw="${raw//:/-}"
  if [[ "$raw" =~ ^[0-9a-f]{2}(-[0-9a-f]{2}){5}$ ]]; then
    printf '%s\n' "$raw"
    return 0
  fi
  return 1
}

ADDR="${1:-}"
BU="${BLUEUTIL:-$DEFAULT_BLUEUTIL}"
[[ -x "$BU" ]] || BU="$(command -v blueutil || true)"

if [[ "${ADDR}" == "-h" || "${ADDR}" == "--help" ]]; then
  usage
  exit 0
fi

if [[ -n "$ADDR" ]] && ! ADDR="$(normalize_addr "$ADDR")"; then
  echo "Invalid MAC address: $1" >&2
  usage >&2
  exit 64
fi

if [[ -z "$BU" ]]; then
  echo "blueutil not found. Run ./install.sh first." >&2
  exit 1
fi

wait_for_keyboard() {
  local target="${1:-}"
  echo ">>> Waiting for A1016 in range (turn it ON, green LED blinking)..."

  for _ in $(seq 1 30); do
    local json
    json="$("$BU" --format json --inquiry 5 2>/dev/null || true)"

    if [[ -n "$target" ]]; then
      if echo "$json" | grep -qi "$target"; then
        echo ">>> Keyboard found at ${target}"
        return 0
      fi
    else
      local found
      found="$(echo "$json" | python3 -c "
import json, sys
try:
    devices = json.load(sys.stdin)
except json.JSONDecodeError:
    sys.exit(1)
for d in devices:
    addr = (d.get('address') or '').lower()
    name = (d.get('name') or '').lower()
    if addr.startswith('${A1016_OUI}') or 'a1016' in name or 'apple wireless keyboard' in name:
        print(addr)
        sys.exit(0)
sys.exit(1)
" 2>/dev/null || true)"

      if [[ -n "$found" ]]; then
        ADDR="$found"
        echo ">>> Keyboard found at ${ADDR}"
        return 0
      fi
    fi

    printf "."
    sleep 1
  done

  echo ""
  echo "Keyboard not found. Check batteries and pairing mode." >&2
  return 1
}

enable_classic_pairing() {
  if defaults read /Library/Preferences/com.apple.Bluetooth.plist ClassicPairingEnabled 2>/dev/null | grep -q 1; then
    echo ">>> Classic pairing already enabled."
    return 0
  fi

  echo ">>> Enabling classic Bluetooth pairing (sudo password required)..."
  sudo defaults write /Library/Preferences/com.apple.Bluetooth.plist EnableClassicDiscovery -bool true
  sudo defaults write /Library/Preferences/com.apple.Bluetooth.plist ClassicPairingEnabled -bool true
}

pair_with_empty() {
  echo ""
  echo "╔══════════════════════════════════════════════════════════╗"
  echo "║  ON THE A1016 KEYBOARD (within 15 seconds):               ║"
  echo "║  Type: 0 0 0 0  then press Return                       ║"
  echo "╚══════════════════════════════════════════════════════════╝"
  echo ""

  if command -v expect >/dev/null 2>&1; then
    expect <<EOF
set timeout 30
spawn "$BU" --pair "$ADDR" empty
expect {
  -re {Type pin code.*} {
    send "0000\r"
    expect eof
  }
  -re {Failed to pair} { exit 1 }
  timeout { exit 1 }
}
EOF
  else
    "$BU" --pair "$ADDR" empty
  fi
}

pair_classic() {
  echo ""
  echo "╔══════════════════════════════════════════════════════════╗"
  echo "║  ON THE A1016: type 0000 + Return when pairing starts     ║"
  echo "║  If first try fails, the script will retry automatically    ║"
  echo "╚══════════════════════════════════════════════════════════╝"
  "$BU" --pair "$ADDR" 0000
}

is_paired() {
  "$BU" --info "$ADDR" 2>&1 | grep -qv "not paired"
}

echo "=== Apple A1016 Keyboard Pairing ==="
echo ""
echo "Setup checklist:"
echo "  [ ] Fresh AA batteries in keyboard"
echo "  [ ] Bluetooth permission for Terminal (Privacy & Security)"
echo "  [ ] System Settings > Bluetooth window CLOSED"
echo ""
read -r -p "Ready? Press Enter..."

enable_classic_pairing

echo ">>> Restarting Bluetooth..."
"$BU" -p 0
sleep 3
"$BU" -p 1
sleep 2

if [[ -z "$ADDR" ]]; then
  wait_for_keyboard
else
  wait_for_keyboard "$ADDR"
fi

echo ">>> Target address: ${ADDR}"
"$BU" --add-favourite "$ADDR" 2>/dev/null || true

PAIRED=0
for attempt in 1 2 3 4 5 6; do
  echo ""
  echo "=== Pair attempt ${attempt} ==="

  if [[ "$BU" == *blueutil-a1016* ]] && pair_with_empty; then
    PAIRED=1
    break
  fi

  if pair_classic; then
    PAIRED=1
    break
  fi

  echo "Retrying in 3s — toggle keyboard off/on if LED stopped blinking..."
  sleep 3
  wait_for_keyboard "${ADDR}" || true
done

if [[ "$PAIRED" != 1 ]] && is_paired; then
  PAIRED=1
fi

if [[ "$PAIRED" != 1 ]]; then
  echo ""
  echo "FAILED. Common fixes:"
  echo "  • New alkaline batteries (not rechargeable)"
  echo "  • Forget the keyboard on any other Mac it was paired to"
  echo "  • Run again: ${SCRIPT_NAME} ${ADDR}"
  exit 1
fi

echo ">>> Connecting..."
"$BU" --connect "$ADDR" 2>/dev/null || true
sleep 2
"$BU" --info "$ADDR"

echo ""
echo "Done. Type on the A1016 to test."
