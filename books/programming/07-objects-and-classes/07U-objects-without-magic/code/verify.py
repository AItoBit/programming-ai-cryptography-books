"""Compare both command entry points with an independent rational model."""
import argparse
from dataclasses import dataclass
from fractions import Fraction
from pathlib import Path
import random
import shlex
import subprocess
from xml.etree import ElementTree

DATA = Path(__file__).resolve().parents[1] / "data"
SVG = "{http://www.w3.org/2000/svg}"


@dataclass(frozen=True)
class Drawing:
    kind: str
    id: int
    left: int
    top: int
    right: int
    bottom: int

    def hit(self, x, y):
        if self.kind == "rect":
            return self.left <= x <= self.right and self.top <= y <= self.bottom
        rx = Fraction(self.right - self.left, 2)
        ry = Fraction(self.bottom - self.top, 2)
        cx = self.left + rx
        cy = self.top + ry
        return ((x-cx)/rx)**2 + ((y-cy)/ry)**2 <= 1

    def move(self, dx, dy):
        return Drawing(self.kind, self.id, self.left+dx, self.top+dy,
                       self.right+dx, self.bottom+dy)


def scene(xml, drawings, selected):
    root = ElementTree.fromstring(xml)
    assert root.tag == SVG + "svg"
    if drawings:
        x = min(d.left for d in drawings) - 1
        y = min(d.top for d in drawings) - 1
        w = max(d.right for d in drawings) - x + 1
        h = max(d.bottom for d in drawings) - y + 1
    else:
        x, y, w, h = 0, 0, 1, 1
    assert root.get("viewBox") == f"{x} {y} {w} {h}"
    assert len(root) == len(drawings)
    for node, drawing in zip(root, drawings):
        assert node.tag == SVG + drawing.kind and node.get("data-id") == str(drawing.id)
        assert node.get("stroke-width") == str(int(drawing.id == selected))
        width, height = drawing.right-drawing.left, drawing.bottom-drawing.top
        if drawing.kind == "rect":
            assert tuple(Fraction(node.get(key)) for key in ("x","y","width","height")) == (
                drawing.left, drawing.top, width, height)
        else:
            assert tuple(Fraction(node.get(key)) for key in ("cx","cy","rx","ry")) == (
                drawing.left+Fraction(width,2), drawing.top+Fraction(height,2),
                Fraction(width,2), Fraction(height,2))


def generated_trace(seed):
    rng = random.Random(seed)
    trace = ["svg"]
    observed_scenes = [((), 0)]
    expected_states = []
    drawings, selected, next_id = (), 0, 1
    history = []
    for step in range(96):
        choice = rng.randrange(5)
        if choice in (0,1):
            kind = "rect" if choice == 0 else "ellipse"
            x, y = rng.randint(-25,20), rng.randint(-25,20)
            width, height = rng.randint(1,10), rng.randint(1,10)
            trace += [f"tool {kind}",f"drag {x} {y} {x+width} {y+height}"]
            history.append((drawings, selected))
            drawings += (Drawing(kind, next_id, x, y, x+width, y+height),)
            selected, next_id = next_id, next_id+1
        elif choice == 4:
            trace.append("undo")
            if history:
                drawings, selected = history.pop()
        else:
            x, y = rng.randint(-25,25), rng.randint(-25,25)
            # Favor a mix of interior clicks and misses without duplicating production geometry.
            if drawings and step % 2 == 0:
                target = rng.choice(drawings)
                x, y = (target.left+target.right)//2, (target.top+target.bottom)//2
            dx, dy = (0,0) if choice == 2 else (rng.choice((-3,2)),rng.choice((-1,3)))
            trace += ["tool select", f"drag {x} {y} {x+dx} {y+dy}"]
            hit_index = max((i for i, shape in enumerate(drawings) if shape.hit(x,y)), default=-1)
            if choice == 2:
                selected = drawings[hit_index].id if hit_index >= 0 else 0
            elif hit_index >= 0:
                history.append((drawings,selected))
                selected = drawings[hit_index].id
                drawings = drawings[:hit_index] + (drawings[hit_index].move(dx,dy),) + drawings[hit_index+1:]
        trace += ["state", "svg"]
        answer = selected if selected else "-"
        expected_states.append(f"state {len(drawings)} {answer}")
        observed_scenes.append((drawings, selected))
    return "\n".join(trace) + "\n", expected_states, observed_scenes


def run(command, commands):
    return subprocess.run(command, input=commands, text=True, capture_output=True, timeout=15)


def check_success(result):
    assert result.returncode == 0 and result.stderr == "", result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--java", required=True)
    parser.add_argument("--csharp", required=True)
    args = parser.parse_args()
    programs = [shlex.split(args.java), shlex.split(args.csharp)]
    lines = (DATA / "drawing.txt").read_text()
    expected = (DATA / "drawing.expected.txt").read_text()
    for command in programs:
        reference = run(command, lines)
        check_success(reference)
        assert reference.stdout == expected
    cases = [
        ("tool circle\n", 1), ("tool\n", 1), ("state extra\n", 1),
        ("tool rect\ndrag 0 0 0 9\n", 2),
        ("tool ellipse\ndrag 0 0 1001 9\n", 2),
        ("tool rect\ndrag 0 0 99999999999999 9\n", 2),
        ("tool rect\ndrag 0 0 ١ 9\n", 2),
        ("tool rect\ndrag 999 998 1000 999\ntool select\ndrag 999 998 1000 998\n", 4),
    ]
    for invalid, line in cases:
        for command in programs:
            result = run(command, invalid)
            assert result.returncode == 2 and not result.stdout
            assert result.stderr == f"invalid command on line {line}\n"
    validated = 0
    for seed in (3, 17, 50, 92):
        script, states, scenes = generated_trace(seed)
        java, csharp = (run(command, script) for command in programs)
        for result in (java,csharp):
            check_success(result)
        assert java.stdout == csharp.stdout
        sections, buffer, actual_states = [], [], []
        for line in java.stdout.splitlines():
            if line.startswith("state "):
                assert not buffer
                actual_states.append(line)
            else:
                buffer.append(line)
            if line == "</svg>":
                sections.append("\n".join(buffer))
                buffer.clear()
        assert not buffer and actual_states == states and len(sections) == len(scenes)
        for xml, (drawing, selection) in zip(sections, scenes):
            scene(xml, drawing, selection)
            validated += 1
    print(f"Both runtimes matched the golden transcript, {len(cases)} rejected commands, "
          f"384 state observations and {validated} independently checked SVG snapshots.")
