#!/usr/bin/env python3
"""Erzeugt die PDFs der Exportunterlagen aus den Markdown-Quellen.

Aufruf: python3 tool/build_export_pdfs.py
Braucht: Python-Paket `markdown` und Google Chrome (headless).
Quelle:  docs/export-compliance/*.md   Ziel: gleichnamige .pdf daneben.
Gestaltung: AURORA wie die Unterlagen des Ernährungstagebuchs (Titelblock, Tokens, Light-Theme); Schriften aus
assets/fonts (IBM Plex Sans, IBM Plex Mono, Space Grotesk), App-Symbol aus assets/icon.
"""
import html
import pathlib
import re
import subprocess
import sys
import tempfile

import markdown

ROOT = pathlib.Path(__file__).resolve().parent.parent
DIR = ROOT / "docs" / "export-compliance"
FONTS = ROOT / "assets" / "fonts"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
DOCS = {
    "encryption-description-en.md": ("en", "FamilyNexus – Description of Cryptographic Functionality"),
    "description-chiffrement-fr.md": ("fr", "FamilyNexus – Description des fonctions cryptographiques"),
    # Unterlagen für die französische Verschlüsselungsdeklaration (ANSSI).
    "Verschluesselung.md": ("de", "FamilyNexus – Verschlüsselung der App und der Daten"),
    "Franzoesische-Verschluesselungsdeklaration.md": ("de", "FamilyNexus – Französische Verschlüsselungsdeklaration"),
    "French-Encryption-Declaration.md": ("en", "FamilyNexus – French Encryption Declaration"),
    "ANSSI-Produktbeschreibung.de.md": ("de", "FamilyNexus – Produktbeschreibung"),
    "ANSSI-Commercial-Brochure.en.md": ("en", "FamilyNexus – Commercial Brochure"),
    "ANSSI-Technische-Beschreibung.de.md": ("de", "FamilyNexus – Technische Beschreibung"),
    "ANSSI-Technical-Brochure.en.md": ("en", "FamilyNexus – Technical Brochure"),
}

ICON = ROOT / "assets" / "icon" / "app_icon.png"
KICKER = {"de": "Unterlagen zur Verschlüsselung", "en": "Encryption documentation", "fr": "Documentation relative au chiffrement"}
PAGE = {"de": ("Seite ", " von "), "en": ("Page ", " of "), "fr": ("Page ", " sur ")}

# AURORA-Gestaltung wie die Unterlagen des Ernährungstagebuchs (dort tool/docs_pdf.py und tool/e2e_bericht.py):
# Titelblock als Karte mit Marke und Dachzeile, Abschnittsüberschriften mit Linie, Tabellen nur mit waagerechten
# Linien, Hinweise als Kasten, Fußzeile mit Titel und Seitenzahl. Farben, Radien und Schriften nur über Tokens.
CSS = """
@font-face { font-family: 'Space Grotesk'; font-weight: 300 700; src: url('__F__/SpaceGrotesk-Variable.ttf'); }
@font-face { font-family: 'IBM Plex Sans'; font-weight: 100 700; src: url('__F__/IBMPlexSans-Variable.ttf'); }
@font-face { font-family: 'IBM Plex Mono'; font-weight: 400; src: url('__F__/IBMPlexMono-Regular.ttf'); }
@font-face { font-family: 'IBM Plex Mono'; font-weight: 500; src: url('__F__/IBMPlexMono-Medium.ttf'); }
:root {
  --primary: #0f766e; --primary-dark: #0b5f58; --primary-light: #14b8a6;
  --success: #15803d; --warning: #b45309; --danger: #b91c1c; --info: #0284c7;
  --bg-body: #f6f7fb; --bg-primary: #ffffff; --bg-secondary: #eff3f8; --bg-tertiary: #e6edf6;
  --text-primary: #0f172a; --text-secondary: #334155; --text-muted: #64748b;
  --border-primary: #d7e0ea; --border-secondary: #c1cbd8;
  --font-display: 'Space Grotesk', 'IBM Plex Sans', system-ui, sans-serif;
  --font-sans: 'IBM Plex Sans', 'Helvetica Neue', Arial, sans-serif;
  --font-mono: 'IBM Plex Mono', Consolas, monospace;
  --radius-sm: 8px; --radius-md: 12px; --radius-full: 9999px;
  --space-1: 4px; --space-2: 8px; --space-3: 12px; --space-4: 16px; --space-6: 24px; --space-8: 32px;
}
@page { size: A4; margin: 16mm 14mm 18mm 14mm;
  @bottom-left { content: "__FOOT__"; font: 400 7.5pt 'IBM Plex Sans', sans-serif; color: #64748b; }
  @bottom-right { content: "__P1__" counter(page) "__P2__" counter(pages); font: 400 7.5pt 'IBM Plex Mono', monospace; color: #64748b; }
}
@page :first { margin-top: 14mm; }
* { box-sizing: border-box; }
html { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
body { margin: 0; font-family: var(--font-sans); font-size: 9.5pt; line-height: 1.5; color: var(--text-primary); background: var(--bg-primary); }
h1, h2, h3, h4 { font-family: var(--font-display); font-weight: 600; letter-spacing: -0.01em; line-height: 1.2; color: var(--text-primary); margin: 0; }
h1 { font-size: 21pt; }
h2 { font-size: 15pt; color: var(--primary-dark); margin: var(--space-8) 0 var(--space-3); padding-bottom: var(--space-2); border-bottom: 1px solid var(--border-primary); break-after: avoid; }
h3 { font-size: 11.5pt; margin: var(--space-6) 0 var(--space-2); break-after: avoid; }
h4 { font-size: 10pt; margin: var(--space-4) 0 var(--space-2); break-after: avoid; }
p { margin: 0 0 var(--space-2); }
ul { margin: 0 0 var(--space-2); padding-left: 1.2em; }
ol { margin: 0 0 var(--space-2); padding-left: 1.5em; }
li { margin-bottom: 2px; }
li > ul, li > ol { margin-top: 2px; }
strong { font-weight: 600; }
code { font-family: var(--font-mono); font-size: 0.92em; background: var(--bg-secondary); border-radius: 4px; padding: 0 3px; overflow-wrap: anywhere; }
a { color: var(--primary); text-decoration: none; }
.cover { border: 1px solid var(--border-primary); border-radius: var(--radius-md); background: var(--bg-body); padding: var(--space-6); margin-bottom: var(--space-6); }
.cover .brand { display: flex; align-items: center; gap: var(--space-3); margin-bottom: var(--space-6); }
.cover .brand img { height: 30px; border-radius: 7px; }
.cover .brand b { font-family: var(--font-display); font-weight: 600; font-size: 11pt; color: var(--text-primary); margin-left: calc(-1 * var(--space-1)); }
.cover .brand span { font-family: var(--font-display); font-weight: 600; font-size: 11pt; color: var(--primary-dark); margin-left: var(--space-2); }
.cover .kicker { font-size: 8pt; font-weight: 600; letter-spacing: 0.08em; text-transform: uppercase; color: var(--primary); margin-bottom: var(--space-1); }
.cover .lead { font-size: 9.5pt; color: var(--text-secondary); margin-top: var(--space-2); margin-bottom: 0; }
.cover .lead + .lead { margin-top: var(--space-1); }
.cover .lead em { font-style: normal; }
table { width: 100%; border-collapse: collapse; margin: var(--space-2) 0 var(--space-4); font-size: 8.5pt; }
thead { display: table-header-group; }
th { text-align: left; font-weight: 600; background: var(--bg-secondary); color: var(--text-secondary); padding: 4px 6px; border-bottom: 1px solid var(--border-secondary); }
td { padding: 4px 6px; border-bottom: 1px solid var(--border-primary); vertical-align: top; overflow-wrap: anywhere; }
tr { break-inside: avoid; }
.note { border: 1px solid var(--border-primary); border-left: 4px solid var(--info); border-radius: var(--radius-sm); background: var(--bg-body); padding: var(--space-2) var(--space-3); margin: var(--space-2) 0 var(--space-4); font-size: 8.5pt; }
.note.warn { border-left-color: var(--warning); }
.note p { margin: 0; }
pre { font-family: var(--font-mono); font-size: 8pt; line-height: 1.4; background: var(--bg-secondary); border: 1px solid var(--border-primary); border-radius: var(--radius-sm); padding: var(--space-2) var(--space-3); white-space: pre-wrap; overflow-wrap: anywhere; margin: var(--space-1) 0 var(--space-3); }
pre code { background: none; padding: 0; font-size: 1em; }
"""


def build(name, lang, title):
    src = (DIR / name).read_text(encoding="utf-8")
    body = markdown.markdown(src, extensions=["tables", "sane_lists", "fenced_code"])
    # Hinweise (Zitatblöcke) als Kasten; Tabellenköpfe ohne Text entfallen.
    body = body.replace("<blockquote>", '<div class="note warn">').replace("</blockquote>", "</div>")
    body = re.sub(r"<thead>\s*<tr>\s*(?:<th[^>]*>\s*</th>\s*)+</tr>\s*</thead>", "", body)
    # Titelblock: Überschrift 1 und die Absätze direkt darunter (Stand, Bezug).
    m = re.match(r"\s*(<h1>.*?</h1>)\s*((?:<p>.*?</p>\s*)*)", body, re.S)
    h1, leads, rest = (m.group(1), m.group(2), body[m.end():]) if m else (f"<h1>{html.escape(title)}</h1>", "", body)
    leads = leads.replace("<p>", '<p class="lead">')
    logo = f'<img src="{ICON.as_uri()}" alt="">' if ICON.exists() else ""
    cover = (
        f'<section class="cover"><div class="brand">{logo}<b>FamilyNexus</b><span>inneso.de</span></div>'
        f'<div class="kicker">{KICKER[lang]}</div>{h1}{leads}</section>'
    )
    p1, p2 = PAGE[lang]
    css = (CSS.replace("__F__", FONTS.as_uri()).replace("__FOOT__", title.replace('"', "'"))
           .replace("__P1__", p1).replace("__P2__", p2))
    page = (
        f'<!doctype html><html lang="{lang}" data-theme="light"><head><meta charset="utf-8">'
        f"<title>{html.escape(title)}</title><style>{css}</style></head><body>{cover}{rest}</body></html>"
    )
    out = DIR / name.replace(".md", ".pdf")
    with tempfile.TemporaryDirectory() as tmp:
        f = pathlib.Path(tmp) / "doc.html"
        f.write_text(page, encoding="utf-8")
        subprocess.run(
            [CHROME, "--headless=new", "--disable-gpu", "--no-pdf-header-footer", "--allow-file-access-from-files",
             f"--print-to-pdf={out}", f.as_uri()],
            check=True, capture_output=True, timeout=120,
        )
    print("geschrieben:", out.relative_to(ROOT))


if __name__ == "__main__":
    if not pathlib.Path(CHROME).exists():
        sys.exit("Google Chrome nicht gefunden: " + CHROME)
    for n, (lang, title) in DOCS.items():
        build(n, lang, title)
