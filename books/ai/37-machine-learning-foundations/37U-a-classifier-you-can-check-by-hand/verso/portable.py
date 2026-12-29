"""Prepare the single-page Verso manual for hosting under a subdirectory."""
from pathlib import Path
import re
import sys

export = Path(sys.argv[1])
document = (export / "index.html").read_text(encoding="utf-8")
css = (export / "book.css").read_text(encoding="utf-8")
document = document.replace(
    '<link rel="stylesheet" href="book.css">',
    f"<style>{css}\npre{{overflow-x:auto}} h2,h3{{scroll-margin-top:5rem}}</style>",
)
document = re.sub(r'<script src="https://cdn.jsdelivr.net/npm/marked@[^>]*></script>',
                  "", document)
headers = re.findall(r'<h2 id="([^"]+)">', document)
document = re.sub(
    r'(<h[23] id="([^"]+)">[^<]*<span class="permalink-widget inline"><a href=")find/[^"]+"',
    lambda match: match[1] + "#" + match[2] + '"',
    document,
)
document = re.sub(
    r'<a href=""><span class="number">(\d+)\.</span>',
    lambda match: match[0].replace('href=""', f'href="#{headers[int(match[1]) - 1]}"'),
    document,
)
document = document.replace('<a href="" class=', '<a href="#top" class=')
document = document.replace("<html>", '<html id="top" lang="en">')
document = document.replace('<base href="./">', "")
anchors = set(re.findall(r'\bid="([^"]+)"', document))
missing = set(re.findall(r'href="#([^"]+)"', document)) - anchors
if missing:
    raise ValueError(f"Missing navigation anchors: {sorted(missing)}")
Path(__file__).with_name("37U_Draft.html").write_text(document, encoding="utf-8")
