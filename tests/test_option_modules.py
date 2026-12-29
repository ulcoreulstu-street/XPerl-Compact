"""Run from the repository root: python3 tests/test_option_modules.py.
Check XML + Lua addon-ID consumers, not global frame names (which stay XPerl_*).
"""
import pathlib
import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET

root = pathlib.Path(".")
modules = {p.parent.name for p in root.glob("XPerlCompact*/*.toc")}
assert len(modules) == 16
api = re.compile(r'\b(?:IsAddOnLoaded|LoadAddOn|EnableAddOn|DisableAddOn|GetAddOnInfo|GetAddOnMetadata|GetAddOnMemoryUsage|GetAddOnCPUUsage)\(\s*"([^"]+)"')
legacy_external = {"XPerl_TeamSpeak", "XPerl_GrimReaper"}
for f in root.glob("XPerlCompact*/**/*"):
    if f.suffix not in {".lua", ".xml"}:
        continue
    source = f.read_bytes().decode("utf-8", errors="replace")
    for name in api.findall(source):
        if name.startswith("XPerl") and name not in legacy_external:
            assert name in modules or name == "XPerlCompact_", (f, name)

xml = root / "XPerlCompact_Options/XPerl_FrameOptions.xml"
ns = {"x": "http://www.blizzard.com/wow/ui/"}
tree = ET.parse(xml)
panel = tree.find('.//x:Frame[@name="$parent_Player_Options"]', ns)
assert panel is not None
buffs = panel.find('./x:Frames/x:Frame[@name="$parent_Buffs"]', ns)
assert buffs is not None
controls = {e.get("name") for e in buffs.iter()}
for name in ("PlayerBuffs", "PlayerDebuffs", "PlayerBuffsAbove", "HideBlizzardBuffBar", "FlashExpiring", "Cooldowns", "MaxBuffs", "BuffSize", "DebuffSize", "BuffWrap", "MaxRows"):
    assert "$parent_" + name in controls, name
handler = buffs.find("./x:Scripts/x:OnShow", ns).text
assert "XPerlCompact_PlayerBuffs" in handler
lua = """
local enabled = true
function IsAddOnLoaded(name)
  assert(name == "XPerlCompact_PlayerBuffs", name)
  return enabled
end
local self = {hidden = false, Hide = function(f) f.hidden = true end}
local function onShow(self)
""" + handler + """
end
onShow(self)
assert(not self.hidden, "loaded PlayerBuffs must not hide its options")
enabled = false
onShow(self)
assert(self.hidden, "missing PlayerBuffs must hide its options")
print("Player buff panel: both loaded and absent module cases passed")
"""
with tempfile.TemporaryDirectory() as tmp:
    file = pathlib.Path(tmp) / "panel.lua"
    file.write_text(lua)
    subprocess.run(["texlua", str(file)], check=True)
print("Module-name audit and all 11 player aura controls passed.")
