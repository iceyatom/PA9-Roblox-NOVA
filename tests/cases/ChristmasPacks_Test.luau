return function(t)
    local shared=game.ReplicatedStorage.NOVA
    local C=require(shared.InventoryCatalog)
    local Packs=require(shared.ChristmasPacks)
    local R=require(shared.CollectionRows)
    local U=require(shared.UnlockInfo)
    local tiers={"Common","Uncommon","Rare","Epic","Legendary","Cosmic"}
    t.test("Christmas packs are complete sets with the fewest at the top rarity",function()
        local counts={}
        for _,pack in Packs.list do
            counts[pack.rarity]=(counts[pack.rarity] or 0)+1
            assert(#pack.name>0 and pack.length>0 and pack.color:match("^%x%x%x%x%x%x$"),pack.key)
            for _,slot in {"skin","bullet","tracer","card"} do
                local item=C.byId[slot.."_xmas_"..pack.key]
                assert(item and item.rarity==pack.rarity and item.limited=="christmas" and item.holiday==pack.key,pack.key.." "..slot)
                assert(#item.name>0 and #item.description>20 and item.collectionId=="set:"..pack.name,item.id)
            end
            assert(type(pack.tracer)=="function" and pack.sheets.art and pack.sheets.card,pack.key)
            for name,cell in pack.cells do assert(pack.sheets[cell[1]] and #cell>=6,pack.key.." "..name) end
            for _,id in pack.sheets do assert(id:match("^rbxassetid://%d+$"),pack.key.." artwork is not uploaded") end
        end
        for i,rarity in tiers do
            assert(counts[rarity] and counts[rarity]>0,rarity)
            if i>1 then assert(counts[rarity]<=counts[tiers[i-1]],rarity) end
        end
        assert(counts.Cosmic<counts.Legendary)
    end)
    t.test("Christmas motion and light grow with rarity",function()
        local last=0
        for _,rarity in tiers do
            local least=math.huge
            for _,pack in Packs.list do
                if pack.rarity~=rarity then continue end
                local frames=pack.cells.skin[6]
                assert(frames==(rarity=="Common" and 1 or rarity=="Uncommon" and 8 or 16),pack.key)
                assert((pack.card~=nil)==(rarity~="Common") and (pack.skin~=nil)==(rarity~="Common" and rarity~="Uncommon"),pack.key)
                least=math.min(least,pack.length)
            end
            assert(least>=last,rarity.." trails");last=least
        end
    end)
    t.test("the Christmas Crate holds every Christmas item and nothing else",function()
        local crate=C.byId.crate_christmas;local seen,count={},0
        for _,reward in crate.rewards do local item=C.byId[reward.id];assert(item.limited=="christmas" and not seen[item.id]);seen[item.id]=true;count+=1 end
        assert(count==#Packs.items and count==#Packs.list*4)
        for _,item in Packs.items do assert(seen[item.id],item.id) end
        for _,row in C.crateOdds(crate).rarities do assert(math.abs(row.percent-require(shared.Christmas).rarityChances[row.rarity])<1e-6,row.rarity) end
        for _,id in {"crate_season1","crate_mystic"} do for _,reward in C.byId[id].rewards do assert(not C.byId[reward.id].limited,reward.id) end end
        local hint=U.hint(C,C.byId.skin_xmas_krampus)
        assert(hint:find("Christmas Crates (",1,true) and not hint:find("not available yet",1,true))
    end)
    t.test("events list their sets rarest first and skip empty events",function()
        local events=R.events(C,require(shared.LimitedEvents))
        assert(#events==1 and events[1].id=="christmas" and events[1].sets==#Packs.list and events[1].total==#Packs.items)
        assert(events[1].rows[1].rarity=="Cosmic" and events[1].rows[#events[1].rows].rarity=="Common")
        for _,id in events[1].featured do assert(C.byId[id].limited=="christmas") end
        assert(#R.events(C,{{id="easter",name="Easter"}})==0)
    end)
end
