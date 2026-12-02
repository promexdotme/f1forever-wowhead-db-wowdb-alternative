"""Validate shared contributor catalogs and compile both addons using standard Python."""
import argparse
import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
ADDONS = HERE.parent / "addon" if (HERE.parent / "addon/F1Forever").is_dir() else HERE.parent
CODES = "enUS deDE esES esMX frFR koKR ptBR ruRU zhCN zhTW".split()
TOKEN = re.compile(r"\{\{pin:(\d+)\}\}")


def unique(pairs):
    obj = {}
    for key,val in pairs:
        if key in obj:
            raise ValueError(f"Duplicate JSON key {key}")
        obj[key]=val
    return obj


def read(folder, name):
    return json.loads((HERE/folder/(name+".json")).read_text(encoding="utf8"),object_pairs_hook=unique)


def quote(text):
    return json.dumps(text,ensure_ascii=False)


def checked(entry, context):
    if not isinstance(entry,str) or not entry.strip() or "|" in entry or any(ord(c)<32 and c!="\n" for c in entry):
        raise ValueError(f"Invalid text at {context}")
    return entry


def render_comment(text, refs, context):
    checked(text,context)
    parts,rows,seen=[],[],set()
    prev,size=0,0
    for match in TOKEN.finditer(text):
        n=int(match[1])
        if n in seen or not 1<=n<=len(refs):
            raise ValueError(f"Invalid or duplicate pin {n} at {context}")
        seen.add(n)
        label,*rest=refs[n-1]
        literal=text[prev:match.start()]
        parts.extend((literal,label))
        size+=len(literal.encode())
        rows.append([size+1,label,*rest])
        size+=len(label.encode())
        prev=match.end()
    parts.append(text[prev:])
    plain="".join(parts)
    if len(seen)!=len(refs) or "{{" in plain or "}}" in plain:
        raise ValueError(f"Missing or malformed pin at {context}")
    return plain,rows


def table(values):
    return "{"+",".join(quote(v) if isinstance(v,str) else str(v) for v in values)+"}"


def compile_all(write):
    english=read("comments","enUS")
    pins=read("comments","pins")
    if set(pins)-set(english):raise ValueError("Orphaned quest pins")
    for qid, refs in pins.items():
        for record in refs:
            if not isinstance(record,list) or len(record)!=6:
                raise ValueError(f"Invalid pin record at quest {qid}")
            label,area,x,y,zone,role=record
            if not (isinstance(label,str) and isinstance(area,int) and area>0 and 0<x<100 and 0<y<100 and zone and role):
                raise ValueError(f"Invalid destination at quest {qid}")
    reference=read("interface","enUS")
    scope=read("interface","scope")
    if set(scope)!={"F1Forever","F1Comments"} or set(reference)!=set().union(*scope.values()):
        raise ValueError("Interface scope and English keys disagree")
    if write:
        raw=(ADDONS/"F1Forever/Data/QuestComments.lua").read_text(encoding="utf8")
        prefix,pin_table,raw_pins=raw.partition("A.Data.QuestTipPins = {")
        if not pin_table:raise ValueError("Missing verified pin-button table")
        known=set(re.findall(r'^    \[(\d+)\] = "',prefix,re.M))
        if known-set(english):
            raise ValueError("New English quest tips need to be imported before compiling translations")
    outputs={}
    for code in CODES:
        tips=read("comments",code)
        ui=read("interface",code)
        if tips.keys()!=english.keys() or ui.keys()!=reference.keys():
            raise ValueError(f"Missing or unexpected keys in {code}")
        for k,v in ui.items():
            checked(v,(code,k))
            if re.findall(r"%[sdif]",v)!=re.findall(r"%[sdif]",k):
                raise ValueError(f"Format placeholders differ in {code} {k}")
        header=["local _, A = ...","if A.skipComments then return end"]
        if code!="enUS": header[1]=f'if A.skipComments or A.UILocale ~= "{code}" then return end'
        text_rows=["A.Data.QuestTips = {"]
        link_rows=["A.Data.QuestTipLinks = {"]
        for qid in sorted(english,key=int):
            body,links=render_comment(tips[qid],pins.get(qid,[]),(code,qid))
            if not write: continue
            text_rows.append(f"    [{int(qid)}] = {quote(body)},")
            if links:
                link_rows.append(f"    [{int(qid)}] = {{"+",".join(map(table,links))+"},")
        text_rows.append("}")
        link_rows.append("}")
        if not write: continue
        for addon,keys in scope.items():
            base=ADDONS/addon
            if code=="enUS":
                # The offline evidence build owns the separate pin-button table.
                path=base/"Data/QuestComments.lua"
                outputs[path]="\n".join(header+['if not A.UILocale or A.UILocale=="enUS" then']+text_rows+["end",""])+pin_table+raw_pins
                outputs[base/"Data/QuestTipLinks.lua"]="\n".join(header+['if A.UILocale and A.UILocale~="enUS" then return end']+link_rows+[""])
            else:
                outputs[base/f"CommentLocales/{code}.lua"]="\n".join(header+text_rows+link_rows+[""])
                ui_rows=["local _, A = ...",f'if A.UILocale ~= "{code}" then return end',"A.UIStrings = {"]
                for key in keys:
                    if ui[key]!=key:ui_rows.append(f"    [{quote(key)}]={quote(ui[key])},")
                outputs[base/f"Locales/{code}.lua"]="\n".join(ui_rows+["}",""])
    if write:
        for path,value in outputs.items():
            path.parent.mkdir(parents=True,exist_ok=True)
            if path.is_file() and path.read_text(encoding="utf8")==value:continue
            stage=path.with_suffix(".tmp")
            stage.write_text(value,encoding="utf8")
            stage.replace(path)
    print(f"{len(CODES)} locales; {len(english)} quests; {len(reference)} interface keys; "
          f"{sum(map(len,pins.values()))} verified pin references per locale.")


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true",help="regenerate runtime files in both addon folders")
    compile_all(parser.parse_args().write)
