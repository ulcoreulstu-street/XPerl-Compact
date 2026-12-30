"""Check initial anchors and ensure color changes cannot restore the old counter backdrops."""
from pathlib import Path
from xml.etree import ElementTree as ET
ns={"x":"http://www.blizzard.com/wow/ui/"}
player=ET.parse("XPerlCompact_Player/XPerl_Player.xml")
icon=player.find('.//x:Frame[@name="$parentclassFrame"]/x:Anchors/x:Anchor',ns)
assert icon.attrib["relativeTo"]=="$parentnameFrame"
assert icon.attrib["point"]=="RIGHT"
for path, name in (
    ("XPerlCompact_Player/XPerl_Player.xml", "$parentclassFrame"),
    ("XPerlCompact_Target/XPerl_Target.xml", "$parenttypeFramePlayer"),
):
    node=ET.parse(path).find(f'.//x:Frame[@name="{name}"]',ns)
    assert node.attrib["hidden"]=="true"
    size=node.find("x:Size/x:AbsDimension",ns)
    assert size.attrib=={"x":"14","y":"14"}
    anchor=node.find("x:Anchors/x:Anchor",ns)
    assert anchor.attrib["relativeTo"]=="$parentnameFrame"
    assert anchor.attrib["point"]=="RIGHT" and anchor.attrib["relativePoint"]=="RIGHT"
    assert anchor.find("x:Offset/x:AbsDimension",ns).attrib=={"x":"-5","y":"0"}

for path in ("XPerlCompact_Player/XPerl_Player.xml","XPerlCompact_Target/XPerl_Target.xml"):
  node=ET.parse(path).find('.//x:Frame[@name="$parenthighlight"]',ns)
  assert node is not None
  for obj in node.findall(".//x:AbsDimension",ns):
    assert obj.attrib.get("x")=="0",path
raid=Path("XPerlCompact_RaidHelper")
xml=ET.parse(raid/"XPerl_AssistFrame.xml")
config=(raid/"XPerl_Config.lua").read_text()
logic=(raid/"XPerl_AssistFrame.lua").read_text()
for name in ("XPerl_Player_TargettingFrame","XPerl_Target_AssistFrame"):
 node=xml.find(f'.//x:Button[@name="{name}"]',ns)
 assert node is not None
 assert node.find("x:Backdrop",ns) is None
 assert node.find("x:Scripts/x:OnClick",ns) is not None
 assert node.find("x:Scripts/x:OnEnter",ns) is not None
 assert "XPerl_RegisterPerlFrames("+name not in config
 assert name+":SetBackdropBorderColor" not in logic
 assert "XPerl_Compact_PositionCounter" in config
print("Compact XML: correct initial class and highlight anchors, transparent counters, click + tooltip retained.")
options=ET.parse("XPerlCompact_Options/XPerl_FrameOptions.xml")
custom=options.find('.//x:Frame[@name="$parent_Profiles"]',ns)
assert custom is not None
names={e.get("name") for e in custom.iter()}
assert "XPerl_Options_Profiles_Name" not in names
assert "XPerl_Options_Profiles_AutoApply" not in names
assert "$parent_AutoApply" in {e.get("name") for e in options.find('.//x:Frame[@name="$parent_Layout"]',ns).iter()}
for name in ("Enable","Party","Raid","Texture","Color","ModeSeparate","ModeOverlay","HealEnable","HealTexture","HealColor","HealModeSeparate","HealModeOverlay"):
    assert "XPerl_Options_Profiles_Absorb_"+name in names
assert "XPerl_Options_Profiles_HealPrediction" in names
assert "XPerl_Options_Profiles_HiddenDebuffs" in names
for name in ("XPerl_Player_TargettingFrame","XPerl_Target_AssistFrame"):
    node=xml.find(f'.//x:Button[@name="{name}"]',ns)
    assert node.attrib["frameStrata"]=="DIALOG" and node.attrib["parent"]=="UIParent" and node.attrib["enableMouse"]=="true"
print("Custom Sirus: unified profile controls, full absorb settings, existing aura filter and heal prediction.")

target=ET.parse("XPerlCompact_Target/XPerl_Target.xml")
icon=target.find('.//x:Frame[@name="$parenttypeFramePlayer"]',ns)
assert icon.find('.//x:Texture[@name="$parentclassTexture"]',ns).attrib["hidden"]=="true"
sword=target.find('.//x:Texture[@name="$parentcombatIcon"]',ns)
assert sword.find('x:Size/x:AbsDimension',ns).attrib=={"x":"14","y":"14"}
assert sword.find('x:Anchors/x:Anchor/x:Offset/x:AbsDimension',ns).attrib["x"]=="-24"
code=Path("XPerlCompact_Target/XPerl_Target.lua").read_text()
assert "XPerl_Compact_InitRoundedClassIcon" in code
assert "XPerl_Compact_SetRoundedClassIcon" in code
assert "self.typeFramePlayer.classTexture:Show()" not in code
print("Target/focus: original square is hidden and combat icon has a separate initial anchor.")

layout=options.find('.//x:Frame[@name="$parent_Layout"]',ns)
assert len(options.findall('.//x:CheckButton[@name="$parent_SettingsMethod"]',ns))==1
assert layout.find('.//x:CheckButton[@name="$parent_SettingsMethod"]',ns) is not None
assert layout.find('.//x:Button[@name="$parent_Reset"]',ns) is not None
assert options.find('.//x:Frame[@name="XPerl_Options_DropDown_LoadSettings"]',ns) is None
print("Profiles: one sidebar for settings mode, reset, save/load and character list; old right dropdown removed.")
