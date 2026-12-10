local Ranks=require(script.Parent.RankIcons)
local Info=require(script.Parent.ProgressionInfo)
local Packs={list={},byKey={},rarity="Prestige",rarityColor="82f5ee"}
local colors={"ff904b","a4c7ef","38ec90","4e9dff","cb71ff","ff4968","ffd439","80f4fa","ff6835","aa62ff","56baff","c891ff"}
local pieces={
    {"skin","skins","Skin","Square body shell"},
    {"bullet","bullets","Bullet Skin","Circular projectile"},
    {"tracer","tracers","Tracer","Luminous projectile wake"},
    {"card","backgrounds","Background","Animated player card"},
}
for index,emblem in Ranks.entries do
    local pack={key=emblem.key,index=index,name=emblem.name,items={}}
    for _,piece in pieces do
        local item={id=piece[1].."_"..emblem.key:gsub("-","_"),category=piece[2],name=emblem.name.." "..piece[3],
            description=piece[4].." inspired by the "..emblem.name.." emblem. Redeem in Progression after reaching "..Info.title(index)..".",
            rarity=Packs.rarity,color=colors[index],visual="prestige",prestigePack=pack.key,setName=pack.name}
        if item.category=="tracers" then item.length=4.4 end
        table.insert(pack.items,table.freeze(item))
    end
    table.freeze(pack.items)
    Packs.list[index]=table.freeze(pack)
    Packs.byKey[pack.key]=pack
end

function Packs.reached(data,pack)
    return pack~=nil and Info.current(data)>=pack.index
end

function Packs.owned(owned,pack)
    for _,item in pack.items do
        if (owned[item.id] or 0)<1 then return false end
    end
    return true
end

table.freeze(Packs.list)
table.freeze(Packs.byKey)
return table.freeze(Packs)
