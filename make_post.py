#!/usr/bin/env python3
"""Builds rich.html, the rich-message version of the post.

Type plain letters in the text below. This turns them into the monospace letters
(for example DARKNOVA becomes the monospace-style capitals) and writes rich.html.
You can also skip this and edit rich.html directly.

Run it (needs python3, on iSH: apk add python3):
    python3 make_post.py
"""
import pathlib
import sys

OUT = pathlib.Path(__file__).resolve().parent / "rich.html"

TITLE = "DARKNOVA DEV TELEGRAM PORTFOLIO"
TABLE_TITLE = "PROFILE DETAILS"

# (icon, label, value). A value can be a string or a list that gets joined with the arrow.
ROWS = [
    ("\u2726", "NAME", ["VICTOR KUMBA", "DARKNOVA"]),
    ("\u2318", "ROLE", "FULL-STACK DEVELOPER"),
    ("\u263e", "SPECIAL", ["CYBERSECURITY ANALYST", "AI SPECIALIST", "GREY HAT HACKER"]),
    ("\u25c8", "SKILLS", "JAVASCRIPT, TYPESCRIPT, PYTHON, JAVA"),
    ("\u25d0", "FRONTEND", ["HTML", "CSS", "REACT", "VITE"]),
    ("\u25d1", "BACKEND", ["NODE.JS", "EXPRESS", "REST", "MONGODB"]),
    ("\u27a4", "SHIP", ["GIT", "GITHUB", "VERCEL", "RENDER"]),
    ("\u25c6", "FOCUS", ["INTERFACE", "API", "DEPLOY"]),
    ("\u25ce", "BASE", "KADUNA, NIGERIA"),
    ("\u2756", "STATUS", ["STUDENT @ AFIT", "BUILDING SINCE SEP 2024"]),
    ("\u2661", "LOVES", ["PROGRAMMING", "MOVIES"]),
    ("\u2727", "VIBE", "INTROVERT"),
]

# The collapsible part. Plain sentences; the last one is hidden behind a spoiler.
FOLD_TITLE = "OFF THE KEYBOARD"
FOLD_LINES = [
    "I love programming, and I love movies just as much.",
    "I like owning a project end to end: the interface, the API and the deploy.",
    "Cybersecurity and AI are the other corners of tech I spend time in.",
]
FOLD_SPOILER = "Send me a movie recommendation and you'll make my day."

PULL_QUOTE = "I DO MOST OF MY TALKING THROUGH CODE."
PULL_QUOTE_BY = "DARKNOVA"

# Handles and e-mail stay as normal letters so Telegram turns them into links.
CONTACT_LINES = [
    ("SAY HI", "@nova_loves_lucy"),
    ("MAIL", "contact@mrdarknova.indevs.in"),
]
HASHTAGS = "#about #darknova"

ARROW = " \u27aa "


def mono(s):
    out = []
    for ch in s:
        if "A" <= ch <= "Z":
            out.append(chr(0x1D670 + ord(ch) - 65))
        elif "a" <= ch <= "z":
            out.append(chr(0x1D68A + ord(ch) - 97))
        elif "0" <= ch <= "9":
            out.append(chr(0x1D7F6 + ord(ch) - 48))
        else:
            out.append(ch)
    return "".join(out)


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def value(v):
    if isinstance(v, str):
        v = [v]
    return ARROW.join(mono(esc(x)) for x in v)


def build():
    lines = [
        f"<h1>{mono(esc(TITLE))}</h1>",
        "<hr/>",
        "<table bordered>",
        f"<caption>{mono(esc(TABLE_TITLE))}</caption>",
    ]
    for i, (icon, label, v) in enumerate(ROWS):
        tag = "th" if i == 0 else "td"
        lines.append(f"<tr><{tag}>{icon} {mono(label)}</{tag}><{tag}>{value(v)}</{tag}></tr>")
    lines += ["</table>", "<hr/>", "<details>", f"<summary>{mono(esc(FOLD_TITLE))}</summary>"]
    lines += [f"<p>{mono(esc(t))}</p>" for t in FOLD_LINES]
    lines += [f"<p><tg-spoiler>{mono(esc(FOLD_SPOILER))}</tg-spoiler></p>", "</details>"]
    lines.append(f"<aside>{mono(esc(PULL_QUOTE))}<cite>{mono(esc(PULL_QUOTE_BY))}</cite></aside>")
    for label, text in CONTACT_LINES:
        lines.append(f"<p>{mono(label)}{ARROW}{esc(text)}</p>")
    lines.append(f"<footer>{esc(HASHTAGS)}</footer>")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    out = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    out.write_text(build(), encoding="utf-8")
    print(f"wrote {out}")
