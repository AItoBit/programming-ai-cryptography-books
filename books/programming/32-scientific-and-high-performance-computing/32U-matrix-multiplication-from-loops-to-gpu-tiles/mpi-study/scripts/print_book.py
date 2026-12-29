"""Typeset the elaborated Verso manual. Run after lake env lean --run Main.lean."""
from pathlib import Path
from importlib.util import find_spec
from html import escape
import json
import csv
import math
from reportlab import rl_config
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase import pdfmetrics as fm
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import Paragraph

rl_config.useA85 = 0
base = Path(__file__).resolve().parents[1]
doc = json.loads((base/"verso/_out/book.json").read_text(encoding="utf8"))
results = list(csv.DictReader((base/"results/summary.csv").open(encoding="utf8")))
output = base/"pdf/Communication.pdf"
output.parent.mkdir(exist_ok=True)
fontdir=Path(find_spec("matplotlib").origin).parent/"mpl-data/fonts/ttf"
for name, stem in [("Sans","Sans"),("Bold","Sans-Bold"),("Mono","SansMono"),
                   ("Body","Serif"),("Heavy","Serif-Bold")]:
    fm.registerFont(TTFont(name,str(fontdir/("DejaVu"+stem+".ttf"))))
fm.registerFontFamily("Body",normal="Body",bold="Heavy")
W,H,M=608,836,49
A=W-2*M
navy="#102643"
ink="#192D42"
teal="#007263"
coral="#BF4B28"
dim="#486177"
light="#D0DEE3"
fog="#F0F5F6"
white="#FFFFFF"
mint="#82E6C6"
amber="#FFAD71"
def width(t,f,z):
    return fm.stringWidth(t,f,z)
def col(hexstr):
    return HexColor(hexstr)
c=canvas.Canvas(str(output),pagesize=(W,H),pageCompression=1,invariant=True)
c.setTitle(doc["title"])
c.setAuthor("AItoBit")
c.setSubject("An experimental comparison of conventional and communication-avoiding Jacobi in MPI")

def rect(x,y,w,h,color):
    c.setFillColor(col(color))
    c.rect(x,H-y-h,w,h,stroke=0,fill=1)
def line(x,y,xx,yy,color=light,lw=.6):
    c.setStrokeColor(col(color))
    c.setLineWidth(lw)
    c.line(x,H-y,xx,H-yy)
def text(x,y,t,f="Sans",z=10,color=ink,align="left"):
    c.setFillColor(col(color))
    c.setFont(f,z)
    fun={"left":c.drawString,"right":c.drawRightString,"center":c.drawCentredString}[align]
    fun(x,H-y,t)
def link(dest,x,y,xx,yy):
    c.linkRect("",dest,(x,H-yy,xx,H-y),relative=0,thickness=0)
def marker(name,title):
    c.bookmarkPage(name)
    c.addOutlineEntry(title,name,level=0)
def inline(nodes):
    out=""
    for node in nodes:
        key,data=next(iter(node.items()))
        if key=="text": out+=escape(data)
        elif key=="linebreak": out+=" "
        elif key=="code": out+='<font name="Mono" color="'+teal+'">'+escape(data)+'</font>'
        elif key=="link": out+='<a color="'+teal+'" href="'+escape(data["url"])+'"><u>'+inline(data["content"])+'</u></a>'
        elif key=="concat": out+=inline(data)
        elif key in ("bold","emph"): out+="<b>"+inline(data)+"</b>"
        else: raise ValueError(key)
    return out

def cover():
    marker("cover",doc["title"])
    rect(0,0,W,H,navy)
    text(M,59,"AItoBit", "Bold",16,mint)
    text(W-M,59,"SCIENTIFIC COMPUTING     /     RESEARCH STUDY","Bold",9,white,"right")
    line(M,77,W-M,77,"#52677A")
    for j,t in enumerate(["Can Exascale","Algorithms Spend Less","on Communication?"]):
        z=min(38, A/width(t,"Bold",1))
        text(M,156+j*51,t,"Bold",z,white if j<2 else mint)
    text(M,312,"A Jacobi solver with fewer MPI exchanges","Body",18.5,white)
    # An exchange schedule. Eight single-row sends versus one wide send.
    for side in range(2):
        x=M+side*274
        text(x,408,("ONE ROW AT A TIME","EIGHT ROWS TOGETHER")[side],"Bold",10,(amber,mint)[side])
        for k in range(8):
            y=434+27*k
            for sx in (x,x+177):
                for j in range(4):
                    rect(sx+j*15,y,12,21,"#30516B" if k%2 else "#3A5A74")
            if not side:
                line(x+62,y+10,x+171,y+10,amber,1.4)
                line(x+165,y+6,x+171,y+10,amber,1.4)
                line(x+165,y+14,x+171,y+10,amber,1.4)
            else:
                rect(x+67,y,20,21,mint)
        if side:
            line(x+94,434,x+94,644,mint,1.3)
            line(x+94,539,x+169,539,mint,2.2)
            line(x+162,534,x+169,539,mint,2.2)
            line(x+162,544,x+169,539,mint,2.2)
        text(x,674,("8 sends per face","1 send per face")[side],"Body",13,white)
    line(M,739,W-M,739,"#52677A")
    text(M,771,"C++17    /    MPI    /    PYTHON","Bold",10,white)
    text(W-M,771,"LOCAL MEASUREMENTS AND PROJECTIONS","Bold",9,mint,"right")
    c.showPage()

def chrome(n,section):
    text(M,32,"AItoBit     /     SCIENTIFIC COMPUTING", "Bold",8.5,teal)
    text(W-M,32,section.upper(),"Bold",8.5,dim,"right")
    line(M,44,W-M,44)
    line(M,H-43,W-M,H-43)
    text(M,H-24,"Can Exascale Algorithms Spend Less on Communication?","Sans",8.5,dim)
    text(W-M-54,H-24,"CONTENTS","Bold",8,teal,"right")
    link("contents",W-M-124,H-40,W-M-45,H-10)
    text(W-M,H-24,str(n).zfill(2),"Bold",10,navy,"right")

def contents():
    marker("contents","Contents")
    chrome(2,"Reading guide")
    text(M,95,"Contents","Bold",31,navy)
    t=inline(doc["blocks"][0]["para"])
    q=Paragraph(t,ParagraphStyle("front",fontName="Body",fontSize=12.4,leading=18,textColor=col(teal)))
    h=q.wrap(A,500)[1]
    q.drawOn(c,M,H-119-h)
    y=211
    for k,p in enumerate(doc["sections"],1):
        if k in (1,7,11,13):
            text(M,y,{1:"QUESTION AND METHOD",7:"MEASURED RESULTS",11:"COST MODEL",13:"LAB AND REFERENCES"}[k],"Bold",8.7,coral)
            y+=24
        text(M,y,str(k).zfill(2),"Mono",10,teal)
        text(M+36,y,p["title"],"Sans",12,ink)
        text(W-M,y,str(k+2),"Bold",10,navy,"right")
        line(M,y+8,W-M,y+8)
        link("s"+str(k),M,y-15,W-M,y+8)
        y+=30
        if k in (6,10,12): y+=10
    assert y<=800, y
    c.showPage()

def table(y,raw,factor,draw):
    data=[[x.strip() for x in s.split("|")] for s in raw.splitlines()]
    k=len(data[0])
    assert all(len(r)==k for r in data)
    z=10.2*factor
    def lengths():
        return [max(width(row[i],"Bold" if j==0 else "Sans",z) for j,row in enumerate(data))+16 for i in range(k)]
    while sum(lengths())>A: z-=.1
    assert z>7.5
    sizes=lengths()
    sizes=[v*A/sum(sizes) for v in sizes]
    rh=22.5*factor
    if draw:
        for j,row in enumerate(data):
            top=y+j*rh
            rect(M,top,A,rh,navy if j==0 else (fog if j%2 else white))
            pos=M
            for i,(s,dx) in enumerate(zip(row,sizes)):
                align="left" if i==0 or len(s)>15 and k<=3 else "right"
                if k<=3 and len(data[0][i])>12: align="left"
                text(pos+8 if align=="left" else pos+dx-8,top+rh*.67,s,
                     "Bold" if j==0 else "Sans",z,white if j==0 else ink,align)
                pos+=dx
        line(M,y+rh*len(data),W-M,y+rh*len(data))
    return y+len(data)*rh+13*factor

def listing(y,raw,factor,draw):
    rows=raw.splitlines()
    z=min(10.3*factor,(A-26)/max(width(r,"Mono",1) for r in rows))
    assert z>7.7
    step=z*1.45
    dh=len(rows)*step+18
    if draw:
        rect(M,y,A,dh,fog)
        rect(M,y,2.5,dh,teal)
        for j,s in enumerate(rows):
            text(M+13,y+9+z+j*step,s,"Mono",z,navy)
    return y+dh+13*factor

def chart(kind,y):
    if kind=="ledger":
        text(M,y+10,"APPLICATION SENDS   /   TWO RANKS","Bold",8.5,dim)
        for j,(s,n) in enumerate([(1,176),(2,88),(4,44),(8,22)]):
            top=y+24+19*j
            text(M,top+10,f"s = {s}","Mono",9,dim)
            rect(M+55,top,n*1.82,12,teal)
            rect(M+55+n*1.82,top,44*1.82,12,coral)
            text(M+62+(n+44)*1.82,top+10,str(n+44),"Bold",9,navy)
        text(M,y+117,"Step halos","Bold",9,teal)
        text(M+110,y+117,"Checks and reduction","Bold",9,coral)
    if kind=="pairs":
        text(M,y+10,"DEPTH EIGHT   /   PAIRED TIME RATIO, MEDIAN AND MIDDLE HALF","Bold",8.5,dim)
        def xp(r):
            return M+136+((math.log2(r)+2)/5)*(A-161)
        for r in (.25,.5,1,2,4,8):
            line(xp(r),y+22,xp(r),y+115,navy if r==1 else light,1 if r==1 else .6)
            text(xp(r),y+130,str(r),"Sans",8.5,dim,"center")
        for k,(run,w) in enumerate([("shm",64),("tcp",64),("shm",1024),("tcp",1024)]):
            item=next(d for d in results if d["run"]==run and int(d["ranks"])==4 and int(d["s"])==8 and int(d["rows"])==64 and int(d["cols"])==w)
            q1,md,q3=[float(item[key]) for key in ("q1_ratio","median_ratio","q3_ratio")]
            top=y+34+22*k
            text(M,top+3,("Shared" if run=="shm" else "TCP")+"   64 x "+str(w),"Sans",9,ink)
            color=teal if run=="tcp" else coral
            line(xp(q1),top,xp(q3),top,color,2.2)
            c.setFillColor(col(color))
            c.circle(xp(md),H-top,4.0,fill=1,stroke=0)
        text(M,y+151,"Four ranks. Values to the right of 1 favor depth eight. The horizontal scale is logarithmic.","Sans",9,dim)
    if kind=="cone":
        text(M,y+10,"FIRST VALID ROW   /   ONE EDGE AT DEPTH FOUR","Bold",8.5,dim)
        for i in range(5):
            top=y+21+17*i
            text(M,top+10,("Receive" if i==0 else "Step "+str(i)),"Sans",9,dim)
            for j in range(8):
                x=M+69+j*54
                rect(x,top,51,14,fog if j<i else (coral if j<4 else teal))
                if j>=i: text(x+25.5,top+10,str(j+6),"Bold",8.4,white,"center")
        text(M+69,y+122,"Borrowed rows","Bold",9,coral)
        text(M+285,y+122,"Owned rows continue to the right","Bold",9,teal)

def body(idx,page,factor,draw):
    y=117
    def section(p,y,sub):
        if sub:
            y+=5*factor
            if draw: text(M,y+13*factor,p["title"],"Bold",13.5*factor,teal)
            y+=24*factor
        for j,b in enumerate(p["blocks"]):
            if "code" in b:
                raw=b["code"].strip("\n")
                y=(table if "|" in raw else listing)(y,raw,factor,draw)
            else:
                t=inline(b["para"])
                lead=(not sub and j==0)
                z=(12.1 if lead else 11.2)*factor
                q=Paragraph(t,ParagraphStyle("book",fontName="Body",fontSize=z,leading=z*1.47,
                                             textColor=col(teal if lead else ink),splitLongWords=False))
                dh=q.wrap(A,H)[1]
                if draw: q.drawOn(c,M,H-y-dh)
                y+=dh+10.7*factor
        for ss in p["sections"]:
            y=section(ss,y,True)
        return y
    y=section(page,y,False)
    if idx in (3,5,8):
        kind,dy={3:("cone",127),5:("ledger",120),8:("pairs",156)}[idx]
        if draw: chart(kind,y+4)
        y+=dy+7
    return y

def page(idx,p):
    typ="Method" if idx<=6 else "Local measurements" if idx<=10 else "Projections" if idx<=12 else "Lab and references"
    marker("s"+str(idx),p["title"])
    chrome(idx+2,typ)
    text(M,91,str(idx).zfill(2),"Mono",15,coral)
    z=min(24.2,(A-40)/width(p["title"],"Bold",1))
    text(M+38,92,p["title"],"Bold",z,navy)
    v=1.105
    while body(idx,p,v,False)>779:
        v-=.01
        if v<.82: raise ValueError((idx,p["title"],v))
    bottom=body(idx,p,v,True)
    print(f"{idx+2:2d}   size={11.2*v:4.1f}  bottom={bottom:.0f}   {p['title']}")
    c.showPage()

cover()
contents()
for idx,p in enumerate(doc["sections"],1):
    page(idx,p)
c.save()
