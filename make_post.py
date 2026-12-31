#!/usr/bin/env python3
"""Builds rich.html and classic.html, the two versions of the post.

Type plain text in the settings below. This script turns it into the fancy Unicode
letters and writes both files next to it. You can also edit the .html files directly.

Premium emoji: every em("NAME") below is a slot from slots.txt. send.sh swaps it for the Premium
emoji ID saved in emoji.env, or for the ordinary emoji from slots.txt when there is none.

Run it (needs python3; on iSH: apk add python3):
    python3 make_post.py
"""
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent

# ---- the text: edit this part -------------------------------------------------------------
NAME = "DarkNova"
REAL_NAME = "victor kumba"
PLACE = "kaduna, nigeria"
HOST = "darknova@kaduna"

# What the terminal card prints: (command, lines it prints)
TERMINAL = [
    ("cat roles.txt", ["full-stack developer", "cybersecurity analyst", "ai specialist",
                       "grey hat hacker", "student @ AFIT"]),
    ("uptime", ["building since sep 2024"]),
]

LANGUAGES = ["JavaScript", "TypeScript", "Python", "Java"]
STACK = [  # (column title, four items, Premium emoji slot)
    ("web", ["HTML", "CSS", "React", "Vite"], "WEB"),
    ("core", ["Node.js", "Express", "REST", "MongoDB"], "CORE"),
    ("ship", ["Git", "GitHub", "Vercel", "Render"], "SHIP"),
]
BADGES = ["DEV", "SEC", "AI", "HACK", "EDU"]   # the row of icons: developer, security, AI, hacker, student

QUOTE = "Introvert by nature, so I do most of my talking through code."

FOLD_TITLE = "off the keyboard"
FOLD_LINES = [
    "I love programming and watching movies.",
    "I like owning a project end to end: the interface, the API and the deploy.",
    "Cybersecurity and AI are the other corners of tech I spend time in.",
]
FOLD_SPOILER = "Send me a movie recommendation and you'll make my day."

CONTACTS = [("say hi", "@nova_loves_lucy", "CHAT"), ("mail", "contact@mrdarknova.indevs.in", "MAIL")]
HASHTAGS = "#about #darknova"

# ---- the look (symbols are written as codes so this file stays plain ASCII) ---------------
STAR = "\u2726"                                            # four-pointed star
DOT = "\u27e1"                                             # white concave-sided diamond
LB, RB = "\u27e6", "\u27e7"                                # white square brackets
FADE = "\u2591\u2592\u2593\u2588\u2593\u2592\u2591"        # light to dark and back
ORNAMENT = f"{FADE} \u263e {FADE}"                         # fade, crescent moon, fade
PROMPT_TOP, PROMPT_LOW = "\u250c\u2500\u2500[ ", "\u2514\u2500$ "   # terminal prompt corners
TREE_MID, TREE_END = "\u251c\u2500", "\u2514\u2500"        # tree branches


def load_slots():
    """slots.txt: NAME|ordinary emoji|note. Returns {NAME: ordinary emoji}."""
    slots = {}
    for line in (HERE / "slots.txt").read_text(encoding="utf-8").splitlines():
        if line.strip() and not line.startswith("#"):
            name, ordinary, _note = line.split("|", 2)
            slots[name] = ordinary
    return slots


SLOTS = load_slots()


def em(name):
    """A Premium emoji slot. The ordinary emoji inside is what shows without a Premium emoji."""
    return f'<tg-emoji emoji-id="@{name}@">{SLOTS[name]}</tg-emoji>'


def badges():
    return " ".join(em(s) for s in BADGES)


def _shift(s, caps, small, digits=None):
    out = []
    for ch in s:
        if "A" <= ch <= "Z":
            out.append(chr(caps + ord(ch) - 65))
        elif "a" <= ch <= "z":
            out.append(chr(small + ord(ch) - 97))
        elif digits is not None and "0" <= ch <= "9":
            out.append(chr(digits + ord(ch) - 48))
        else:
            out.append(ch)
    return "".join(out)


def fraktur(s):
    return _shift(s, 0x1D56C, 0x1D586)             # bold blackletter


def sans_bold(s):
    return _shift(s, 0x1D5D4, 0x1D5EE, 0x1D7EC)    # bold sans-serif


def mono(s):
    return _shift(s, 0x1D670, 0x1D68A, 0x1D7F6)    # monospace


_SMALL = ("\u1d00\u0299\u1d04\u1d05\u1d07\ua730\u0262\u029c\u026a\u1d0a\u1d0b\u029f\u1d0d"
          "\u0274\u1d0f\u1d18\u01eb\u0280\ua731\u1d1b\u1d1c\u1d20\u1d21x\u028f\u1d22")
SMALL_CAPS = dict(zip("abcdefghijklmnopqrstuvwxyz", _SMALL))


def small_caps(s):
    return "".join(SMALL_CAPS.get(c.lower(), c) if c.isascii() and c.isalpha() else c for c in s)


def label(s):
    return f"{LB} {sans_bold(s.upper())} {RB}"


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def terminal_lines():
    lines = []
    for i, (cmd, printed) in enumerate(TERMINAL):
        if i:
            lines.append("")
        lines.append(f"{PROMPT_TOP}{HOST} ]")
        lines.append(f"{PROMPT_LOW}{cmd}")
        for j, item in enumerate(printed):
            lines.append(f"   {TREE_END if j == len(printed) - 1 else TREE_MID} {item}")
    return lines


def pre_text_rich(lines):
    """Line breaks and runs of spaces are written as numeric codes, because send.sh squeezes
    plain line breaks and extra spaces out of rich.html."""
    out = []
    for line in lines:
        text, i = esc(line), 0
        while i < len(text) and text[i] == " ":
            i += 1
        out.append("&#32;" * i + text[i:])
    return "&#10;".join(out)


def build_rich():
    cols = len(STACK)
    rows = max(len(items) for _, items, _ in STACK)
    L = [
        f"<h1>{em('STAR')} {fraktur(NAME)} {em('STAR')}</h1>",
        f"<p>{small_caps(REAL_NAME)} {DOT} {em('PIN')} {small_caps(PLACE)}</p>",
        f"<p>{ORNAMENT}</p>",
        f"<p>{badges()}</p>",
        f'<pre><code class="language-bash">{pre_text_rich(terminal_lines())}</code></pre>',
        f"<h3>{label('stack')}</h3>",
        "<table bordered>",
        "<tr>" + "".join(f"<th>{em(slot)} {sans_bold(t.upper())}</th>" for t, _, slot in STACK) + "</tr>",
    ]
    for r in range(rows):
        L.append("<tr>" + "".join(f"<td>{mono(items[r]) if r < len(items) else ''}</td>"
                                  for _, items, _ in STACK) + "</tr>")
    langs = f" {DOT} ".join(mono(x) for x in LANGUAGES)
    L += [f'<tr><td colspan="{cols}">{em("DEV")} {small_caps("languages")} {DOT} {langs}</td></tr>', "</table>"]
    L.append(f"<details><summary>{em('MOVIE')} {label(FOLD_TITLE)}</summary>")
    L += [f"<p>{mono(esc(t))}</p>" for t in FOLD_LINES]
    L += [f"<p><tg-spoiler>{mono(esc(FOLD_SPOILER))}</tg-spoiler></p>", "</details>"]
    L.append(f"<blockquote>{esc(QUOTE)}</blockquote>")
    L += [f"<p>{em(slot)} {small_caps(lab)} {DOT} {esc(val)}</p>" for lab, val, slot in CONTACTS]
    L.append(f"<footer>{esc(HASHTAGS)}</footer>")
    return "\n".join(L) + "\n"


def build_classic():
    chips = lambda items: " ".join(f"<code>{esc(x)}</code>" for x in items)
    L = [
        f"{em('STAR')} {fraktur(NAME)} {em('STAR')}",
        f"{small_caps(REAL_NAME)} {DOT} {em('PIN')} {small_caps(PLACE)}",
        ORNAMENT,
        badges(),
        "",
        '<pre><code class="language-bash">' + esc("\n".join(terminal_lines())) + "</code></pre>",
        "",
        f"<blockquote>{esc(QUOTE)}</blockquote>",
        "",
        label("stack"),
    ]
    for title, items, slot in [("languages", LANGUAGES, "DEV")] + STACK:
        L += [f"{em(slot)} {small_caps(title)}", chips(items)]
    fold = [f"{em('MOVIE')} {label(FOLD_TITLE)}"] + [esc(t) for t in FOLD_LINES]
    fold.append(f"<tg-spoiler>{esc(FOLD_SPOILER)}</tg-spoiler>")
    L += ["", "<blockquote expandable>" + "\n".join(fold) + "</blockquote>", ""]
    L += [f"{em(slot)} {small_caps(lab)} {DOT} {esc(val)}" for lab, val, slot in CONTACTS]
    L.append(esc(HASHTAGS))
    return "\n".join(L) + "\n"


if __name__ == "__main__":
    out = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else HERE
    (out / "rich.html").write_text(build_rich(), encoding="utf-8")
    (out / "classic.html").write_text(build_classic(), encoding="utf-8")
    print(f"wrote rich.html and classic.html in {out}")
