#!/bin/sh
# Posts your about-me to your Telegram channel through your own bot.
#
#   sh send.sh            sends the rich post    (rich.html: table, divider, collapsible section)
#   sh send.sh classic    sends the classic post (classic.html: normal formatting)
#   sh send.sh me         sends it to your own chat with the bot instead (a safe way to see it first)
#   sh send.sh plain      leaves out your Premium emoji and uses ordinary emoji
#
# The words can be combined, like:  sh send.sh classic me
# Both posts come with the coloured buttons from buttons.json.
# Put a picture link in IMAGE_URL (config.env) and the picture goes on top.
# Premium emoji: send your bot ONE message with Premium emoji, then run this. It finds them by itself
# the first time and saves them in emoji.env. If Telegram won't take them in a chat, it posts with
# ordinary emoji instead and says so.
set -eu
cd "$(dirname "$0")"

usage() {
  echo "Usage: sh send.sh [rich|classic] [me] [plain]"
  echo "  rich | classic   which version of the post (default: rich)"
  echo "  me               send it to your own chat with the bot, to see how it looks first"
  echo "  plain            use ordinary emoji instead of your Premium emoji"
  exit 1
}

MODE=rich
TARGET=channel
PLAIN=0
for arg in "$@"; do
  case "$arg" in
    rich|classic) MODE="$arg" ;;
    me) TARGET=me ;;
    plain) PLAIN=1 ;;
    *) usage ;;
  esac
done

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

if ! command -v curl >/dev/null 2>&1; then
  echo "curl is missing. Install it with:  apk add curl"
  exit 1
fi

# Your Premium emoji IDs (and your chat with the bot) live in emoji.env. emoji_ids.sh makes it.
if [ -f emoji.env ]; then
  . ./emoji.env
fi

# No emoji saved yet? Look in the messages sent to the bot for Premium emoji and save them.
if [ "$PLAIN" = 0 ] && ! grep -qs '^ID_[A-Z0-9_]*=' emoji.env; then
  if [ -f emoji_ids.sh ] && sh ./emoji_ids.sh auto; then
    . ./emoji.env
  fi
fi

if [ "$PLAIN" = 0 ] && [ ! -f emoji.env ]; then
  echo "One quick thing first: I need your Premium emoji."
  echo "Open your bot in Telegram and send it ONE message with some Premium emoji (any you like)."
  echo "Then run  sh send.sh  again.   (To post without them:  sh send.sh plain)"
  exit 1
fi

if [ "$TARGET" = me ]; then
  DEST="${ME_CHAT:-}"
  if [ -z "$DEST" ]; then
    echo "I don't know your chat with the bot yet. Open your bot in Telegram, send it ONE message"
    echo "with some Premium emoji, then run:  sh emoji_ids.sh"
    exit 1
  fi
else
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
  DEST="$CHAT"
fi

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

FILE="$MODE.html"
if [ ! -f "$FILE" ]; then
  echo "$FILE is missing. Get the latest files with:  git pull"
  exit 1
fi

if [ ! -f buttons.json ]; then
  echo "buttons.json is missing. Get the latest files with:  git pull"
  exit 1
fi

if [ ! -f slots.txt ]; then
  echo "slots.txt is missing. Get the latest files with:  git pull"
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

# Writes the sed script that fills in the Premium emoji. For every slot in slots.txt:
#   - the slot has an ID in emoji.env: the placeholder @SLOT@ becomes that ID, in the post and on the buttons
#   - the slot has no ID (or you said "plain"): the post keeps its ordinary emoji and the button icon is left out
make_emoji_script() {
  : > "$1"
  while IFS='|' read -r slot ordinary note; do
    case "$slot" in
      ""|"#"*) continue ;;
      *[!A-Z0-9_]*)
        echo "slots.txt has a slot name I can't use: $slot (capital letters, digits and _ only)"
        exit 1 ;;
    esac
    id=""
    if [ "$PLAIN" = 0 ]; then
      eval "id=\${ID_$slot:-}"
    fi
    case "$id" in
      "") ;;
      *[!0-9]*)
        echo "ID_$slot in emoji.env isn't a number. Make emoji.env again with:  sh emoji_ids.sh"
        exit 1 ;;
    esac
    if [ -n "$id" ]; then
      printf '%s\n' \
        "s/emoji-id=\"@$slot@\"/emoji-id=\"$id\"/g" \
        "s/(\"icon_custom_emoji_id\"[[:space:]]*:[[:space:]]*)\"@$slot@\"/\\1\"$id\"/g" >> "$1"
    else
      printf '%s\n' \
        "s/<tg-emoji emoji-id=\"@$slot@\">([^<]*)<\\/tg-emoji>/\\1/g" \
        "s/\"icon_custom_emoji_id\"[[:space:]]*:[[:space:]]*\"@$slot@\"[[:space:]]*,[[:space:]]*//g" \
        "s/,[[:space:]]*\"icon_custom_emoji_id\"[[:space:]]*:[[:space:]]*\"@$slot@\"//g" >> "$1"
    fi
  done < slots.txt
}

TMPD=$(mktemp -d) || { echo "Couldn't make a temporary folder."; exit 1; }
trap 'rm -rf "$TMPD"' EXIT

# Fills $TMPD/post.html and $TMPD/buttons.json from the post and the buttons, with the emoji slots filled in.
build_post() {
  make_emoji_script "$TMPD/emoji.sed"
  sed -E -f "$TMPD/emoji.sed" "$FILE" > "$TMPD/post.html"
  sed -E -f "$TMPD/emoji.sed" buttons.json > "$TMPD/buttons.json"

  # A slot name that slots.txt doesn't list would reach Telegram as "@NAME@". Stop here instead.
  stray=$(cat "$TMPD/post.html" "$TMPD/buttons.json" | grep -o '"@[A-Za-z0-9_]*@"' | head -n 1 || true)
  if [ -n "$stray" ]; then
    echo "Premium emoji slot $stray is used in $FILE or buttons.json, but slots.txt doesn't list it."
    echo "Fix the name, or add it to slots.txt."
    exit 1
  fi

  PREMIUM=0
  if grep -q '<tg-emoji emoji-id="[0-9]' "$TMPD/post.html" || grep -q '"icon_custom_emoji_id"' "$TMPD/buttons.json"; then
    PREMIUM=1
  fi
}

# Sends the post and leaves Telegram's answer in $resp.
send_post() {
  if [ "$MODE" = rich ]; then
    html=$(tidy "$TMPD/post.html")
    if [ -n "$IMAGE_URL" ]; then
      src=$(printf '%s' "$IMAGE_URL" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g')
      html="<img src=\"$src\" alt=\"DarkNova\"/>$html"
    fi
    html=$(printf '%s' "$html" | json_escape)
    resp=$(curl -sS "$API/bot$TOKEN/sendRichMessage" \
      --data-urlencode "chat_id=$DEST" \
      --data-urlencode "rich_message={\"html\":\"$html\"}" \
      --data-urlencode "reply_markup@$TMPD/buttons.json") || cannot_reach
  elif [ -n "$IMAGE_URL" ]; then
    resp=$(curl -sS "$API/bot$TOKEN/sendPhoto" \
      --data-urlencode "chat_id=$DEST" \
      --data-urlencode "photo=$IMAGE_URL" \
      -d parse_mode=HTML \
      --data-urlencode "caption@$TMPD/post.html" \
      --data-urlencode "reply_markup@$TMPD/buttons.json") || cannot_reach
  else
    resp=$(curl -sS "$API/bot$TOKEN/sendMessage" \
      --data-urlencode "chat_id=$DEST" \
      -d parse_mode=HTML \
      --data-urlencode "text@$TMPD/post.html" \
      --data-urlencode 'link_preview_options={"is_disabled":true}' \
      --data-urlencode "reply_markup@$TMPD/buttons.json") || cannot_reach
  fi
}

is_ok() {
  printf '%s' "$1" | grep -Eq '"ok"[[:space:]]*:[[:space:]]*true'
}

build_post
send_post

# Telegram may refuse Premium emoji in some chats. Then post the same thing with ordinary emoji,
# unless the problem is the token or the chat, which ordinary emoji can't fix.
NOTE=""
if [ "$PREMIUM" = 1 ] && ! is_ok "$resp"; then
  case "$resp" in
    *Unauthorized*|*"Not Found"*|*"chat not found"*|*"not a member"*|*"not enough rights"*|*"administrator rights"*) ;;
    *)
      first="$resp"
      PLAIN=1
      build_post
      send_post
      if is_ok "$resp"; then
        NOTE="Telegram didn't accept the Premium emoji in this chat, so I posted it with ordinary emoji instead."
        NOTE="$NOTE Telegram said: $first"
      fi ;;
  esac
fi

if is_ok "$resp"; then
  if [ -n "$NOTE" ]; then
    echo "$NOTE"
    if [ "$TARGET" != me ]; then
      echo "To see the Premium look, post to your own chat with the bot:  sh send.sh me"
    fi
  fi
  what="$MODE post"
  if [ -n "$IMAGE_URL" ]; then
    what="$what, with picture"
  fi
  if [ "$PREMIUM" = 1 ]; then
    what="$what, with Premium emoji"
  fi
  if [ "$TARGET" = me ]; then
    echo "Posted to your chat with the bot ($what)."
  else
    echo "Posted to $CHAT ($what)."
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
