local f = assert(io.open("XPerlCompact/XPerl.lua","rb"))
local code = f:read("*a"); f:close()
local a = assert(code:find("local function XPerl_MinimapRadii",1,true))
local b = assert(code:find("-- DiffColour",a,true))
local config = {minimap={pos=186,radius=78}}
local loadfn = loadstring or load
local chunk = assert(loadfn("local conf=...\n"..code:sub(a,b-1))); chunk(config)
function cos(deg) return math.cos(math.rad(deg)) end
function sin(deg) return math.sin(math.rad(deg)) end
if not math.atan2 then math.atan2=function(y,x) return math.atan(y,x) end end
local w,h,scale=140,140,0.8
Minimap = {}
function Minimap:GetWidth() return w end
function Minimap:GetHeight() return h end
function Minimap:GetCenter() return 950,650 end
function Minimap:GetEffectiveScale() return scale end
local button={anchors={{"CENTER", Minimap, "RIGHT"}}}
function button:ClearAllPoints() self.anchors={} end
function button:SetPoint(...) table.insert(self.anchors,{...}) end
local function near(a,b) return math.abs(a-b)<0.001 end
local function check(x,y)
    assert(#button.anchors==1)
    local p=button.anchors[1]
    assert(p[1]=="CENTER" and p[2]==Minimap and p[3]=="CENTER" and near(p[4],x) and near(p[5],y))
end
config.minimap.pos=180
XPerl_MinimapButton_UpdatePosition(button); check(76,0)
w,h=204,204
for i=1,100 do XPerl_MinimapButton_UpdatePosition(button); check(108,0) end
w,h=204,180
config.minimap.pos=90
XPerl_MinimapButton_UpdatePosition(button); check(0,96)
local dx,dy,alt=108,0,false
function GetCursorPosition() return (950+dx)*scale,(650+dy)*scale end
function IsAltKeyDown() return alt end
XPerl_MinimapButton_Dragging(button,0); check(108,0)
scale=1.3; dx,dy=0,96
XPerl_MinimapButton_Dragging(button,0); check(0,96)
alt=true; dx,dy=216,0
XPerl_MinimapButton_Dragging(button,0); assert(config.minimap.radius==148); check(108*148/78,0)
alt=true; dx,dy=2,0
XPerl_MinimapButton_Dragging(button,0); assert(config.minimap.radius==78); check(108,0)
w,h=0,0
XPerl_MinimapButton_UpdatePosition(button); check(108,0)
print("Minimap: legacy angle/radius, resized map, one anchor, scaled dragging, alt radius and unavailable dimensions passed.")
-- Extract launcher click function and exercise both LDB and minimap signatures.
local c=assert(code:find("function XPerl_MinimapButton_OnClick",1,true))
local d=assert(code:find("-- XPerl_MinimapMenu_OnLoad",c,true))
assert(loadfn(code:sub(c,d-1)))()
GameTooltip={Hide=function() end}
local opened,closed,menu=0,0,0
XPerlLocked=1
function XPerl_UnlockFrames() opened=opened+1 end
function XPerl_LockFrames() closed=closed+1 end
function XPerl_MinimapMenu() menu=menu+1 end
XPerl_MinimapButton_OnClick({}, "LeftButton")
XPerl_MinimapButton_OnClick("LeftButton")
XPerl_MinimapButton_OnClick()
XPerl_MinimapButton_OnClick({})
XPerl_MinimapButton_OnClick({}, "RightButton")
XPerl_MinimapButton_OnClick("RightButton")
assert(opened==4 and menu==2)
XPerlLocked=0; XPerl_Options={IsShown=function() return true end}
XPerl_MinimapButton_OnClick({}, "LeftButton"); assert(closed==1)
XPerl_Options.IsShown=function() return false end
XPerl_MinimapButton_OnClick(); assert(opened==5)
print("Launcher: frame/button, single button, no arguments, right-click menu, hidden options recovery passed.")
