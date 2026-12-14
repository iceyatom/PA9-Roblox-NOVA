return function(t)
    local shared=game.ReplicatedStorage.NOVA
    local C=require(shared.InventoryCatalog)
    local R=require(shared.CollectionRows)
    t.test("collection rows list every cosmetic exactly once",function()
        local seen,count={},0
        local tabs=R.build(C)
        for _,tab in tabs do for _,row in tab.rows do for _,item in row.items do assert(not item.limited,item.id) end end end
        for _,event in R.events(C,require(shared.LimitedEvents)) do
            for _,row in event.rows do for _,item in row.items do assert(item.limited==event.id,item.id) end end
            table.insert(tabs,event)
        end
        for _,tab in tabs do
            local total=0
            assert(#tab.rows>0)
            for _,row in tab.rows do
                local pieces=0
                for category,item in row.items do
                    assert(item.category==category and not seen[item.id]);seen[item.id]=true
                    pieces+=1;count+=1
                    assert(row.set==(item.collectionId~=nil))
                end
                assert(pieces==row.total and (row.set or pieces==1));total+=pieces
            end
            assert(total==tab.total)
        end
        for _,item in C.items do
            assert((seen[item.id]==true)==(item.category~="crates" and item.category~="tokens"),item.id)
        end
        assert(count>0)
    end)
    t.test("collection rows keep mixed-rarity sets whole and split duplicate slots",function()
        local function item(id,category,rarity,set) return {id=id,name=id,category=category,rarity=rarity,collectionId=set,collectionName=set} end
        local tabs=R.build({rarities={"Common","Rare","Epic"},items={
            item("loose","skins","Rare"),
            item("a1","skins","Rare","a"),item("a2","bullets","Rare","a"),item("a3","sounds","Epic","a"),
            item("b1","skins","Rare","b"),item("b2","skins","Epic","b"),
            item("crate","crates","Common")}})
        assert(#tabs==2 and tabs[1].rarity=="Rare" and tabs[2].rarity=="Epic")
        local rare,epic=tabs[1].rows,tabs[2].rows
        assert(#rare==2 and rare[1].name=="a" and rare[1].total==3 and rare[1].items.sounds.id=="a3" and not rare[1].items.tracers)
        assert(rare[2].name=="loose" and not rare[2].set)
        assert(#epic==2 and epic[1].items.skins.id=="b1" and epic[2].items.skins.id=="b2" and epic[2].name=="b")
    end)
end
