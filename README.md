# Telegram about-me post

Posts my about-me to my Telegram channel through my own bot: Unicode lettering, Telegram Premium emoji, a terminal card, a stack table, a collapsible section, an optional picture on top and three coloured link buttons with Premium icons underneath. There are two versions:

- **rich** (the default) is a Telegram rich message: big title, terminal card, bordered stack table, collapsible section and a quote.
- **classic** is the same content in normal formatting: code chips, a quote, a spoiler. Use it if the rich one isn't accepted or doesn't show properly.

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

Already cloned it? Run `git pull` inside the folder to get the latest files. Your `config.env` is not touched. If git complains about local changes to the other files, `git checkout .` throws those changes away and then `git pull` works.

`Posted to @channel (rich post).` means it worked. The token only ever goes to api.telegram.org.

## Premium emoji (animated icons)

The post and the buttons have 14 emoji slots (listed in `slots.txt`). To use your own Telegram Premium emoji:

1. Open your bot in Telegram and send it **one message** with Premium emoji. Any you like: send 14 in the order `slots.txt` lists and each lands in its own slot, or send a few and they repeat.
2. Run `sh send.sh`. The first time, it finds your emoji in that message, saves their IDs in `emoji.env` (not part of the repo) and posts with them. Until you've sent the message, it tells you so and posts nothing.

- `sh send.sh me` sends the post to your own chat with the bot instead, to see it first.
- `sh send.sh plain` posts with ordinary emoji and never looks for Premium ones.
- To change your emoji later, send the bot a new message and run `sh emoji_ids.sh`. It prints the slot order and waits for you.

**Channels.** Telegram's documentation says bots may use Premium emoji in messages they send to private chats, groups and supergroups when the bot's owner has Premium. Channels aren't mentioned. If a chat refuses them, `send.sh` posts the same thing with ordinary emoji and says so, and `sh send.sh me` shows the Premium look in your own chat. If a channel quietly shows ordinary emoji with no error, forwarding the message from your own chat to the channel is another way to try.

## One-time Telegram setup

1. In @BotFather send `/newbot` and copy the token.
2. Add the bot to the channel as an admin with permission to post messages.

## Picture on top (optional)

Put a direct link to a .jpg or .png in `config.env`:

```sh
IMAGE_URL='https://example.com/me.jpg'
```

Leave it empty and the post goes out without a picture. If your `config.env` is older and has no `IMAGE_URL` line, add one with `nano config.env`.

- The link has to open without logging in, because Telegram fetches the picture itself.
- A picture you upload to this repo works too: use `https://raw.githubusercontent.com/MrDarkNova/darknova-telegram-post/main/FILENAME`.
- **rich:** the picture is the first block of the post.
- **classic:** the picture is sent as a photo and the text becomes its caption. A caption can hold 1024 characters, and `classic.html` is a bit under that. If you make it longer, `send.sh` says so.

## Buttons

The three buttons under the post are in `buttons.json`. Each has a `text`, a `url` and a `style`:

- `"primary"` is blue, `"success"` is green, `"danger"` is red.
- Delete the `style` line and the button gets Telegram's default look.
- The `icon_custom_emoji_id` line holds the slot for the button's Premium icon (`@WEB@`, `@GITHUB@`, `@CHAT@`). `send.sh` swaps it for your emoji ID, or leaves the icon out when you have none. Keep that line.
- Colours need a Telegram app from after February 2026 (Bot API 9.4). Older apps show plain buttons.

## Files

- `send.sh` sends the post. `sh send.sh classic`, `sh send.sh me` and `sh send.sh plain` can be combined, like `sh send.sh classic me`.
- `emoji_ids.sh` saves your Premium emoji IDs in `emoji.env`. `send.sh` runs it by itself the first time.
- `slots.txt` lists the emoji slots, in the order you send your emoji to the bot, with the ordinary emoji for each.
- `rich.html` is the rich post. `classic.html` is the classic post.
- `buttons.json` holds the buttons and their colours.
- `make_post.py` writes both html files for you: change the plain text at the top of it (`em("NAME")` puts in a Premium emoji slot), run `python3 make_post.py` (on iSH: `apk add python3` first) and it turns the letters into the fancy styles. It overwrites `rich.html` and `classic.html`, so use either `make_post.py` or hand edits, not both.
- `config.env.example` is copied to `config.env` on the first run. `config.env` holds the token and is never committed. `emoji.env` holds your emoji IDs and isn't committed either.

## Notes

- Every run posts a new message. Delete the old one in Telegram before posting again.
- Rich messages are new (Telegram Bot API 10.1, June 2026). Older Telegram apps may not show them properly. If Telegram refuses the rich post, `send.sh` prints what it said and points you to `sh send.sh classic`.
- In `rich.html`, line breaks and indentation don't matter; they are squeezed out before sending. For a line break inside a paragraph use `<br/>`. Inside the terminal card (`<pre>`) write a line break as `&#10;` and a leading space as `&#32;`. `<`, `>` and `&` in text must be written as `&lt;`, `&gt;` and `&amp;`.
- Tags used in `rich.html`: `<h1> <h3> <p> <pre> <table bordered> <tr> <th> <td> <details> <summary> <blockquote> <footer> <tg-spoiler>`, plus `<img>` for the picture.
- Handles, e-mail addresses and hashtags are turned into links by Telegram, so keep them as normal letters.
- `classic.html` allows `<b> <i> <u> <s> <code> <pre> <blockquote> <tg-spoiler> <a>`.
- Premium emoji in a post are written `<tg-emoji emoji-id="@STAR@">🌟</tg-emoji>` in the html files: the slot name between the `@` signs becomes the emoji ID when sending, and the emoji inside the tag is what shows if the viewer can't see Premium emoji (also in notifications). Premium emoji can't go inside the terminal card or other code blocks.
- A slot name in `rich.html`, `classic.html` or `buttons.json` has to be listed in `slots.txt`, or `send.sh` stops before sending.
- If something fails, `send.sh` prints what Telegram said, with a hint.
