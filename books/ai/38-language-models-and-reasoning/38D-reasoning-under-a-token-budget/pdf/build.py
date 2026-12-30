"""Typeset the JSON exported by the elaborated Verso book."""
from html import escape
import json
from pathlib import Path
import sys

from reportlab.lib.colors import HexColor
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.platypus import Image, KeepTogether, Paragraph, Preformatted, SimpleDocTemplate, Spacer


def inline(nodes):
    text = []
    for node in nodes:
        key, value = next(iter(node.items()))
        if key == "text":
            text.append(escape(value))
        elif key == "linebreak":
            text.append(" ")
        elif key == "code":
            text.append(f'<font name="Courier">{escape(value)}</font>')
        elif key == "link":
            target = escape(value["url"], quote=True)
            text.append(f'<a href="{target}" color="#205B48"><u>{inline(value["content"])}</u></a>')
        elif key in ("bold", "emph", "concat"):
            tag = {"bold": "b", "emph": "i", "concat": None}[key]
            content = inline(value)
            text.append(f"<{tag}>{content}</{tag}>" if tag else content)
        else:
            raise ValueError(f"unsupported inline element {key}")
    return "".join(text)


def render(document, output):
    styles = getSampleStyleSheet()
    styles["Title"].textColor = HexColor("#153D35")
    styles["Title"].spaceAfter = 13
    styles["BodyText"].leading = 14
    styles["BodyText"].allowWidows = 0
    styles["BodyText"].allowOrphans = 0
    styles["BodyText"].spaceAfter = 8
    styles["Code"].fontSize = 8
    styles["Code"].leading = 11
    styles["Heading1"].keepWithNext = styles["Heading2"].keepWithNext = True
    story = []

    def visit(section, depth):
        style = ("Title", "Heading1", "Heading2")[min(depth, 2)]
        story.append(Paragraph(escape(section["title"]), styles[style]))
        for block in section["blocks"]:
            key, value = next(iter(block.items()))
            if key == "para":
                text = inline(value)
                paragraph = Paragraph(text, styles["BodyText"])
                if text.startswith("Figure 1."):
                    plot = Path(__file__).resolve().parents[1] / "data" / "efficiency.png"
                    story.append(KeepTogether([Image(str(plot), width=482, height=178), paragraph]))
                else:
                    story.append(paragraph)
            elif key == "code":
                story.append(KeepTogether([Preformatted(value.strip("\n"), styles["Code"]), Spacer(1, 9)]))
            else:
                raise ValueError(f"unsupported block element {key}")
        for child in section["sections"]:
            visit(child, depth + 1)

    def footer(canvas, _):
        canvas.setFillColor(HexColor("#495B55"))
        canvas.setFont("Helvetica", 9)
        canvas.drawString(49, 33, "38D   /   TOKEN BUDGETS")
        canvas.drawRightString(A4[0] - 49, 33, str(canvas.getPageNumber()))

    visit(document, 0)
    pdf = SimpleDocTemplate(str(output), pagesize=A4, title=document["title"],
                            author="AItoBit", invariant=True, leftMargin=49, rightMargin=49, topMargin=59, bottomMargin=59)
    pdf.build(story, onFirstPage=footer, onLaterPages=footer)


if __name__ == "__main__":
    tree = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    render(tree, Path(__file__).with_name("38D.pdf"))
