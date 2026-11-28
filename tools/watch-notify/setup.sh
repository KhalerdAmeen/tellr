#!/usr/bin/env bash
# One-time setup: AI job alerts on your iPhone + Apple Watch.
#   bash tools/watch-notify/setup.sh            install (or show your topic again)
#   bash tools/watch-notify/setup.sh --test     send a test notification
#   bash tools/watch-notify/setup.sh --remove   remove the Claude Code hooks
set -euo pipefail
cd "$(dirname "$0")"

CONF_DIR="$HOME/.config/tellr"
TOPIC_FILE="$CONF_DIR/notify-topic"
BIN_DIR="$HOME/.local/bin"
BIN="$BIN_DIR/tellr-notify"
SETTINGS="$HOME/.claude/settings.json"

if [[ "${1:-}" == "--test" ]]; then
  TELLR_NOTIFY_ALWAYS=1 "$BIN" "Tellr test" "If you can read this on your watch, it works."
  echo "-> Test sent."
  exit 0
fi

if [[ "${1:-}" == "--remove" ]]; then
  python3 - "$SETTINGS" "$BIN" <<'PY'
import json, sys, os
path, binpath = sys.argv[1], sys.argv[2]
if not os.path.exists(path): sys.exit(0)
s = json.load(open(path))
for ev, groups in list(s.get("hooks", {}).items()):
    for g in groups:
        g["hooks"] = [h for h in g.get("hooks", []) if binpath not in h.get("command", "")]
    s["hooks"][ev] = [g for g in groups if g.get("hooks")]
    if not s["hooks"][ev]: del s["hooks"][ev]
json.dump(s, open(path, "w"), indent=2)
PY
  echo "-> Removed the Tellr hooks from Claude Code. Your topic is kept in $TOPIC_FILE."
  exit 0
fi

# 1) Private topic: the topic name works like a password, so make it long and random
mkdir -p "$CONF_DIR"
if [[ ! -s "$TOPIC_FILE" ]]; then
  echo "tellr-$(LC_ALL=C tr -dc 'a-z0-9' </dev/urandom | head -c 24)" > "$TOPIC_FILE"
  chmod 600 "$TOPIC_FILE"
fi
TOPIC="$(cat "$TOPIC_FILE")"

# 2) Install the notifier
mkdir -p "$BIN_DIR"
cp tellr-notify "$BIN"
chmod +x "$BIN"

# 3) Add Claude Code hooks (keeps any hooks you already have; backs up first)
mkdir -p "$HOME/.claude"
[[ -f "$SETTINGS" ]] && cp "$SETTINGS" "$SETTINGS.backup-$(date +%Y%m%d%H%M%S)"
python3 - "$SETTINGS" "$BIN" <<'PY'
import json, sys, os
path, binpath = sys.argv[1], sys.argv[2]
s = json.load(open(path)) if os.path.exists(path) and os.path.getsize(path) > 0 else {}
hooks = s.setdefault("hooks", {})
handler = {"type": "command", "command": binpath, "timeout": 15}
wanted = {
    "Stop": None,                                   # Claude finished its turn
    "Notification": "permission_prompt|idle_prompt", # Claude needs you
}
for event, matcher in wanted.items():
    groups = hooks.setdefault(event, [])
    if any(binpath in h.get("command", "") for g in groups for h in g.get("hooks", [])):
        continue
    group = {"hooks": [handler]}
    if matcher: group["matcher"] = matcher
    groups.append(group)
json.dump(s, open(path, "w"), indent=2)
PY

# 4) Test push
TELLR_NOTIFY_ALWAYS=1 "$BIN" "Tellr is connected" "AI job alerts will show up here and on your Apple Watch."

cat <<EOF

-> Done. Your private topic:   $TOPIC
   Keep it secret: anyone with this name could read or send your alerts.

On your iPhone (one time):
  1. Install "ntfy" from the App Store.
  2. Tap +, enter the topic above, keep server "ntfy.sh", Subscribe.
     You should see the "Tellr is connected" test.
  3. Apple Watch: alerts mirror from your iPhone automatically. In the Watch app
     → Notifications, make sure ntfy is set to "Mirror my iPhone".

Claude Code now buzzes you when it finishes or needs you, but only if you've
been away from the Mac for a minute. (Restart open Claude Code sessions.)

From any bot, script or automation:
  curl -H "Title: My bot" -d "Job finished" https://ntfy.sh/$TOPIC
  # or on this Mac:  tellr-notify "My bot" "Job finished"

Test again:   bash tools/watch-notify/setup.sh --test
Remove hooks: bash tools/watch-notify/setup.sh --remove
EOF
