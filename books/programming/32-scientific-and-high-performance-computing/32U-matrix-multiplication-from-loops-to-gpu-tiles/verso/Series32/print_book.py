"""Typeset the elaborated Verso manual. Run after lake env lean --run Main.lean."""
from pathlib import Path
from importlib.util import find_spec
from html import escape
import json
import textwrap
from reportlab import rl_config
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase import pdfmetrics as fm
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import Paragraph

rl_config.useA85 = 0
from edition import book, source, pdf_path, sections, is_lab, dest
import math, csv
doc = json.loads((source/"book.json").read_text(encoding="utf8"))
output = pdf_path
output.parent.mkdir(exist_ok=True)
fontdir=Path(find_spec("matplotlib").origin).parent/"mpl-data/fonts/ttf"
for name, stem in [("Sans","Sans"),("Bold","Sans-Bold"),("Mono","SansMono"),
                   ("Body","Serif"),("Heavy","Serif-Bold")]:
    fm.registerFont(TTFont(name,str(fontdir/("DejaVu"+stem+".ttf"))))
fm.registerFontFamily("Body",normal="Body",bold="Heavy")
W,H,M=608,836,49
A=W-2*M
navy="#0C2239"
ink="#192D42"
teal="#006D77"
coral="#BD4C1D"
dim="#486177"
light="#D0DEE3"
fog="#EDF5F6"
white="#FFFFFF"
mint="#7FE7E5"
amber="#FFB773"
def width(t,f,z):
    return fm.stringWidth(t,f,z)
def col(hexstr):
    return HexColor(hexstr)
c=canvas.Canvas(str(output),pagesize=(W,H),pageCompression=1,invariant=True)
c.setTitle(doc["title"])
c.setAuthor("AItoBit")
c.setSubject("Series 32 / "+doc["title"])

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

def lab_cover():
    hot=book=="32M"
    marker("cover",doc["title"])
    rect(0,0,W,H,navy)
    text(M,56,"AItoBit","Bold",16,mint)
    text(W-M,56,"SCIENTIFIC COMPUTING    /    "+book,"Bold",9,white,"right")
    line(M,78,W-M,78,"#44617B")
    titles=["Numerical Solvers","Across Many Cores"] if hot else ["Mixed Precision","With Error Budgets"]
    for i,t in enumerate(titles):
        text(M,164+i*52,t,"Bold",min(41,A/width(t,"Bold",1)),white if not i else mint)
    text(M,271,"FIVE WORKED EXERCISES     /     "+("HEAT DIFFUSION" if hot else "ITERATIVE REFINEMENT"),"Bold",10,amber)
    if hot:
        # Equispaced samples of the exact initial condition.
        for i in range(25):
            for j in range(25):
                f=math.sin(i*math.pi/24)*math.sin(j*math.pi/24)
                u,v=(28,61,85),(102,221,209)
                if f>.7: u,v,f=v,(255,187,107),(f-.7)/.3
                else: f/=.7
                tint="#"+"".join("%02x"%round(a+f*(b-a)) for a,b in zip(u,v))
                rect(W/2-150+i*12,326+j*12,11,11,tint)
        text(W/2,680,"A single sine mode on a square plate.","Body",15,white,"center")
    else:
        for i in range(16):
            for j in range(16):
                rect(W/2-152+i*19,324+j*19,17,17,amber if i==j else "#267980")
        text(W/2,680,"One sensitive direction in a 16 by 16 system.","Body",15,white,"center")
    line(M,732,W-M,732,"#44617B")
    text(M,769,"FORTRAN   /   MPI   /   JULIA" if hot else "JULIA   /   MPFR   /   CUDA C++","Bold",9,white)
    text(W-M,769,"LEAN 4   /   VERSO","Bold",9,mint,"right")
    c.showPage()

def lab_chart():
    hot=book=="32M"
    with (dest/"results"/("errors.csv" if hot else "trace.csv")).open(encoding="utf8") as f:
        rows=[r for r in csv.DictReader(f) if hot or (r["method"]=="mixed" and r["p"]=="22")]
    keys=["max_error","grid_l2_error"] if hot else ["audit_residual","forward_error"]
    legend=["Maximum","Grid L2"] if hot else ["Residual","Forward error"]
    text(M,465,"Error under refinement" if hot else "The residual crosses its target first","Bold",16,navy)
    text(M,489,"Comparison with the continuous solution" if hot else "Mixed corrections at condition number 4,194,304","Sans",11,dim)
    left,top,right,bottom=M+48,542,W-M-12,700
    lo,hi,step=(-7,-4,1) if hot else (-16,0,4)
    def level(v): return bottom-(v-lo)*(bottom-top)/(hi-lo)
    for exp in range(lo,hi+1,step):
        y=level(exp)
        line(left,y,right,y)
        text(left-7,y+3,"1e"+str(exp),"Mono",9,dim,"right")
    for ix,r in enumerate(rows):
        x=left+(right-left)*ix/(len(rows)-1)
        text(x,bottom+19,r["n" if hot else "step"],"Mono",9,ink,"center")
    for k,(key,color) in enumerate(zip(keys,[teal,coral])):
        rect(M+130*k,507,8,8,color)
        text(M+130*k+14,515,legend[k],"Bold",9,color)
        prev=None
        for ix,r in enumerate(rows):
            x=left+(right-left)*ix/(len(rows)-1)
            y=level(math.log10(float(r[key])))
            if prev: line(prev[0],prev[1],x,y,color,1.6)
            rect(x-3,y-3,6,6,color)
            prev=x,y
    text((left+right)/2,746,"Grid intervals per side" if hot else "Correction number","Sans",10,dim,"center")

def cover():
    marker("cover",doc["title"])
    rect(0,0,W,H,navy)
    text(M,56,"AItoBit","Bold",16,mint)
    text(W-M,56,"SERIES 32     /     SCIENTIFIC COMPUTING","Bold",9,white,"right")
    line(M,79,W-M,79,"#44617B")
    titles=["Matrix Multiplication","from Loops to GPU Tiles"]
    size=min(39,A/max(width(q,"Bold",1) for q in titles))
    for i,q in enumerate(titles):
        text(M,165+52*i,q,"Bold",size,mint if i else white)
    text(M,269,"32U  /  32M  /  32D  /  32P  /  32F","Mono",15,white)

    # Show the four tile products contributing to the center tile of C.
    # A: 9 by 12, B: 12 by 9, C: 9 by 9.
    unit=12.5
    def grid(x,y,rows,cols,name):
        for i in range(rows):
            for j in range(cols):
                left=x+j*unit
                top=y+i*unit
                color="#2B4862" if (i//3+j//3)%2==0 else "#223C54"
                if name=="A" and i//3==1:
                    color=["#2099A7","#47C2CE","#83E6E5","#B8F7F4"][j//3]
                if name=="B" and j//3==1:
                    color=["#C96832","#EF904B","#FFB773","#FFD8A8"][i//3]
                if name=="C":
                    if i//3==1 or j//3==1: color="#3B5970"
                    if i//3==1 and j//3==1: color=white
                rect(left,top,unit-(3 if j%3==2 else 1),unit-(3 if i%3==2 else 1),color)
        mid=x+cols*unit/2-1.5
        text(mid,586,name,"Bold",13,{"A":mint,"B":amber,"C":white}[name],"center")
        text(mid,608,f"{rows} × {cols}","Mono",10,"#B8CDD8","center")
    x1=M
    gap=(A-30*unit+3)/2
    x2=x1+12*unit+gap
    x3=x2+9*unit+gap
    cy=464
    grid(x1,cy-4.5*unit,9,12,"A")
    grid(x2,cy-6*unit,12,9,"B")
    grid(x3,cy-4.5*unit,9,9,"C")
    text(x2-gap/2-1.5,cy+6,"×","Sans",25,white,"center")
    text(x3-gap/2-1.5,cy+6,"=","Sans",25,white,"center")
    text(W/2,678,"One row of tiles meets one column of tiles.","Body",15,white,"center")
    line(M,732,W-M,732,"#44617B")
    text(M,769,"PYTHON   /   C++   /   CUDA   /   FORTRAN   /   JULIA","Bold",9,white)
    text(W-M,769,"LEAN 4   /   VERSO","Bold",9,mint,"right")
    c.showPage()

def chrome(n,section):
    text(M,32,"AItoBit     /     SCIENTIFIC COMPUTING","Bold",8.5,teal)
    text(W-M,32,section.upper(),"Bold",8.5,dim,"right")
    line(M,44,W-M,44)
    line(M,H-43,W-M,H-43)
    text(M,H-24,doc["title"],"Sans",8.5,dim)
    text(W-M-54,H-24,"CONTENTS","Bold",8,teal,"right")
    link("contents",W-M-124,H-40,W-M-45,H-10)
    text(W-M,H-24,str(n).zfill(2),"Bold",10,navy,"right")

def contents():
    marker("contents","Contents")
    chrome(2,"Reading guide")
    text(M,91,"Contents","Bold",29,navy)
    assert len(doc["sections"])==sections
    t="<br/>".join(inline(b["para"]) for b in doc["blocks"] if "para" in b)
    h=0
    if t:
        for z in (11.8,11.2,10.6,10.0,9.4):
            q=Paragraph(t,ParagraphStyle("front",fontName="Body",fontSize=z,leading=z*1.4,
                                          textColor=col(teal),splitLongWords=True))
            h=q.wrap(A,500)[1]
            if h<=118: break
        q.drawOn(c,M,H-111-h)
    y=111+h+36
    step=37 if is_lab else min(28.5,(774-y)/21)
    if step<20: raise ValueError("Shorten the opening blurb")
    for k,p in enumerate(doc["sections"],1):
        z=min(11.6,(A-75)/width(p["title"],"Sans",1))
        text(M,y,str(k).zfill(2),"Mono",9.4,teal)
        text(M+32,y,p["title"],"Sans",z,ink)
        text(W-M,y,str(k+2),"Bold",9.6,navy,"right")
        line(M,y+7,W-M,y+7)
        link("s"+str(k),M,y-step+7,W-M,y+7)
        y+=step
    if is_lab: lab_chart()
    c.showPage()


def table(y,raw,factor,draw):
    data=[[x.strip() for x in s.strip().strip("|").split("|")] for s in raw.splitlines() if s.strip()]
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
                align="left" if i==0 or max(len(row[i]) for row in data)>15 and k<=3 else "right"
                if k<=3 and len(data[0][i])>12: align="left"
                text(pos+8 if align=="left" else pos+dx-8,top+rh*.67,s,
                     "Bold" if j==0 else "Sans",z,white if j==0 else ink,align)
                pos+=dx
        line(M,y+rh*len(data),W-M,y+rh*len(data))
    return y+len(data)*rh+13*factor

def listing(y,raw,factor,draw):
    rows=[line for r in raw.splitlines() for line in (
        textwrap.wrap(r,width=100,replace_whitespace=False,break_on_hyphens=False) or [""])]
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
    if kind=="tile":
        d=5.9
        for i in range(17):
            for j in range(21):
                fill=coral if i==16 and j>=16 else "#6EB9BA" if i==16 or j>=16 else teal
                rect(M+j*d+(3 if j>=16 else 0),y+i*d+(3 if i==16 else 0),d-.8,d-.8,fill)
        x=M+162
        text(x,y+12,"17 × 21 OUTPUT     /     16 × 16 TILES","Bold",9,navy)
        for k,(color,t) in enumerate([(teal,"A full tile contributes 256 cells."),
                         ("#6EB9BA","The two edge tiles contribute 80 and 16 cells."),
                         (coral,"The corner tile contributes only 5 cells.")]):
            rect(x,y+28+k*23,8,8,color)
            text(x+16,y+35+k*23,t,"Sans",10,ink)
        line(M+130,y+100,x+4,y+100,coral,1)
        line(x+4,y+100,x+4,y+86,coral,1)
    elif kind=="time":
        text(M,y+10,"INTEL GPU    /    OPENCL    /    MILLISECONDS PER LAUNCH","Bold",8.5,dim)
        for i,(label,color) in enumerate([("Direct",teal),("Tiled",coral)]):
            x=W-M-114+65*i
            rect(x,y+2,8,8,color)
            text(x+14,y+10,label,"Bold",9,ink)
        # Nanoseconds from the first start to the last end in each batch of 20.
        direct=[91285468,91086562,91745884,96013593,84754323,85027448,88356510]
        tiled=[42281770,41970104,40041718,40260728,40989947,39691510,43118958]
        left=M+22
        bottom=y+105
        step=(W-M-left)/7
        for j in range(6):
            yp=bottom-15.6*j
            line(left,yp,W-M,yp,light if j else dim)
            text(left-9,yp+3,str(j),"Sans",8.5,dim,"right")
        for j,(a,b) in enumerate(zip(direct,tiled)):
            x=left+step*(j+.5)
            for xp,t,color in [(x-18,a,teal),(x+1,b,coral)]:
                h=15.6*t/2e7
                rect(xp,bottom-h,17,h,color)
            text(x,bottom+14,"Pair "+str(j),"Sans",8.5,dim,"center")


def body(idx,page,factor,draw):
    y=117
    def section(p,y,sub):
        if sub:
            y+=5*factor
            if draw: text(M,y+13*factor,p["title"],"Bold",min(13.5*factor,A/width(p["title"],"Bold",1)),teal)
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
                                             textColor=col(teal if lead else ink),splitLongWords=True))
                dh=q.wrap(A,H)[1]
                if draw: q.drawOn(c,M,H-y-dh)
                y+=dh+10.7*factor
        for ss in p["sections"]:
            y=section(ss,y,True)
        return y
    y=section(page,y,False)
    if idx in (6,9):
        kind,dy={6:("tile",112),9:("time",130)}[idx]
        if draw: chart(kind,y+4)
        y+=dy+7
    return y

def page(idx,p):
    typ="Series 32    /    Section "+str(idx).zfill(2)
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

if is_lab: lab_cover()
else: cover()
contents()
for idx,p in enumerate(doc["sections"],1):
    page(idx,p)
c.save()
