"""Make the single-page Verso export portable, keeping its text and structure."""
from pathlib import Path
import re
from edition import html_path, source, sections, is_lab

html=source/"html-single"
s=(html/"index.html").read_text(encoding="utf-8")
css=(html/"book.css").read_text(encoding="utf-8")
s=s.replace('<link rel="stylesheet" href="book.css">',"<style>\n"+css+
    "\npre{overflow-x:auto;max-width:100%} pre code{tab-size:4} h2,h3{scroll-margin-top:5rem}</style>")
# The manual has no interactive Markdown widgets. Remove the optional CDN import.
s=re.sub(r'<script src="https://cdn.jsdelivr.net/npm/marked@[^>]*></script>',"",s)
# Verso 4.19 can give the overview list empty hrefs in single-page output.
heads=re.findall(r'<h2 id="([^"]+)">',s)
assert len(heads)==sections
# The Verso resolver is a different site. Keep section permalinks in this file.
s=re.sub(r'(<h[23] id="([^"]+)">[^<]*<span class="permalink-widget inline"><a href=")find/[^"]+"',
         lambda m: m[1]+"#"+m[2]+'"',s)
s=re.sub(r'<a href=""><span class="number">(\d+)\.</span>',
         lambda m: m[0].replace('href=""','href="#'+heads[int(m[1])-1]+'"'),s)
s=s.replace('<a href="" class=', '<a href="#top" class=')
s=s.replace("<html>",'<html id="top" lang="en">')
if 'id="top"' not in s:
    s=s.replace('<body>', '<body id="top">')
assert 'id="top"' in s
s=s.replace('<base href="./">','')
ids=set(re.findall(r'\bid="([^"]+)"',s))
assert not set(re.findall(r'href="#([^"]+)"',s))-ids
assert not re.findall(r'<(?:script|img|link)[^>]+(?:src|href)="(?:http|book.css)',s)
assert s.count('class="number"')>=sections
# Preserve the Verso manuscript's pipe-separated numerical tables as HTML
# tables. The graphic uses the same cells that a screen reader can access.
def render_table(match):
    rows=[line.split(" | ") for line in match[1].strip().splitlines()]
    if len(rows[0])<2:
        return match[0]
    assert all(len(r)==len(rows[0]) for r in rows)
    out='<div class="series-data"><table><thead><tr>'
    out+=''.join('<th scope="col">'+v+'</th>' for v in rows[0])+'</tr></thead><tbody>'
    for row in rows[1:]:
        out+='<tr><th scope="row">'+row[0]+'</th>'
        out+=''.join('<td>'+v+'</td>' for v in row[1:])+'</tr>'
    out+='</tbody></table></div>'
    if rows[0][0]=="Pair":
        out+='<svg role="img" aria-label="The tiled kernel was faster in all seven pairs. Times in milliseconds per launch." viewBox="0 0 540 200" style="width:100%;font:12px sans-serif;background:#f1f7f8">'
        out+='<text x="12" y="18" fill="#102b41">Milliseconds per launch</text>'
        out+='<text x="390" y="18" fill="#006d77">■ Direct</text><text x="466" y="18" fill="#ac431a">■ Tiled</text>'
        for i in range(6):
            y=169-27*i
            out+=f'<path d="M32 {y}H530" stroke="#c2d5da"/><text x="12" y="{y+4}" fill="#203840">{i}</text>'
        for i,(_,a,b,_) in enumerate(rows[1:]):
            x=68+71*i
            for dx,v,color in [(-20,a,"#006d77"),(1,b,"#bd4c1d")]:
                h=float(v)*27
                out+=f'<rect x="{x+dx}" y="{169-h}" width="19" height="{h}" fill="{color}"/>'
            out+=f'<text x="{x}" y="190" text-anchor="middle" fill="#203840">Pair {i}</text>'
        out+='</svg>'
    return out
s=re.sub(r'<pre>(.*?)</pre>',render_table,s,flags=re.S)
assert s.count('class="series-data"') == (4 if source.name=='32M' else 3 if is_lab else 8)
if not is_lab:
    grid='<svg role="img" aria-label="17 by 21 output, with 5 orange cells in the last tile" viewBox="0 0 540 196" style="width:100%;font:13px sans-serif;background:#f1f7f8">'
    for i in range(17):
        for j in range(21):
            color="#bd4c1d" if i==16 and j>=16 else "#69b5ba" if i==16 or j>=16 else "#006d77"
            grid+=f'<rect x="{14+j*10+4*(j>=16)}" y="{11+i*10+4*(i==16)}" width="9" height="9" fill="{color}"/>'
    for i,(txt,color) in enumerate([("17 × 21 output, width 16","#0c2239"),
            ("Full tile     256 cells","#006d77"),("Right edge     80 cells","#0c2239"),
            ("Bottom edge     16 cells","#0c2239"),("Corner     5 cells","#a43a10")]):
        grid+=f'<text x="269" y="{39+30*i}" fill="{color}">{txt}</text>'
    anchor="It does not exercise concurrent scheduling."
    assert s.count(anchor)==1
    s=s.replace(anchor+"</p>",anchor+"</p>"+grid+"</svg>")
    assert s.count('role="img"')>=2
s=s.replace('</head>','''<style>
.series-data{max-width:100%;overflow-x:auto;margin:1.1em 0}
.series-data table{width:100%;font:0.9em/1.45 system-ui,sans-serif;
  border-collapse:collapse;font-variant-numeric:tabular-nums;color:#142c42;background:white}
.series-data td,.series-data th{padding:.58em .72em;text-align:left;border:0}
.series-data thead th{background:#0c2239;color:white;white-space:nowrap}
.series-data tbody tr:nth-child(odd){background:#edf5f6}
.series-data tbody th{color:#00636b;white-space:nowrap}
</style></head>''')
s=s.replace("<!DOCTYPE html>","<!DOCTYPE html>\n<!-- Single-file edition. Verso stylesheet embedded and local navigation adapted. See VERSO-LICENSE.txt. -->")
html_path.parent.mkdir(exist_ok=True,parents=True)
html_path.write_text(s,encoding="utf-8",newline="\n")
