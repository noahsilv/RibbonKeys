"""Verify every captured menu label and traverse the active callback against inert hosts."""
from pathlib import Path
import json,runpy,subprocess,tempfile
import plistlib as p
from collections import Counter
apps=[('Word','Word'),('PowerPoint','PowerPoint'),('OneNote','onenote_mac'),('Outlook','outlook_compose_tableEnabled')]
def inspect_rb(app,f):
    base=Path('/Applications/Microsoft '+app+'.app/Contents')
    fw=base/'Frameworks/mso40ui.framework/Resources'
    names=p.loads((fw/'TbCtlAutoIDToName.strings').read_bytes())
    a=p.loads((base/'Resources'/(f+'.ribbonb')).read_bytes())["$objects"]
    def val(x):return a[x.data] if isinstance(x,p.UID) else x
    def field(o,n):return val(o.get('kOUIRibbon'+n+'Key')) if isinstance(o,dict) else None
    def walk(o,parent=(),level=0):
        ident=field(o,'Identifier'); sub=field(o,'Subitems')
        name=names.get(str(ident),'')
        if name or ident:
            yield (level,name,field(o,'ControlType'),parent,o)
        for r in (sub.get('NS.objects',[]) if isinstance(sub,dict) else []):
            yield from walk(val(r),parent+(name,),level+1)
    for t in ['Tabs','ContextualTabs']:
        yield from walk(field(a[1],t))

here=Path(__file__).resolve().parent
d=runpy.run_path(str(here/'test-ribbon-shortcuts.py'))
model=d["test"][:-len(d["tests"])]+d["tests"][:d["tests"].index("func pump()")]
model += (here/"OfficeChecks.swift").read_text()
assert "import Cocoa" not in model and "import ApplicationServices" not in model and "import AppKit" not in model
assert ".postToPid(" not in model and "tapCreate" not in model and "AXIsProcessTrusted" not in model
raw={}
for app,f in apps:
    if not (Path('/Applications/Microsoft '+app+'.app/Contents/Resources')/(f+'.ribbonb')).is_file():
        print("NO METADATA",app)
        continue
    rows=list(inspect_rb(app,f))
    unique=sorted(set(name for _,name,kind,_,_ in rows if name and kind in {8,9,10,24}))
    raw[app]=unique
    print("METADATA",app,len(unique),"distinct menu-like IDs (types 8, 9, 10, 24), labels checked as synthetic rows only",flush=True)
    assert unique
# Menus on 23 default tabs and selected Shape Format controls in Office 16.115.3.
visible={
  "word": {
    "Home": "Paste|Change Case|Underline|Text Effects|Text Highlight Color|Font Color|Bullets|Numbering|Multilevel List|Line and Paragraph Spacing|Shading|Borders|Styles",
    "Insert": "Pages|Table|Pictures|Shapes|3D Models|SmartArt|Chart|Screenshot|Media|Links|Header|Footer|Page Number|Text|Equation",
    "Draw": "Eraser|Add",
    "Design": "Themes|show more items|Colors|Fonts|Paragraph Spacing|Page Color",
    "Layout": "Margins|Orientation|Size|Columns|Breaks|Line Numbers|Hyphenation|Position|Wrap Text|Bring Forward|Send Backward|Align|Group|Rotate",
    "References": "Table of Contents|Add Text|Next Footnote|Style:|Bibliography|Change Provider",
    "Mailings": "Start Mail Merge|Select Recipients|Insert Merge Field|Rules|Merge Range|Finish & Merge",
    "Review": "Spelling and Grammar|Translate|Comments|Tracking|Changes|Compare|Protect|Hide Ink",
    "View": "Switch Windows|Macros"
  },
  "slides": {
    "Home": "Paste|Copy|New Slide|Interactive Slide|Layout|Section|Character Spacing|Change Case|Text Highlight Color|Font Color|Bullets|Numbering|Line Spacing|Columns|Text Direction|Align Text|Convert to SmartArt|Picture|Shapes|Arrange|Quick Styles|Shape Fill|Shape Outline",
    "Insert": "New Slide|Interactive Slide|Table|Pictures|Screenshot|Shapes|3D Models|SmartArt|Chart|Zoom|WordArt|Equation|Video|Audio",
    "Draw": "Eraser|Add",
    "Design": "show more items|Variants|Colors|Fonts|Background Styles|Layout|Slide Size",
    "Transitions": "show more items|Effect Options|Sound:",
    "Animations": "Preview|show more items|show more items|Exit Effects|Path Animation|Effect Options|Trigger|Start:",
    "Slide Show": "Custom Show|Record|Subtitle Settings",
    "Record": "Clear Recording|Reset to Cameo",
    "Review": "Check Accessibility|Delete|Show Comments|Restrict Permission|Hide Ink",
    "View": "",
    "Shape Format": "Shapes|Edit Shape|Merge Shapes|show more items|Shape Fill|Shape Outline|Shape Effects|show more items|Text Fill|Text Outline|Text Effects|Bring Forward|Send Backward|Reorder Objects|Align|Group|Rotate"
  },
  "notes": {
    "Home": "Paste|Bullets|Numbering|Subscript and Superscript|Text Highlight Color|Font Color|Paragraph Alignment|show more items|show more items",
    "Insert": "Table|Screenshot|show more items",
    "Draw": "Eraser|show more items|Ink Color|show more items",
    "View": "Page Versions|Deleted Notes|Password Protection|Paper Color|Paper Style|Translate"
  }
}
# Each menu-like position also belongs to the complete ribbon sample.
positions=json.loads((here/'RibbonPositions.json').read_text())
for host,tabs in positions.items():
    assert set(tabs)==set(visible[host])
    for tab,(roles,_,_) in tabs.items():
        menus=[name for group in roles.split(';') if group[:2] in ('m=','p=') for name in group[2:].split('|')]
        assert Counter(menus)==Counter(filter(None,visible[host][tab].split('|'))),(host,tab)

with tempfile.TemporaryDirectory(prefix='AltKeysLite-test-office.') as tmp:
    work=Path(tmp)
    src=work/'main.swift'
    src.write_text(model)
    (work/'inventory.json').write_text(json.dumps(dict(visible=visible,raw=raw)))
    subprocess.run(['/usr/bin/swiftc','-warnings-as-errors',str(src),'-o',str(work/'model')],check=True,timeout=60)
    subprocess.run([str(work/'model'),str(work/'inventory.json'),str(here/'RibbonPositions.json')],timeout=160,check=True)
