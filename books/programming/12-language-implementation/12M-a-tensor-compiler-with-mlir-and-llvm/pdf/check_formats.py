"""Check text and local navigation against the elaborated Verso document."""
import json
from pathlib import Path
import re
import subprocess
import sys
import unicodedata

from lxml import html


def compact(text):
    # Typesetting and PDF extraction introduce layout whitespace.
    return re.sub(r"\s+", "", unicodedata.normalize("NFKC", text))


def inline(element):
    kind, value = next(iter(element.items()))
    if kind in {"text", "code", "linebreak"}:
        return " " if kind == "linebreak" else value
    if kind == "link":
        return "".join(map(inline, value["content"]))
    if kind in {"bold", "emph", "concat"}:
        return "".join(map(inline, value))
    raise ValueError(f"unexpected inline: {kind}")


def sections(doc):
    yield doc
    for chapter in doc["sections"]:
        yield from sections(chapter)


def main():
    tree = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    book = Path(__file__).resolve().parents[1]
    page = html.parse(str(book / "verso" / "12M.html"))
    html_body = compact(page.xpath("//main")[0].text_content())
    pdf_text = subprocess.check_output(
        ["pdftotext", "-layout", str(book / "pdf" / "12M.pdf"), "-"], text=True
    )
    pdf_body = compact(re.sub(r"(?m)^12M / TENSOR COMPILATION +\d+$", "", pdf_text))
    anchors = set(page.xpath("//@id"))
    local = {href[1:] for href in page.xpath("//a/@href") if href.startswith("#")}
    if not local or local - anchors:
        raise ValueError(f"broken local navigation: {sorted(local - anchors)}")

    headings = blocks = 0
    for section in sections(tree):
        title = compact(section["title"])
        if title not in html_body or title not in pdf_body:
            raise ValueError(f"missing heading: {section['title']}")
        headings += 1
        for block in section["blocks"]:
            kind, value = next(iter(block.items()))
            if kind not in {"para", "code"}:
                raise ValueError(f"unexpected block: {kind}")
            content = compact(value if kind == "code" else "".join(map(inline, value)))
            if content not in html_body or content not in pdf_body:
                raise ValueError(f"HTML/PDF text mismatch: {content[:150]}")
            blocks += 1
    print(f"{headings} headings, {blocks} body blocks and {len(local)} local link targets verified")


if __name__ == "__main__":
    main()
