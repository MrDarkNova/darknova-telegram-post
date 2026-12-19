# Telegram about-me post

Posts my about-me to my Telegram channel through my own bot. Text only, with three link buttons under it. There are two versions:

- **rich** (the default) is a Telegram rich message: a big title, divider lines, a bordered profile table, a collapsible section and a pull quote, all in monospace-style letters.
- **classic** is the normal-formatting version: bold, italic, a bash code block, quotes, a spoiler. Use it if the rich one isn't accepted or doesn't show properly.

## Run it

First time on iSH, install the tools: `apk add git curl nano`

```sh
git clone https://github.com/MrDarkNova/darknova-telegram-post.git
cd darknova-telegram-post
sh send.sh        # first run makes config.env, then stops
nano config.env   # paste the bot token between the quotes
sh send.sh        # posts the rich version to the channel
sh send.sh classic   # or: posts the classic version instead
```

Already cloned it? Run `git pull` inside the folder to get the latest files. Your `config.env` is not touched.

`Posted to @channel (rich post).` means it worked. The token only ever goes to api.telegram.org.

## One-time Telegram setup

1. In @BotFather send `/newbot` and copy the token.
2. Add the bot to the channel as an admin with permission to post messages.

## Files

- `send.sh` sends the post. The three buttons under it are set in `MARKUP` near the top.
- `rich.html` is the rich post. `classic.html` is the classic post.
- `make_post.py` writes `rich.html` for you: change the plain text at the top of it, run `python3 make_post.py` (on iSH: `apk add python3` first) and it turns the letters into the monospace style. You can also edit `rich.html` directly.
- `config.env.example` is copied to `config.env` on the first run. `config.env` holds the token and is never committed.

## Notes

- Every run posts a new message. Delete the old one in Telegram before posting again.
- Rich messages are new (Telegram Bot API 10.1, June 2026). Older Telegram apps may not show them properly. If Telegram refuses the rich post, `send.sh` prints what it said and points you to `sh send.sh classic`.
- In `rich.html`, line breaks and indentation don't matter; they are squeezed out before sending. For a line break inside a paragraph use `<br/>`. Tags used: `<h1> <hr/> <table bordered> <caption> <tr> <th> <td> <details> <summary> <aside> <cite> <p> <footer> <tg-spoiler>`. `<`, `>` and `&` in text must be written as `&lt;`, `&gt;` and `&amp;`.
- Handles, e-mail addresses and hashtags are turned into links by Telegram, so keep them as normal letters.
- `classic.html` allows `<b> <i> <u> <s> <code> <pre> <blockquote> <tg-spoiler> <a>`.
- If something fails, `send.sh` prints what Telegram said, with a hint.
