"""Make the single-page Verso export portable, keeping its text and structure."""
from pathlib import Path
import re

root=Path(__file__).resolve().parents[1]/"verso"
html=root/"_out/html-single"
s=(html/"index.html").read_text(encoding="utf-8")
css=(html/"book.css").read_text(encoding="utf-8")
s=s.replace('<link rel="stylesheet" href="book.css">',"<style>\n"+css+
    "\npre{overflow-x:auto;max-width:100%} pre code{tab-size:4} h2,h3{scroll-margin-top:5rem}</style>")
# The manual has no interactive Markdown widgets. Remove the optional CDN import.
s=re.sub(r'<script src="https://cdn.jsdelivr.net/npm/marked@[^>]*></script>',"",s)
# Verso 4.19 can give the overview list empty hrefs in single-page output.
heads=re.findall(r'<h2 id="([^"]+)">',s)
assert len(heads)==15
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
assert s.count('class="number"')>=15
s=s.replace("<!DOCTYPE html>","<!DOCTYPE html>\n<!-- Single-file edition. Verso stylesheet embedded and local navigation adapted. See VERSO-LICENSE.txt. -->")
(root/"Communication.html").write_text(s,encoding="utf-8",newline="\n")
