-- The Christmas packs in rarity order. Every pack is a self-contained module in HolidayPacks.
local order={
    "CandyCane","Peppermint","BrownPaper","UglySweater","SnowPal",
    "Gingerbread","StringLights","HotCocoa","Mistletoe","TrimTree",
    "Nutcracker","Northbound","SnowGlobe","JingleBells",
    "CathedralGlass","JackFrost","YuleHearth","Toymaker",
    "PolarLights","SugarPlum","Yeti","YetToCome",
    "SaintNicholas","CrimsonBeacon","Krampus",
}
local slots={{"skin","skins"},{"bullet","bullets"},{"tracer","tracers"},{"card","backgrounds"}}
local Packs={list={},byKey={},items={}}
for _,name in order do
    local pack=require(script.Parent.HolidayPacks:WaitForChild(name))
    assert(not Packs.byKey[pack.key],"Duplicate pack "..pack.key)
    Packs.byKey[pack.key]=pack;table.insert(Packs.list,pack)
    for _,slot in slots do
        local piece=pack.pieces[slot[1]]
        table.insert(Packs.items,{id=slot[1].."_xmas_"..pack.key,category=slot[2],name=piece[1],description=piece[2],
            rarity=pack.rarity,color=pack.color,visual="holiday",holiday=pack.key,limited="christmas",setName=pack.name,
            length=slot[1]=="tracer" and pack.length or nil,frames=slot[1]=="tracer" and 1 or nil})
    end
end
return Packs
