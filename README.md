# Telegram about-me post

Posts my about-me to my Telegram channel through my own bot. Text only, with real Telegram formatting: bold, italic, a bash code block, quotes, an expandable quote, a spoiler and link buttons.

## Run it

First time on iSH, install the tools: `apk add git curl nano`

```sh
git clone https://github.com/MrDarkNova/darknova-telegram-post.git
cd darknova-telegram-post
sh send.sh        # first run makes config.env, then stops
nano config.env   # paste the bot token between the quotes, and set CHAT to your channel
sh send.sh        # posts to the channel
```

`Posted to @channel.` means it worked. The token only ever goes to api.telegram.org.

## One-time Telegram setup

1. In @BotFather send `/newbot` and copy the token.
2. Add the bot to the channel as an admin with permission to post messages.

## Files

- `send.sh` sends the post. The three buttons under it are set in `MARKUP` near the top.
- `post.html` is the post. Symbols are numeric codes so any terminal keeps them safe: `&#10022;` is ✦, `&#9672;` is ◈, `&#9656;` is ▸ and `&#9790;` is ☾.
- `config.env.example` is copied to `config.env` on the first run. `config.env` holds the token and is never committed.

## Notes

- Every run posts a new message. Delete the old one in Telegram before posting again.
- Edit the text with `nano post.html`. Telegram allows `<b> <i> <u> <s> <code> <pre> <blockquote> <tg-spoiler> <a>`, and `<`, `>` and `&` must be written as `&lt;`, `&gt;` and `&amp;`.
- If something fails, `send.sh` prints what Telegram said, with a hint.
