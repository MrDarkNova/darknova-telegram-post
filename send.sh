#!/bin/sh
# Posts your about-me to your Telegram channel through your own bot.
#
#   sh send.sh            sends the rich post    (rich.html: table, dividers, pull quote)
#   sh send.sh classic    sends the classic post (classic.html: normal formatting)
set -eu
cd "$(dirname "$0")"

MODE="${1:-rich}"
case "$MODE" in
  rich|classic) ;;
  *)
    echo "Usage: sh send.sh [rich|classic]"
    exit 1 ;;
esac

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

FILE="$MODE.html"
if [ ! -f "$FILE" ]; then
  echo "$FILE is missing. Get the latest files with:  git pull"
  exit 1
fi

API="${TELEGRAM_API:-https://api.telegram.org}"

MARKUP='{"inline_keyboard":[[{"text":"Website \u2197","url":"https://www.mrdarknova.com"},{"text":"GitHub \u2197","url":"https://github.com/MrDarkNova"}],[{"text":"Telegram \u2197","url":"https://t.me/nova_loves_lucy"}]]}'

cannot_reach() {
  echo "Couldn't reach Telegram. Check your connection and try again."
  exit 1
}

# Turns rich.html into one tidy line, so line breaks and indentation never show up in the post:
#   1. turn line breaks and tabs into spaces, then squeeze runs of spaces into one
#   2. drop the spaces that touch a block tag (<p>, <td>, <details> ...), but keep the space
#      between two words, even when each word sits in its own <b> or <i>
#   3. escape backslashes and double quotes so the line fits inside JSON
squash() {
  tr '\r\n\t' '   ' < "$1" | sed -E \
    -e 's/  +/ /g' \
    -e 's/ (<\/?(h[1-6]|p|footer|hr|table|caption|tr|th|td|details|summary|aside|blockquote|cite|ul|ol|li|pre)( |\/|>))/\1/g' \
    -e 's/(<\/?(h[1-6]|p|footer|hr|table|caption|tr|th|td|details|summary|aside|blockquote|cite|ul|ol|li|pre)(( |\/)[^>]*)?>) /\1/g' \
    -e 's/^ //' -e 's/ $//' \
    -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

if [ "$MODE" = rich ]; then
  html=$(squash "$FILE")
  resp=$(curl -sS "$API/bot$TOKEN/sendRichMessage" \
    --data-urlencode "chat_id=$CHAT" \
    --data-urlencode "rich_message={\"html\":\"$html\"}" \
    --data-urlencode "reply_markup=$MARKUP") || cannot_reach
else
  resp=$(curl -sS "$API/bot$TOKEN/sendMessage" \
    --data-urlencode "chat_id=$CHAT" \
    -d parse_mode=HTML \
    --data-urlencode "text@$FILE" \
    --data-urlencode 'link_preview_options={"is_disabled":true}' \
    --data-urlencode "reply_markup=$MARKUP") || cannot_reach
fi

if printf '%s' "$resp" | grep -Eq '"ok"[[:space:]]*:[[:space:]]*true'; then
  echo "Posted to $CHAT ($MODE post)."
  exit 0
fi

echo "Telegram said: $resp"
case "$resp" in
  *Unauthorized*)
    echo "Hint: the bot token isn't right. Check it in config.env." ;;
  *"Not Found"*)
    echo "Hint: Telegram doesn't recognise that token. It looks like 123456:ABC-DEF... Check it in config.env." ;;
  *"chat not found"*)
    echo "Hint: check CHAT in config.env, and make sure the bot is an admin of that channel." ;;
  *"not a member"*|*"not enough rights"*|*"administrator rights"*)
    echo "Hint: add the bot to the channel as an admin who can post messages." ;;
  *"can't parse"*)
    echo "Hint: there's a formatting mistake in $FILE." ;;
esac
if [ "$MODE" = rich ]; then
  echo "If Telegram won't take the rich post, the classic one works everywhere:  sh send.sh classic"
fi
exit 1
