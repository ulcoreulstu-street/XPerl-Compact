"""Stable release metadata must never point at the 3.3.5a or development branch."""
from pathlib import Path
import re
root=Path('.')
files=sorted(root.glob('XPerlCompact*/XPerlCompact*.toc'))
assert len(files)==16
branch="https://github.com/ulcoreulstu-street/XPerl-Compact/tree/reborn"
for path in files:
    raw=path.read_text(encoding="utf-8-sig")
    entries={}
    for key,value in re.findall(r"^## ([^:\n]+):\s*([^\n]+)$",raw,re.M):
        assert key not in entries,(path,key)
        entries[key]=value.strip()
    assert entries["Interface"]=="50400",path
    assert entries["Version"]=="2.0.0",path
    assert entries["X-Sirus-Category"]=="16",path
    assert entries["X-Sirus-Update"]==f"{branch}/{path.parent.name}",path
    assert path.stem==path.parent.name
    if path.parent.name=="XPerlCompact":
        assert entries["X-Website"]==branch
    else:
        assert "XPerlCompact" in entries.get("RequiredDeps",entries.get("Dependencies","")) or "XPerlCompact" in entries.get("OptionalDeps","") or "XPerlCompact" in raw, path
for path in [root/"XPerlCompact/XPerl_Reborn.lua",root/"XPerlCompact/localization.lua",root/"XPerlCompact/localization.itIT.lua",root/"XPerlCompact/localization.ruRU.lua"]:
    data=path.read_bytes()
    assert b"2.0.0" in data and b"2.0.0-alpha" not in data,path
print("16 modules: 50400, 2.0.0, category 16, unique directory URLs in stable reborn branch")
