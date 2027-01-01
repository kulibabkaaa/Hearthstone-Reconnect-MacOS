"""Checks that the Chinese and Russian website pages and READMEs keep up with the English ones.

Usage: check-translations.py <project folder>. Prints what is out of step and exits 1, or exits 0.
"""
import json
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
site = "https://kulibabkaaa.github.io/Hearthstone-Reconnect-MacOS/"
pages = {"en": "", "zh-Hans": "zh/", "ru": "ru/"}
problems = []

# The website: same links, file versions and app version as the English page, and each page says what language it is.
html = {lang: (root / "docs" / path / "index.html").read_text(encoding="utf-8") for lang, path in pages.items()}


def links(text):
    return re.findall(r'href="(https?://[^"]+|mailto:[^"]+|#[^"]+)"', re.sub(r"<link[^>]*>", "", text))


def tags(text):
    return re.findall(r"<([a-z][a-z0-9]*)", re.sub(r"<(script|!--).*?(</script>|-->)", "", text, flags=re.S))


def statistics(text):
    # "15,000+" and "15 000+" are the same number.
    return [re.sub(r"\D", "", number) for number in re.findall(r'data-number="([^"]+)"', text)]


sitemap = (root / "docs/sitemap.xml").read_text(encoding="utf-8")
for lang, text in html.items():
    address = site + pages[lang]
    folder = root / "docs" / pages[lang]
    for local in re.findall(r'(?:href|src|poster)="(?!https?:|mailto:|#|data:)([^"?]+)', text):
        target = (folder / local).resolve()
        if not target.is_file() and not (target / "index.html").is_file():
            problems.append(f"docs, {lang}: {local} leads nowhere")
    if sitemap.count(f"<loc>{address}</loc>") != 1 or sitemap.count(f'hreflang="{lang}" href="{address}"') != len(pages):
        problems.append(f"docs/sitemap.xml: {address} is missing or not linked from every page")
    if f'<html lang="{lang}">' not in text:
        problems.append(f"docs, {lang}: wrong lang")
    if not re.search(rf'rel="canonical"\s+href="{re.escape(address)}"', text):
        problems.append(f"docs, {lang}: wrong canonical address")
    for other, path in [*pages.items(), ("x-default", "")]:
        if f'hreflang="{other}" href="{site}{path}"' not in text:
            problems.append(f"docs, {lang}: no hreflang link for {other}")
    for what, found in {
        "parts of the page": tags,
        "statistics": statistics,
        "links": links,
        "?v= file versions": lambda t: re.findall(r'\?v=[^"]+', t),
        "app version": lambda t: re.findall(r"\d+\.\d+\.\d+", t),
    }.items():
        if found(text) != found(html["en"]):
            problems.append(f"docs, {lang}: {what} differ from the English page")

# The READMEs: current download near the top, linked from the English one, and buttons named as the app names them.
version = re.search(r"MARKETING_VERSION:\s*\"?([\d.]+)", (root / "project.yml").read_text()).group(1)
strings = json.loads((root / "Resources/Localizable.xcstrings").read_text(encoding="utf-8"))["strings"]
english = (root / "README.md").read_text(encoding="utf-8")
buttons = [
    "Set Up Reconnect", "Keep HSTracker working", "Overlays", "Lobby info", "Reconnect button", "Reset Layout",
    "Language", "Check for Updates…", "Report a Bug…", "Uninstall HS Reconnect…",
]


def readme_links(text, lang):
    found = re.findall(r'(?:href|src)="([^"]+)"|\]\(([^)]+)\)', text)
    targets = {(a or b).replace(site + pages[lang], site) for a, b in found}
    # Each README links to the other languages and shows its own picture of the app.
    return {target for target in targets if not re.match(r"README\.|Documentation/Images/hs-reconnect-window", target)}


for lang in ["zh-Hans", "ru"]:
    name = f"README.{lang}.md"
    readme = (root / name).read_text(encoding="utf-8")
    for lost in sorted(readme_links(english, "en") - readme_links(readme, lang)):
        problems.append(f"{name}: no link to {lost}")
    if name not in english:
        problems.append(f"README.md doesn't link to {name}")
    if f"releases/latest/download/HS-Reconnect-{version}.dmg" not in "\n".join(readme.splitlines()[:40]):
        problems.append(f"{name}: the download near the top isn't {version}")
    if set(re.findall(r"HS-Reconnect-([\d.]+)\.dmg", readme)) != {version}:
        problems.append(f"{name}: a download link isn't {version}")
    for picture in re.findall(r'src="(Documentation/[^"]+)"', readme):
        if not (root / picture).is_file():
            problems.append(f"{name}: no file {picture}")
    for key in buttons:
        label = strings[key]["localizations"][lang]["stringUnit"]["value"]
        if f"**{label}**" not in readme:
            problems.append(f"{name}: doesn't name the button \"{label}\" as the app does")

print("\n".join(problems), file=sys.stderr, end="\n" if problems else "")
sys.exit(1 if problems else 0)
