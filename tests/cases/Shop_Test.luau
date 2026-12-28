return function(t)
    local shared=game.ReplicatedStorage.NOVA
    local I=require(shared.Inventory)
    local Shop=require(shared.ShopCatalog)
    local Rewards=require(shared.XPRewards)
    t.test("restricted opens use only earned crates including batch and alias requests",function()
        for _,offer in {"crates_5","mystic_5","christmas_5"} do
            local d=I.new()
            local id=Shop.sectionById[Shop.byId[offer].section].crateId
            assert(I.purchase(d,offer,"purchase"))
            assert(I.grant(d,id,3))
            d=assert(I.validate(d))
            assert(not I.openMany(d,id,"open:1",5,table.create(5,.2),false))
            assert(d.openSequence==0 and d.owned[id]==8 and d.paidCrates[id]==5)
            assert(I.openMany(d,id,"open:1",3,table.create(3,.2),false))
            assert(not I.open(d,id,"open:4",.2,nil))
            if id==Shop.CrateId then assert(not I.open(d,"crate_dev","open:4",.2,false)) end
            assert(I.open(d,id,"open:4",.2,true))
            assert(d.owned[id]==4 and d.paidCrates[id]==4)
            d.paidCrates[id]=5
            assert(not I.validate(d))
        end
    end)
    t.test("mixed legacy balances are held, fresh free rewards stay available",function()
        local d=I.new()
        d.paidCrates=nil;d.owned.crate_season1=6
        assert(I.availableCrates(assert(I.validate(d)),Shop.CrateId,false)==6)
        d.purchases.unknown=true;d.purchaseOrder={"unknown"}
        d=assert(I.validate(d))
        assert(I.availableCrates(d,Shop.CrateId,false)==0)
        assert(I.grant(d,Shop.CrateId,1))
        assert(I.availableCrates(d,Shop.CrateId,false)==1)
    end)
    t.test("Christmas trade transfers the paid part without duplicating it",function()
        local d=I.new()
        assert(I.purchase(d,"crates_5","c"))
        assert(I.grant(d,Shop.CrateId,5))
        assert(I.exchangeChristmas(d,"christmas_5"))
        assert(not d.paidCrates[Shop.CrateId] and d.paidCrates.crate_christmas==3)
        assert(I.validate(d))
    end)
    t.test("Christmas exchanges charge only the listed Season 1 cost",function()
        local target=Shop.sectionById.christmas.crateId
        for _,n in {1,5,10} do
            local data=I.new()
            data.owned[Shop.CrateId]=2*n
            data.favorites[Shop.CrateId]=true
            data.owned[target]=3
            local ok,receipt=I.exchangeChristmas(data,"christmas_"..n)
            assert(ok and receipt.exchange and receipt.owned==3+n and data.owned[target]==3+n)
            assert(not data.owned[Shop.CrateId] and not data.favorites[Shop.CrateId])
            assert(not I.exchangeChristmas(data,"christmas_"..n))
            assert(data.owned[target]==3+n)
        end
        local data=I.new()
        data.owned[Shop.CrateId]=19
        for _,id in {"christmas_10","crates_1","christmas_2",5} do
            assert(not I.exchangeChristmas(data,id))
        end
        data.owned[target]=1000000
        assert(not I.exchangeChristmas(data,"christmas_1"))
        assert(data.owned[Shop.CrateId]==19 and data.owned[target]==1000000)
    end)
    local now=1800000000
    local function price(id) local p=Shop.byId[id];return p.price,p.listPrice end
    t.test("shop offers use the configured prices and markdowns",function()
        local expected={shards_200={49},shards_425={99},shards_900={199},shards_1900={399},shards_4000={799},shards_8500={1599},
            christmas_1={29},christmas_5={116,145},christmas_10={232,290},
            mystic_1={119},mystic_5={476,595},mystic_10={952,1190},xp_15={99},xp_30={159,198},xp_60={316,396},
            crate2x_15={149},crate2x_30={238,298},crate2x_60={476,596},
            crates_1={19},crates_5={76,95},crates_10={152,190},crates_50={760,950},crates_100={1241,1900}}
        local count=0
        for id,row in expected do
            local sale,list=price(id);count+=1
            assert(sale==row[1] and list==row[2],id)
        end
        assert(count==#Shop.products)
        assert(Shop.savings(Shop.byId.xp_15)==0 and Shop.savings(Shop.byId.xp_30)==20 and Shop.savings(Shop.byId.xp_60)==20
            and Shop.savings(Shop.byId.crates_5)==20 and Shop.savings(Shop.byId.crates_10)==20
            and Shop.savings(Shop.byId.crates_50)==20 and Shop.savings(Shop.byId.crates_100)==35)
        for _,product in Shop.products do
            assert((product.minutes and 1 or 0)+(product.quantity and 1 or 0)+(product.shards and 1 or 0)==1 and Shop.sectionById[product.section])
            if product.quantity and product.listPrice then
                assert(product.listPrice==price(product.section.."_1")*product.quantity)
            end
        end
        assert(Shop.commas(1960)=="1,960" and Shop.commas(99)=="99" and Shop.clock(905)=="15:05" and Shop.clock(3725)=="1:02:05")
    end)
    t.test("live developer product IDs map to the correct delivery and are idempotent",function()
        local expected={christmas_1=3745671904,christmas_5=3745671932,christmas_10=3745671958,
            mystic_1=3743853901,mystic_5=3743853960,mystic_10=3743854005,xp_15=3730608242,xp_30=3730608283,xp_60=3730608303,crate2x_15=3730608412,crate2x_30=3730608516,crate2x_60=3730608550,crates_1=3730605879,crates_5=3730607863,crates_10=3730607934,crates_50=3730607984,crates_100=3730608105}
        for id,productId in expected do
            local product=Shop.byProductId[productId]
            assert(product and product.id==id and Shop.byId[id]==product)
            local data=I.new()
            local ok,receipt=I.purchase(data,product.id,"test:"..productId,now)
            assert(ok)
            if product.quantity then assert(data.owned[Shop.sectionById[product.section].crateId]==product.quantity)
            else assert(data.boosts[product.section]==now+product.minutes*60) end
            local before=product.quantity and data.owned[Shop.sectionById[product.section].crateId] or data.boosts[product.section]
            local replay,_,cached=I.purchase(data,product.id,"test:"..productId,now)
            assert(replay and cached)
            assert((product.quantity and data.owned[Shop.sectionById[product.section].crateId] or data.boosts[product.section])==before)
        end
        for _,product in Shop.products do assert(product.shards or expected[product.id]==product.productId) end
    end)
    t.test("Shard packs credit the full amount once, including after reload",function()
        local rate=0
        for index,p in Shop.sectionById.shards.products do
            assert(p.shards==({200,425,900,1900,4000,8500})[index] and p.shards/p.price>rate)
            assert(p.productId==({3746550890,3746550936,3746550961,3746551011,3746551029,3746551050})[index] and Shop.byProductId[p.productId]==p)
            rate=p.shards/p.price
            assert(p.icon:match("^rbxassetid://%d+$"))
            local data=I.new()
            data.shards=Shop.ShardLimit-p.shards+1
            assert(not I.purchase(data,p.id,"receipt") and not data.purchases.receipt)
            data.shards=25
            local ok,r=I.purchase(data,p.id,"receipt")
            assert(ok and r.shards==p.shards and r.balance==25+p.shards)
            data=assert(I.validate(data))
            local success,_,cached=I.purchase(data,p.id,"receipt")
            assert(success and cached and data.shards==r.balance)
        end
    end)
    t.test("Shard exchanges grant stored tokens, reject tampering and ignore duplicate confirmations",function()
        local data=I.new()
        data.shardSequence=nil
        data=assert(I.validate(data))
        assert(data.shardSequence==0)
        for i,offer in Shop.redemptions do
            assert(offer.shardCost==({500,800,1550,750,1200,2350,2500})[i])
            data.shards=offer.shardCost-1
            assert(not I.spendShards(data,offer.id,i) and not data.owned[offer.id])
            data.shards=offer.shardCost*2
            assert(not I.spendShards(data,"shards_200",i) and not I.spendShards(data,offer.id,i+1))
            assert(I.spendShards(data,offer.id,i))
            data=assert(I.validate(data))
            assert(not I.spendShards(data,offer.id,i) and data.shards==offer.shardCost and data.owned[offer.id]==1)
            assert(data.boosts.xp==0 and data.boosts.crate==0)
        end
        assert(I.useToken(data,"token_crate_30",now,true) and data.boosts.crate==now+1800)
        data.owned[Shop.KeyId]=1000000
        assert(not I.spendShards(data,Shop.KeyId,8) and data.shards==2500)
    end)
    t.test("Collection keys require a started set and grant only the selected missing piece",function()
        local catalog=require(shared.InventoryCatalog)
        local data=I.new()
        data.owned[Shop.KeyId]=2
        local target
        for _,row in catalog.byId[Shop.CrateId].rewards do
            local item=catalog.byId[row.id]
            if item.collectionId and #catalog.setItems(item)>1 then target=item;break end
        end
        assert(target and not I.unlockPiece(data,target.id))
        for _,item in catalog.setItems(target) do
            if item~=target then data.owned[item.id]=1;break end
        end
        for _,item in catalog.items do
            if item.default or item.prestigePack or item.dailyExclusive or item.collectionId~=target.collectionId then
                assert(not I.unlockPiece(data,item.id))
            end
        end
        assert(data.owned[Shop.KeyId]==2 and I.unlockPiece(data,target.id))
        data=assert(I.validate(data))
        assert(data.owned[target.id]==1 and not I.unlockPiece(data,target.id) and data.owned[Shop.KeyId]==1)
        data.owned[target.id]=nil
        data.owned[Shop.KeyId]=nil
        assert(not I.unlockPiece(data,target.id) and not data.owned[target.id])
    end)
    t.test("Mystic uses the Season 1 high tiers and shared opening receipts",function()
        local catalog=require(shared.InventoryCatalog)
        local id="crate_mystic"
        local crate=catalog.byId[id]
        local expected={}
        for _,r in catalog.byId.crate_season1.rewards do
            local rarity=catalog.byId[r.id].rarity
            if rarity=="Legendary" or rarity=="Cosmic" then expected[r.id]=true end
        end
        for _,r in crate.rewards do assert(expected[r.id]);expected[r.id]=nil end
        assert(next(expected)==nil)
        local rows=catalog.crateOdds(crate).rarities
        assert(#rows==2 and rows[1].rarity=="Legendary" and math.abs(rows[1].percent-75)<1e-6)
        assert(rows[2].rarity=="Cosmic" and math.abs(rows[2].percent-25)<1e-6)
        local data=I.new()
        assert(I.purchase(data,"mystic_10","m10",now))
        data=assert(I.validate(data))
        assert(not data.owned.crate_season1 and data.owned[id]==10)
        local ok,one=I.open(data,id,"open:1",0,true)
        assert(ok and one.crateId==id and one.itemId==catalog.roll(crate,0))
        for _,count in {3,5} do
            local key="open:"..(data.openSequence+1)
            local rolls=table.create(count,.99)
            local success,batch=I.openMany(data,id,key,count,rolls,true)
            assert(success and #batch==count)
            for _,r in batch do assert(r.crateId==id and r.itemId==catalog.roll(crate,.99)) end
            local _,_,cached=I.openMany(data,id,key,count,rolls,true)
            assert(cached)
        end
        assert(data.owned[id]==1 and data.stats.cratesOpened==9 and I.validate(data))
    end)
    t.test("Christmas shop crates grant the right crate, open and have a drawable reel",function()
        local catalog=require(shared.InventoryCatalog)
        local id="crate_christmas"
        local crate=catalog.byId[id]
        assert(crate.category=="crates" and crate.image:find("^rbxassetid://%d+$") and #crate.rewards>0)
        assert(math.abs(catalog.crateOdds(crate).totalWeight-100)<1e-6)
        assert(Shop.sectionById.christmas.crateId==id and not crate.unreleased)
        local data=I.new()
        assert(not I.open(data,id,"open:1",0))
        assert(I.purchase(data,"christmas_10","christmas:ten",now))
        data=assert(I.validate(data))
        local ok,one=I.open(data,id,"open:1",.5,true)
        assert(ok and one.crateId==id and one.itemId==catalog.roll(crate,.5))
        local success,batch=I.openMany(data,id,"open:2",3,{0,.5,.99},true)
        assert(success and #batch==3 and data.owned[id]==6 and not data.owned.crate_season1)
        assert(I.validate(data))
    end)
    t.test("token purchases start now, stack remaining time and replay without regranting",function()
        local data=I.new()
        assert(not I.boostActive(data,"xp",now))
        local ok,receipt=I.purchase(data,"xp_15","r1",now)
        assert(ok and receipt.boost=="xp" and receipt.expires==now+900 and data.boosts.xp==now+900)
        assert(I.boostActive(data,"xp",now+899) and not I.boostActive(data,"xp",now+900) and not I.boostActive(data,"crate",now))
        local again,none,replay=I.purchase(data,"xp_15","r1",now+10)
        assert(again and none==nil and replay and data.boosts.xp==now+900)
        assert(I.purchase(data,"xp_60","r2",now+300));assert(data.boosts.xp==now+900+3600)
        -- An expired token restarts from the purchase time instead of extending the past.
        assert(I.purchase(data,"crate2x_30","r3",now));assert(I.purchase(data,"crate2x_15","r4",now+5000))
        assert(data.boosts.crate==now+5000+900)
    end)
    t.test("crate bundles add their exact quantity and survive a profile round trip",function()
        local data=I.new()
        for index,id in {"crates_1","crates_5","crates_10","crates_50","crates_100"} do
            local ok,receipt=I.purchase(data,id,"c"..index,now);assert(ok and receipt.quantity==Shop.byId[id].quantity)
        end
        assert(data.owned.crate_season1==166)
        assert(I.purchase(data,"xp_30","x",os.time()))
        local saved=assert(I.validate(data))
        assert(saved.owned.crate_season1==166 and saved.boosts.xp==data.boosts.xp and saved.purchases.c3 and #saved.purchaseOrder==6)
        local ok,_,replay=I.purchase(saved,"crates_100","c5",now);assert(ok and replay and saved.owned.crate_season1==166)
    end)
    t.test("invalid purchases change nothing and the receipt ledger is bounded",function()
        local data=I.new()
        assert(not I.purchase(data,"crates_2","a",now) and not I.purchase(data,"xp_15","",now)
            and not I.purchase(data,"xp_15",5,now) and not I.purchase(data,"xp_15",string.rep("x",129),now))
        assert(not next(data.purchases) and data.boosts.xp==0 and not data.owned.crate_season1)
        data.owned.crate_season1=2999950
        assert(not I.purchase(data,"crates_100","full",now) and data.owned.crate_season1==2999950)
        data.owned.crate_season1=nil
        for index=1,Shop.LedgerLimit+5 do assert(I.purchase(data,"crates_1","p"..index,now)) end
        assert(#data.purchaseOrder==Shop.LedgerLimit and not data.purchases.p5 and data.purchases.p6 and data.owned.crate_season1==Shop.LedgerLimit+5)
        for _,bad in {{boosts={xp=-1}},{boosts={xp=.5}},{boosts="x"},{purchases={a=true},purchaseOrder={}},{purchases={},purchaseOrder={"a"}}} do
            local raw=I.new();for key,value in bad do raw[key]=value end
            assert(not I.validate(raw))
        end
    end)
    t.test("an active Double Crates token doubles a crate won from a match",function()
        local expires=os.time()+86400
        local data=I.new()
        local ok,receipt=I.matchReward(data,"plain",expires,"win",0,now)
        assert(ok and receipt.awarded and receipt.crates==nil and data.owned.crate_season1==1)
        assert(I.purchase(data,"crate2x_15","boost",now))
        ok,receipt=I.matchReward(data,"double",expires,"win",0,now+60)
        assert(ok and receipt.awarded and receipt.crates==2 and data.owned.crate_season1==3)
        assert(data.paidCrates.crate_season1==1)
        local _,replayed,replay=I.matchReward(data,"double",expires,"win",0,now+60)
        assert(replay and replayed.crates==2 and data.owned.crate_season1==3)
        -- Misses and losses stay crate-free, and an expired token pays one crate.
        ok,receipt=I.matchReward(data,"miss",expires,"win",.99,now+60);assert(ok and not receipt.awarded and receipt.crates==nil)
        data.crateChance=100
        ok,receipt=I.matchReward(data,"late",expires,"win",.5,now+900);assert(ok and receipt.awarded and receipt.crates==nil and data.owned.crate_season1==4)
        local saved=assert(I.validate(data));assert(saved.dropReceipts.double.crates==2)
        saved.dropReceipts.miss.crates=2;assert(not I.validate(saved))
    end)
    t.test("a Double XP token adds one itemized row equal to the duel's XP",function()
        local function total(items) local sum=0;for _,item in items do sum+=item.amount end;return sum end
        assert(total(Rewards.items(true))==300 and total(Rewards.items(false))==100)
        local win=Rewards.items(true,true)
        assert(total(win)==600 and #win==3 and win[3].label=="Double XP token" and win[3].amount==300)
        assert(total(Rewards.items(false,true))==200)
    end)
end
