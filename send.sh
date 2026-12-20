#!/bin/sh
# Posts your about-me to your Telegram channel through your own bot.
#
#   sh send.sh            sends the rich post    (rich.html: table, divider, collapsible section)
#   sh send.sh classic    sends the classic post (classic.html: normal formatting)
#
# Both come with the coloured buttons from buttons.json.
# Put a picture link in IMAGE_URL (config.env) and the picture goes on top.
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

# The picture is optional. Spaces at the two ends are cut off, then it has to look like a web link.
IMAGE_URL=$(printf '%s' "${IMAGE_URL:-}" | sed -E -e 's/^[[:space:]]+//' -e 's/[[:space:]]+$//')
case "$IMAGE_URL" in
  "") ;;
  *[[:space:]]*)
    echo "IMAGE_URL has a space in it. Paste the link as one piece:"
    echo "  nano config.env"
    exit 1 ;;
  http://*|https://*) ;;
  *)
    echo "IMAGE_URL has to be a web link that starts with https://"
    echo "Put the link in config.env, or leave it empty to post without a picture:"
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

if [ ! -f buttons.json ]; then
  echo "buttons.json is missing. Get the latest files with:  git pull"
  exit 1
fi

API="${TELEGRAM_API:-https://api.telegram.org}"

cannot_reach() {
  echo "Couldn't reach Telegram. Check your connection and try again."
  exit 1
}

# Turns rich.html into one tidy line, so line breaks and indentation never show up in the post:
#   1. line breaks and tabs become spaces, then runs of spaces become one space
#   2. spaces that touch a block tag (<p>, <td>, <details> ...) are dropped, but the space
#      between two words stays, even when each word sits in its own <b> or <i>
tidy() {
  tr '\r\n\t' '   ' < "$1" | sed -E \
    -e 's/  +/ /g' \
    -e 's/ (<\/?(h[1-6]|p|footer|hr|table|caption|tr|th|td|details|summary|aside|blockquote|cite|ul|ol|li|pre|img|figure|figcaption)( |\/|>))/\1/g' \
    -e 's/(<\/?(h[1-6]|p|footer|hr|table|caption|tr|th|td|details|summary|aside|blockquote|cite|ul|ol|li|pre|img|figure|figcaption)(( |\/)[^>]*)?>) /\1/g' \
    -e 's/^ //' -e 's/ $//'
}

# Escapes backslashes and double quotes, so the line fits inside a JSON string.
json_escape() {
  sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

if [ "$MODE" = rich ]; then
  html=$(tidy "$FILE")
  if [ -n "$IMAGE_URL" ]; then
    src=$(printf '%s' "$IMAGE_URL" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g')
    html="<img src=\"$src\" alt=\"DarkNova\"/>$html"
  fi
  html=$(printf '%s' "$html" | json_escape)
  resp=$(curl -sS "$API/bot$TOKEN/sendRichMessage" \
    --data-urlencode "chat_id=$CHAT" \
    --data-urlencode "rich_message={\"html\":\"$html\"}" \
    --data-urlencode "reply_markup@buttons.json") || cannot_reach
elif [ -n "$IMAGE_URL" ]; then
  resp=$(curl -sS "$API/bot$TOKEN/sendPhoto" \
    --data-urlencode "chat_id=$CHAT" \
    --data-urlencode "photo=$IMAGE_URL" \
    -d parse_mode=HTML \
    --data-urlencode "caption@$FILE" \
    --data-urlencode "reply_markup@buttons.json") || cannot_reach
else
  resp=$(curl -sS "$API/bot$TOKEN/sendMessage" \
    --data-urlencode "chat_id=$CHAT" \
    -d parse_mode=HTML \
    --data-urlencode "text@$FILE" \
    --data-urlencode 'link_preview_options={"is_disabled":true}' \
    --data-urlencode "reply_markup@buttons.json") || cannot_reach
fi

if printf '%s' "$resp" | grep -Eq '"ok"[[:space:]]*:[[:space:]]*true'; then
  if [ -n "$IMAGE_URL" ]; then
    echo "Posted to $CHAT ($MODE post, with picture)."
  else
    echo "Posted to $CHAT ($MODE post)."
  fi
  exit 0
fi

echo "Telegram said: $resp"

hint=""
if [ -n "$IMAGE_URL" ]; then
  case "$resp" in
    *"HTTP URL"*|*"web page content"*|*"file identifier"*|*[Pp]hoto*|*PHOTO*|*[Ii]mage*|*IMAGE*|*[Mm]edia*|*MEDIA*)
      hint="Telegram couldn't use IMAGE_URL. It has to be a direct link to a .jpg or .png that opens without logging in, and the bot needs permission to post media." ;;
  esac
fi
if [ -z "$hint" ]; then
  case "$resp" in
    *Unauthorized*)
      hint="the bot token isn't right. Check it in config.env." ;;
    *"Not Found"*)
      hint="Telegram doesn't recognise that token. It looks like 123456:ABC-DEF... Check it in config.env." ;;
    *"chat not found"*)
      hint="check CHAT in config.env, and make sure the bot is an admin of that channel." ;;
    *"not a member"*|*"not enough rights"*|*"administrator rights"*)
      hint="add the bot to the channel as an admin who can post messages." ;;
    *"caption is too long"*)
      hint="the classic post is too long to sit under a picture (the limit is 1024 characters). Shorten classic.html, or leave IMAGE_URL empty." ;;
    *"reply keyboard"*|*"reply markup"*|*"inline keyboard"*|*reply_markup*|*BUTTON*|*[Bb]utton*)
      hint="something is wrong in buttons.json. Each button needs a text and a url, and style has to be primary, success or danger." ;;
    *"can't parse"*)
      hint="there's a formatting mistake in $FILE." ;;
  esac
fi
if [ -n "$hint" ]; then
  echo "Hint: $hint"
fi
if [ "$MODE" = rich ]; then
  echo "If Telegram won't take the rich post, the classic one works everywhere:  sh send.sh classic"
fi
exit 1
