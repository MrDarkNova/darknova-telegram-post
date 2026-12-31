#!/bin/sh
# Saves the IDs of your Telegram Premium emoji, so send.sh can use them in the post and on the buttons.
#
#   1. Open your bot in Telegram and send it ONE message with Premium emoji (any you like).
#   2. Run:  sh emoji_ids.sh
#
# It asks Telegram for the messages sent to your bot, picks out the Premium emoji in your latest one,
# and writes their IDs to emoji.env. The IDs are not secret, and emoji.env is not part of the repo.
# Send 14 emoji in the order shown and each one lands in its own slot. Send fewer and they repeat.
# It also saves your private chat with the bot, so  sh send.sh me  can show you the post first.
#
# send.sh runs this by itself ("auto") the first time, so you rarely need to run it yourself.
set -eu
cd "$(dirname "$0")"

AUTO=0
case "${1:-}" in
  auto) AUTO=1 ;;
esac

# In auto mode nothing is printed except the one line saying the emoji were found.
say() {
  if [ "$AUTO" = 0 ]; then
    echo "$@"
  fi
}

if [ ! -f config.env ]; then
  say "There is no config.env yet. Run  sh send.sh  once, then put your bot token in it:"
  say "  nano config.env"
  exit 1
fi

. ./config.env

if [ -z "${TOKEN:-}" ]; then
  say "TOKEN is empty. Paste your bot token between the quotes:"
  say "  nano config.env"
  exit 1
fi

if [ ! -f slots.txt ]; then
  say "slots.txt is missing. Get the latest files with:  git pull"
  exit 1
fi

if ! command -v curl >/dev/null 2>&1; then
  say "curl is missing. Install it with:  apk add curl"
  exit 1
fi

API="${TELEGRAM_API:-https://api.telegram.org}"

# How many slots there are, and what to show for each.
WANT=0
LIST=""
ROW=""
while IFS='|' read -r slot ordinary note; do
  case "$slot" in
    ""|"#"*) continue ;;
  esac
  WANT=$((WANT + 1))
  LIST="$LIST
  $WANT  $ordinary  $note"
  ROW="$ROW $ordinary"
done < slots.txt

if [ "$AUTO" = 0 ]; then
  echo "Send your bot ONE message with Premium emoji. $WANT in this order puts each in its own slot,"
  echo "fewer is fine too (they repeat). Put a space between them:"
  echo "$LIST"
  echo
  echo "Pick any Premium (animated) emoji you like. The ordinary emoji only show what each"
  echo "slot is for:$ROW"
  echo
  if [ -t 0 ]; then
    printf 'When you have sent it, press Enter here. '
    read -r _wait || true
    echo
  fi
fi

resp=$(curl -sS "$API/bot$TOKEN/getUpdates" -d limit=100 -d timeout=0 2>/dev/null) || {
  say "Couldn't reach Telegram. Check your connection and try again."
  exit 1
}

if ! printf '%s' "$resp" | grep -Eq '"ok"[[:space:]]*:[[:space:]]*true'; then
  say "Telegram said: $resp"
  case "$resp" in
    *Unauthorized*)
      say "Hint: the bot token isn't right. Check it in config.env." ;;
    *"Not Found"*)
      say "Hint: Telegram doesn't recognise that token. It looks like 123456:ABC-DEF... Check it in config.env." ;;
    *[Ww]ebhook*)
      say "Hint: this bot has a webhook set, so Telegram won't hand over its messages. Use a bot that only posts for you." ;;
    *Conflict*)
      say "Hint: something else is reading this bot's messages right now. Stop it and try again." ;;
  esac
  exit 1
fi

# Every update starts with {"update_id":. Cut the reply there, one update per line, and keep the
# latest one that holds Premium emoji.
NL='
'
latest=$(printf '%s' "$resp" | sed "s/{\"update_id\":/\\$NL&/g" | grep 'custom_emoji_id' | tail -n 1 || true)

if [ -z "$latest" ]; then
  say "I found no Premium emoji in the messages sent to your bot."
  say "Open your bot in Telegram, tap Start, send ONE message with your Premium emoji, then run this again."
  say "(Premium emoji only work if you have Telegram Premium. Ordinary emoji don't count.)"
  exit 1
fi

ids=$(printf '%s' "$latest" | grep -o '"custom_emoji_id"[[:space:]]*:[[:space:]]*"[0-9]*"' | sed 's/[^0-9]//g')
have=$(printf '%s\n' "$ids" | grep -c '[0-9]' || true)

if [ "$have" -lt 1 ]; then
  say "I found no Premium emoji in the messages sent to your bot."
  exit 1
fi
if [ "$have" -lt "$WANT" ]; then
  say "Your message had $have Premium emoji. They'll repeat to fill all $WANT slots."
fi
if [ "$have" -gt "$WANT" ]; then
  say "Your message had $have Premium emoji. I'll use the first $WANT."
fi

# The IDs are in the same order as the emoji in the message, and the slots are in the order of slots.txt.
# With fewer emoji than slots, the emoji start over from the first one.
set -- $ids
out="# Your Premium emoji IDs, made by emoji_ids.sh. Not secret, but not part of the repo either."
n=0
while IFS='|' read -r slot ordinary note; do
  case "$slot" in
    ""|"#"*) continue ;;
  esac
  n=$((n + 1))
  pick=$(( (n - 1) % have + 1 ))
  eval "id=\${$pick}"
  out="$out
ID_$slot='$id'"
done < slots.txt

# Your private chat with the bot: the "chat" of that same message, when it is a private one.
me=$(printf '%s' "$latest" | grep -o '"chat"[[:space:]]*:[[:space:]]*{"id"[[:space:]]*:[[:space:]]*[0-9]*,[^}]*"type"[[:space:]]*:[[:space:]]*"private"' | head -n 1 | sed 's/^[^0-9]*\([0-9][0-9]*\).*/\1/' || true)
if [ -n "$me" ]; then
  out="$out
ME_CHAT='$me'"
fi

printf '%s\n' "$out" > emoji.env

if [ "$AUTO" = 1 ]; then
  echo "Found $have Premium emoji in your latest message to the bot and saved them."
  exit 0
fi

echo "Saved $WANT Premium emoji to emoji.env."
if [ -n "$me" ]; then
  echo "See the post in your own chat first:   sh send.sh me"
else
  echo "That message wasn't in a private chat with the bot, so  sh send.sh me  won't work yet."
  echo "To use it, send the emoji message to the bot in a private chat and run this again."
fi
echo "Post it to your channel:               sh send.sh"
