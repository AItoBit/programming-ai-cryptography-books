"""Typeset the elaborated Verso manual. Run after lake env lean --run Main.lean."""
from pathlib import Path
from importlib.util import find_spec
from html import escape
import json
import csv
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
output = base/"pdf/Accelerators.pdf"
output.parent.mkdir(exist_ok=True)
fontdir=Path(find_spec("matplotlib").origin).parent/"mpl-data/fonts/ttf"
for name, stem in [("Sans","Sans"),("Bold","Sans-Bold"),("Mono","SansMono"),
                   ("Body","Serif"),("Heavy","Serif-Bold")]:
    fm.registerFont(TTFont(name,str(fontdir/("DejaVu"+stem+".ttf"))))
fm.registerFontFamily("Body",normal="Body",bold="Heavy")
W,H,M=608,836,49
A=W-2*M
navy="#212845"
ink="#192D42"
teal="#2853A0"
coral="#B34C22"
dim="#486177"
light="#D0DEE3"
fog="#EFF3FB"
white="#FFFFFF"
mint="#93D6FF"
amber="#FFB875"
def width(t,f,z):
    return fm.stringWidth(t,f,z)
def col(hexstr):
    return HexColor(hexstr)
c=canvas.Canvas(str(output),pagesize=(W,H),pageCompression=1,invariant=True)
c.setTitle(doc["title"])
c.setAuthor("AItoBit")
c.setSubject("32P / A stencil and a reduction under numerical and timing controls")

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
    text(M,56,"AItoBit","Bold",16,mint)
    text(W-M,56,"32P    /    SCIENTIFIC COMPUTING","Bold",9,white,"right")
    line(M,79,W-M,79,"#535375")
    for j,t in enumerate(["Reproducing","Scientific Results","Across Accelerators"]):
        text(M,147+j*51,t,"Bold",41,mint if j==2 else white)
    text(M,303,"One field, one sum and a missing quarter","Body",18,white)
    # A five-point stencil feeding a tree of partial sums.
    left=M+6
    top=397
    for i in range(7):
        for j in range(7):
            d=abs(i-3)+abs(j-3)
            color=amber if not d else mint if d==1 else "#3F456B" if (i+j)%2 else "#353C60"
            rect(left+j*31,top+i*31,26,26,color)
    for k in range(7):
        line(left+218,top+13+31*k,left+242,top+13+31*k,"#777D9A",1)
    for k in range(8):
        a=top+28*k+8
        b=top+56*(k//2)+22
        line(312,a,372,b,"#8692B6",1.35)
        rect(307,a-4,8,8,mint)
    for k in range(4):
        a=top+56*k+22
        b=top+112*(k//2)+50
        line(372,a,442,b,"#A5B2DA",1.35)
        rect(368,a-4,8,8,mint)
    for k in range(2):
        a=top+112*k+50
        line(442,a,528,top+106,mint,1.6)
        rect(437,a-5,10,10,mint)
    rect(521,top+99,14,14,amber)
    text(left,648,"Neighborhood","Bold",11,mint)
    text(307,648,"Reduction","Bold",11,mint)
    text(535,648,"Sum","Bold",11,amber,"right")
    line(M,732,W-M,732,"#535375")
    text(M,768,"CUDA C++    /    HIP C++    /    FORTRAN","Bold",9,white)
    text(W-M,768,"POSTDOCTORAL STUDY","Bold",9,mint,"right")
    c.showPage()

def chrome(n,section):
    text(M,32,"AItoBit     /     SCIENTIFIC COMPUTING", "Bold",8.5,teal)
    text(W-M,32,section.upper(),"Bold",8.5,dim,"right")
    line(M,44,W-M,44)
    line(M,H-43,W-M,H-43)
    text(M,H-24,"Reproducing Scientific Results Across Accelerators","Sans",8.5,dim)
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
    y=192
    for k,p in enumerate(doc["sections"],1):
        if k in (1,5,9,13):
            text(M,y,{1:"THE EXPERIMENT",5:"NUMERICAL AND TIMING CONTROLS",9:"RESULTS AND IMPLEMENTATION",13:"REPLICATION AND RESEARCH"}[k],"Bold",8.7,coral)
            y+=24
        text(M,y,str(k).zfill(2),"Mono",10,teal)
        text(M+36,y,p["title"],"Sans",12,ink)
        text(W-M,y,str(k+2),"Bold",10,navy,"right")
        line(M,y+8,W-M,y+8)
        link("s"+str(k),M,y-15,W-M,y+8)
        y+=29
        if k in (4,8,12): y+=10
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
    if kind=="stencil":
        x=M+19
        for i in range(3):
            for j in range(3):
                d=abs(i-1)+abs(j-1)
                color=teal if d==1 else navy if d==0 else fog
                rect(x+j*46,y+i*34,43,31,color)
                if d<2: text(x+21+j*46,y+20+i*34,"1/2" if not d else "1/8","Bold",11,white,"center")
        text(M+194,y+17,"THE FIVE COEFFICIENTS","Bold",9,coral)
        for j,t in enumerate(["The center carries half the weight.","Each neighbor contributes one eighth.","Values beyond the grid contribute zero."]):
            text(M+194,y+44+20*j,t,"Sans",10,dim)
    elif kind=="resolution":
        text(M,y+11,"BALANCED CASE     /     TICKS RECOVERED","Bold",8.6,dim)
        data=[("Fixed tree",12288,coral),("Left fold",14334,teal),("Wide integer",16384,navy)]
        for j,(label,ticks,color) in enumerate(data):
            top=y+25+j*23
            text(M,top+11,label,"Sans",10,ink)
            rect(M+100,top,333,14,fog)
            rect(M+100,top,333*ticks/16384,14,color)
            text(W-M,top+11,f"{ticks:,}","Bold",10,ink,"right")
        line(M+433,y+20,M+433,y+89,navy,.85)
        text(M+100,y+104,"Target = 16,384 ticks","Bold",8.5,dim)
    elif kind=="timing":
        text(M,y+10,"INTEL GPU    /    MEDIAN AND MIDDLE HALF IN MILLISECONDS","Bold",8.5,dim)
        def xp(r):
            return M+90+215*r
        for r in (0,.4,.8,1.2,1.6):
            line(xp(r),y+20,xp(r),y+85,light,.75)
            text(xp(r),y+99,f"{r:.1f}","Sans",8.5,dim,"center")
        for j,d in enumerate([z for z in results if z["backend"]=="opencl"]):
            q1,md,q3=[float(d[key]) for key in ("p25_ms","median_ms","p75_ms")]
            top=y+30+22*j
            text(M,top+3,d["case"].capitalize(),"Sans",9,ink)
            line(xp(q1),top,xp(q3),top,teal,2.4)
            c.setFillColor(col(coral))
            c.circle(xp(md),H-top,4.0,fill=1,stroke=0)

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
    if idx in (3,9,11):
        kind,dy={3:("stencil",110),9:("timing",103),11:("resolution",110)}[idx]
        if draw: chart(kind,y+4)
        y+=dy+7
    return y

def page(idx,p):
    typ="32P   /   Experiment" if idx<=4 else "32P   /   Controls" if idx<=8 else "32P   /   Results" if idx<=12 else "32P   /   Replication"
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
