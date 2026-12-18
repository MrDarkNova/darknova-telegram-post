#!/bin/sh
# Posts post.html to your Telegram channel through your own bot.
# Run it with:  sh send.sh
set -eu
cd "$(dirname "$0")"

if [ ! -f config.env ]; then
  cp config.env.example config.env
  echo "I made config.env for you. Open it and paste your bot token:"
  echo "  nano config.env"
  echo "Then run:  sh send.sh"
  exit 1
fi

. ./config.env

if [ -z "${TOKEN:-}" ]; then
  echo "TOKEN is empty. Paste your bot token between the quotes:"
  echo "  nano config.env"
  exit 1
fi

if [ -z "${CHAT:-}" ]; then
  echo "CHAT is empty. Put your channel in config.env, like @mychannel"
  exit 1
fi

case "$CHAT" in
  *CHANNEL_USERNAME*)
    echo "CHAT still says CHANNEL_USERNAME. Put your channel there, like @mychannel:"
    echo "  nano config.env"
    exit 1 ;;
esac

if ! command -v curl >/dev/null 2>&1; then
  echo "curl is missing. Install it with:  apk add curl"
  exit 1
fi

API="${TELEGRAM_API:-https://api.telegram.org}"

MARKUP='{"inline_keyboard":[[{"text":"Website \u2197","url":"https://www.mrdarknova.com"},{"text":"GitHub \u2197","url":"https://github.com/MrDarkNova"}],[{"text":"Telegram \u2197","url":"https://t.me/nova_loves_lucy"}]]}'

resp=$(curl -sS "$API/bot$TOKEN/sendMessage" \
  --data-urlencode "chat_id=$CHAT" \
  -d parse_mode=HTML \
  --data-urlencode "text@post.html" \
  --data-urlencode 'link_preview_options={"is_disabled":true}' \
  --data-urlencode "reply_markup=$MARKUP") || {
  echo "Couldn't reach Telegram. Check your connection and try again."
  exit 1
}

if printf '%s' "$resp" | grep -Eq '"ok"[[:space:]]*:[[:space:]]*true'; then
  echo "Posted to $CHAT."
  exit 0
fi

echo "Telegram said: $resp"
case "$resp" in
  *Unauthorized*)
    echo "Hint: the bot token isn't right. Check it in config.env." ;;
  *"chat not found"*)
    echo "Hint: check CHAT in config.env, and make sure the bot is an admin of that channel." ;;
  *"not a member"*|*"not enough rights"*|*"administrator rights"*)
    echo "Hint: add the bot to the channel as an admin who can post messages." ;;
  *"can't parse entities"*)
    echo "Hint: there's a formatting mistake in post.html." ;;
esac
exit 1
