return function(t)
    local L=require(game.ServerScriptService.NOVA.PromoLedger)
    local root=game.ReplicatedStorage.NOVA
    local I=require(root.Inventory)
    local C=require(root.InventoryCatalog)
    local function admin(state,action,input,time)
        return L.manage(state,L.Owner,action,input,time or 100,"abcdef010203")
    end
    local function launch(state)
        local p=state.presets[1]
        assert(admin(state,"launch",table.clone(p)))
        return p.run.code
    end
    t.test("stream crate contains exactly eligible season cosmetics and no shop products",function()
        local pool=C.byId.crate_stream
        local ids={}
        for _,r in pool.rewards do
            local x=C.byId[r.id]
            assert(not ids[r.id] and x.rarity~="Common" and not x.tokenKind and x.category~="tokens")
            ids[r.id]=true
        end
        for _,r in C.byId.crate_season1.rewards do
            local x=C.byId[r.id]
            if x.rarity~="Common" and x.category~="tokens" then assert(ids[r.id]);ids[r.id]=nil end
        end
        assert(not next(ids))
        for _,section in require(root.ShopCatalog).sections do assert(section.crateId~=pool.id) end
        local odds=C.crateOdds(pool)
        assert(math.abs(odds.totalWeight-100)<1e-6)
        local base,remaining={},0
        for _,row in C.crateOdds(C.byId.crate_season1).rarities do
            if row.rarity~="Common" then base[row.rarity]=row.percent;remaining+=row.percent end
        end
        for _,row in odds.rarities do assert(math.abs(row.percent-base[row.rarity]*100/remaining)<1e-6) end
        local data=I.new()
        assert(I.grant(data,pool.id,5))
        assert(I.openMany(data,pool.id,"open:1",5,{0,.2,.4,.6,.99}))
        assert(I.validate(data) and not data.owned.crate_stream)
    end)
    t.test("only the owner can manage presets and launch allowlisted rewards",function()
        local s=L.new()
        assert(not L.manage(s,123,"launch",s.presets[1],100,"abcdef010203"))
        for key,bad in {amount=1.5,minutes=math.huge,limit=501,reward="crate_season1"} do
            local input=table.clone(s.presets[1]);input[key]=bad
            assert(not admin(s,"launch",input))
        end
        assert(not s.presets[1].run)
        assert(admin(s,"save",{id=0,reward="shards",amount=50,minutes=2,limit=1}))
        assert(#s.presets==2 and not s.presets[2].run)
        assert(admin(s,"launch",table.clone(s.presets[2])))
        assert(L.reserve(s,"5",s.presets[2].run.code,101))
        local data=I.new()
        local paid,receipt=L.deliver(data,s.pending["5"])
        assert(paid and receipt==nil and data.shards==50)
        assert(admin(s,"delete",{id=2}) and #s.presets==1)
    end)
    t.test("25 global reservations retire a run while keeping the next launch independent",function()
        local s=L.new()
        local code=launch(s)
        for n=1,25 do
            local uid=tostring(n)
            assert(L.reserve(s,uid,code,101))
            local grant=s.pending[uid]
            assert(grant.amount==5 and grant.reward=="crate_stream")
            assert(L.ack(s,uid,grant.number))
            assert(not L.reserve(s,uid,code,101))
        end
        assert(not L.reserve(s,"26",code,101) and not s.presets[1].run)
        local fresh=launch(s)
        assert(fresh~=code and not L.reserve(s,"30",code,102))
        assert(L.reserve(s,"1",fresh,102) and s.presets[1].run.count==1)
        assert(not L.view(s,102)[1].run.claimed)
        assert(not admin(s,"end",{id=1,code=code},103))
    end)
    t.test("pause, resume, limit, extension, exact expiry and termination preserve presets",function()
        local s=L.new()
        local input={id=1,code=launch(s),minutes=1,limit=3}
        assert(admin(s,"pause",input) and not L.reserve(s,"u",input.code,105))
        assert(admin(s,"resume",input) and L.reserve(s,"u",input.code,106))
        assert(admin(s,"limit",input) and L.view(s,107)[1].run.limit==3)
        assert(admin(s,"extend",input))
        assert(L.reserve(s,"v",input.code,1959))
        assert(not L.reserve(s,"w",input.code,1960) and not s.presets[1].run)
        assert(s.presets[1].minutes==30 and s.presets[1].limit==25)
        input.code=launch(s)
        assert(admin(s,"end",input) and not s.presets[1].run)
        assert(not L.reserve(s,"x",input.code,110))
    end)
    t.test("pending deliveries survive termination and save retries without double granting",function()
        local s=L.new()
        local code=launch(s)
        assert(L.reserve(s,"a",code,101))
        local grant=s.pending.a
        assert(admin(s,"end",{id=1,code=code},102))
        local data=I.new();data.promoThrough=nil
        data=assert(I.validate(data))
        local paid,receipt=L.deliver(data,grant)
        assert(paid and receipt.crateId=="crate_stream" and receipt.quantity==5 and receipt.owned==5)
        data=assert(I.validate(data))
        local ok,duplicate,replay=L.deliver(data,grant)
        assert(ok and replay and duplicate==nil and data.owned.crate_stream==5)
        local fresh=launch(s)
        assert(not L.reserve(s,"a",fresh,103))
        assert(L.ack(s,"a",grant.number) and L.reserve(s,"a",fresh,104))
        assert(not L.ack(s,"a",grant.number))
        local success,nextReceipt=L.deliver(data,s.pending.a)
        assert(success and nextReceipt.quantity==5 and nextReceipt.owned==10 and data.owned.crate_stream==10)
    end)
end
