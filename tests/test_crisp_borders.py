"""Check the BLP container, single stroke, mirrored corners and exact seams."""
from pathlib import Path
from struct import unpack
import importlib.util
from xml.etree import ElementTree as ET

ROOT=Path(".")
ASSETS=ROOT/"XPerlCompact"/"Images"
spec=importlib.util.spec_from_file_location("rounded",ROOT/"tools"/"generate_rounded_borders.py")
gen=importlib.util.module_from_spec(spec); spec.loader.exec_module(gen)
for name,edge_size,inset,stroke,radius in (
    ("XPerl_CrispEdge",16,4,1.75,3.75),
    ("XPerl_CrispEdgeSmall",10,2,1.25,2.5),
):
    data=(ASSETS/(name+".blp")).read_bytes()
    assert data==gen.blp(gen.atlas(edge_size,inset,stroke,radius))
    magic,kind,encoding,alphaDepth,alphaEncoding,mip,w,h,*rest=unpack("<4sI4BII16I16I",data[:148])
    assert (magic,kind,encoding,alphaDepth,alphaEncoding,mip,w,h)==(b"BLP2",1,1,8,8,1,512,64)
    offsets,sizes=rest[:16],rest[16:]
    offset=1172
    for start,size in zip(offsets,sizes):
        if not start:
            assert size==0; continue
        assert start==offset
        offset+=size
    assert offset==len(data)
    assert all(data[148+i*4:152+i*4]==bytes((255,255,255,i)) for i in range(256))
    a=data[1172+w*h:1172+2*w*h]
    assert data[1172:1172+w*h]==a  # both decoder styles agree
    def tile(i,x,y): return a[y*w+i*64+x]
    line=[tile(0,x,31) for x in range(64)]
    assert line[0]==line[-1]==0 and max(line)==255
    opaque=[x for x,v in enumerate(line) if v==255]
    assert opaque==list(range(opaque[0],opaque[-1]+1))
    # Rectilinear edge band has one contiguous solid center, not a glow.
    assert sum(0<v<255 for v in line)<=2
    assert abs(sum(line)*edge_size/(255*64)-stroke)<.05
    for x in range(64):
        for y in range(64):
            assert tile(0,x,y)==line[x]==tile(2,x,y)
            assert tile(1,63-x,y)==line[x]==tile(3,63-x,y)
            assert tile(4,x,y)==tile(5,63-x,y)==tile(6,x,63-y)==tile(7,63-x,63-y)
        assert tile(4,x,63)==line[x] and tile(4,63,x)==line[x]
    # A genuine corner, not two right-angle edges.
    at=int((inset-stroke+.2)*64/edge_size)
    assert tile(4,at,at)==0 and any(0<tile(4,x,y)<255 for y in range(64) for x in range(64))
    print(name,"lossless alpha, correct atlas seams, rounded single stroke",stroke,"UI units")

ns={"x":"http://www.blizzard.com/wow/ui/"}
for module in ("","_Player","_Target","_TargetTarget","_Party","_PlayerPet","_PartyPet","_RaidFrames","_RaidPets"):
    for file in (ROOT/("XPerlCompact"+module)).glob("*.xml"):
        for bd in ET.parse(file).findall(".//x:Backdrop",ns):
            if "XPerl_FrameBack" not in bd.get("bgFile","") or not bd.get("edgeFile"): continue
            assert "XPerl_CrispEdge" in bd.get("edgeFile"),(file,bd.attrib)
            size=int(bd.find("x:EdgeSize/x:AbsValue",ns).get("val"))
            assert bd.get("edgeFile").endswith("Small")==(size<=12),(file,bd.attrib)
print("All core unit-frame XML backdrops use the crisp atlas")
