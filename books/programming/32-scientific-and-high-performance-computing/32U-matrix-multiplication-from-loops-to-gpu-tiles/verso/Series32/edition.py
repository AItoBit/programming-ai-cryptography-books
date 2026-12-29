"""Select one document in the shared Series32 Verso project."""
from pathlib import Path
import argparse
root=Path(__file__).resolve().parent
base=root.parents[1]
parser=argparse.ArgumentParser()
parser.add_argument("book",choices=["32U","32M","32D"],nargs="?",default="32U")
book=parser.parse_args().book
is_lab=book!="32U"
stem,study={"32U":("32U-Series",""),"32M":("Heat","32M-heat"),"32D":("Budget","32D-mixed")}[book]
dest=base/study
source=root/"_out"/(book if is_lab else "")
html_path=(dest/"verso" if is_lab else root)/(stem+".html")
pdf_path=dest/"pdf"/(stem+".pdf")
sections=5 if is_lab else 22
