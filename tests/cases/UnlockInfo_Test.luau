return function(t)
    local shared=game.ReplicatedStorage.NOVA
    local C=require(shared.InventoryCatalog)
    local U=require(shared.UnlockInfo)
    t.test("every item explains a real unlock source",function()
        local rewards={}
        for _,reward in C.byId.crate_season1.rewards do rewards[reward.id]=true end
        for _,item in C.items do
            local hint=U.hint(C,item)
            assert(#hint>0 and #hint<=170,item.id)
            if item.default then assert(hint:find("starts with"))
            elseif item.dailyExclusive then assert(hint:find("30 days"))
            elseif item.prestigePack then assert(hint:find("Progression"))
            elseif item.category~="crates" and item.category~="tokens" then
                assert((hint:find("Season 1 Crates",1,true)~=nil)==(rewards[item.id]==true),item.id)
            end
        end
        assert(U.hint(C,C.byId.skin_prestige_04)=="Reach Prestige 4, then redeem the Amethyst Axe pack in Progression.")
        assert(U.hint(C,C.byId.crate_mystic)=="Buy this crate in the Shop.")
        assert(U.hint(C,C.byId.crate_christmas)=="This crate is not available yet.")
    end)
    t.test("unlock chances follow the crate weights",function()
        local catalog={byId={
            crate_season1={rewards={{id="a",weight=1},{id="b",weight=3}}},
            crate_mystic={rewards={{id="b",weight=1},{id="c",weight=1}}}}}
        local function hint(id) return U.hint(catalog,{id=id,category="skins"}) end
        assert(hint("a"):find("(25% chance)",1,true) and not hint("a"):find("Mystic"))
        assert(hint("b"):find("(75%)",1,true) and hint("b"):find("(50%, Shop only)",1,true))
        assert(hint("c"):find("Mystic Crates (50% chance)",1,true))
        assert(hint("d")=="This item cannot be unlocked right now.")
    end)
end
