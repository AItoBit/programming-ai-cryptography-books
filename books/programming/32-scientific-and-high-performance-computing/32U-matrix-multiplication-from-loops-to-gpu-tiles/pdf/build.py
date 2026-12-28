"""Render the current chapters. Requires reportlab==4.4.10."""
import re
from pathlib import Path
from xml.sax.saxutils import escape

from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.platypus import PageBreak, Paragraph, Preformatted, SimpleDocTemplate, Spacer

volume = Path(__file__).resolve().parents[1]
styles = getSampleStyleSheet()
styles["BodyText"].leading = 15
styles["BodyText"].spaceAfter = 9
styles["Code"].fontSize = 8
for level in range(1, 4):
    styles[f"Heading{level}"].keepWithNext = True
title = "Matrix Multiplication from Loops to GPU Tiles"
story = [Paragraph(title, styles["Title"]), Paragraph("32U · Draft chapters", styles["Heading2"])]
for chapter in sorted(volume.glob("chapter-*.md")):
    if chapter.name != "chapter-01.md":
        story.append(PageBreak())
    manuscript = re.sub(r"\A---\n.*?\n---\n", "", chapter.read_text(), count=1, flags=re.S)
    for block in manuscript.strip().split("\n\n"):
        if block.startswith("~~~"):
            code = block.split("\n", 1)[1].rsplit("\n", 1)[0]
            story.extend([Preformatted(code, styles["Code"]), Spacer(1, 10)])
        elif block.startswith("#"):
            level, heading = block.split(" ", 1)
            story.append(Paragraph(escape(heading), styles[f"Heading{len(level)}"]))
        else:
            body = escape(" ".join(block.splitlines()))
            body = re.sub(r"`([^`]+)`", r'<font name="Courier">\1</font>', body)
            story.append(Paragraph(body, styles["BodyText"]))


def footer(canvas, document):
    canvas.setFont("Helvetica", 9)
    canvas.drawRightString(A4[0] - 54, 32, str(document.page))


document = SimpleDocTemplate(
    str(volume / "pdf" / "32U_Draft.pdf"),
    pagesize=A4,
    title=title,
    invariant=1,
    leftMargin=55,
    rightMargin=55,
)
document.build(story, onFirstPage=footer, onLaterPages=footer)
