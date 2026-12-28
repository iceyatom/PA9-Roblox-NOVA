-- Studio-only service fixtures: no live players or DataStores are touched.
return function(t)
    local Service=require(game.ServerScriptService.NOVA.InventoryService)
    local I=require(game.ReplicatedStorage.NOVA.Inventory)
    local function fixture(count)
        local player={UserId=4321};local r={data=I.new(),version=0,expires=math.huge,statsQueue={}}
        for i=1,count do table.insert(r.statsQueue,{key="stats/"..i,mapId="test",mapName="Test Map",outcome="win",shots=2}) end
        local service=setmetatable({records={[player]=r},publish=function() end},Service)
        return service,player,r
    end
    t.test("Tournament win and ten Season 1 crates share a replay-safe save",function()
        local service,player,r=fixture(0)
        local count=r.data.owned.crate_season1 or 0
        for _=1,2 do
            r.statsQueue={{key="cup/1/entered",tournament="entered"},{key="cup/1/won",tournament="won"}}
            service:maintain(player,r)
            assert(#r.statsQueue==0 and r.data.stats.tournamentsEntered==1 and r.data.stats.tournamentsWon==1)
            assert(r.data.owned.crate_season1==count+10 and r.data.stats.matchesPlayed==0)
        end
    end)
    t.test("visible streak includes queued wins and resets without waiting for a save",function()
        local service,player,r=fixture(2)
        assert(service:winStreak(player)==2)
        table.insert(r.statsQueue,{key="stats/3",mapId="test",mapName="Test Map",outcome="win",shots=0})
        assert(service:winStreak(player)==3 and r.data.stats.currentWinStreak==0)
        service:maintain(player,r)
        assert(service:winStreak(player)==3 and r.data.stats.currentWinStreak==3)
        table.insert(r.statsQueue,{key="stats/3",mapId="test",mapName="Test Map",outcome="win",shots=0})
        assert(service:winStreak(player)==3)
        table.insert(r.statsQueue,{key="stats/4",mapId="test",mapName="Test Map",outcome="loss",shots=0})
        assert(service:winStreak(player)==0)
        local record=service:duelRecord(player)
        assert(record.wins==3 and record.losses==1 and record.streak==0 and not record.receipts)
        assert(service:duelRecord({})==nil)
        r.statsQueue[2].outcome="draw"
        assert(service:duelRecord(player).losses==0)
        assert(service:winStreak(player)==0)
        assert(service:winStreak({})==0)
    end)
    t.test("Party results share pending and saved career stats with standard duels",function()
        local service,player,r=fixture(1)
        function player:SetAttribute(name,value) self[name]=value end
        local function party(key,outcome)
            service:recordStats(player,{key=key,party=true,mapId="partyMap",mapName="Party Map",
                outcome=outcome,shots=4,hits=3,flawless=outcome=="win"})
        end
        party("p1","win")
        party("p1","win")
        assert(player.WinStreak==2 and service:duelRecord(player).wins==2)
        service:maintain(player,r)
        local stats=r.data.stats
        assert(stats.matchesPlayed==2 and stats.currentWinStreak==2 and stats.longestWinStreak==2)
        assert(stats.shotsFired==6 and stats.shotsHit==3 and stats.flawlessWins==1)
        assert(stats.maps.partyMap.wins==1 and #r.data.quests.partyReceipts==1)
        party("p2","draw")
        assert(player.WinStreak==0)
        party("p3","win")
        assert(player.WinStreak==1)
        party("p4","loss")
        assert(player.WinStreak==0)
        service:remove(player)
        stats=r.data.stats
        assert(stats.matchesPlayed==5 and stats.draws==1 and stats.losses==1)
        assert(stats.currentWinStreak==0 and stats.longestWinStreak==2 and #r.statsQueue==0)
    end)
    t.test("stats queue drains bounded batches and removal saves the remaining events",function()
        local service,player,r=fixture(150)
        service:maintain(player,r);assert(r.data.stats.matchesPlayed==64 and #r.statsQueue==86)
        service:maintain(player,r);assert(r.data.stats.matchesPlayed==128 and #r.statsQueue==22)
        service:remove(player);assert(r.data.stats.matchesPlayed==150 and r.data.stats.shotsFired==300 and #r.statsQueue==0)
        assert(not service.records[player])
    end)
    t.test("stats events survive an ambiguous candidate without merging into it twice",function()
        local service,player,r=fixture(1)
        r.pending=I.validate(r.data);service:mergeStats(r,r.pending)
        -- Simulate a save whose candidate committed but was not acknowledged.
        local committed=I.validate(r.pending)
        table.insert(r.statsQueue,{key="stats/2",mapId="test",mapName="Test Map",outcome="loss",shots=3})
        assert(committed.stats.matchesPlayed==1 and r.pending.stats.matchesPlayed==1)
        service:maintain(player,r)
        assert(r.data.stats.matchesPlayed==2 and r.data.stats.shotsFired==5 and #r.statsQueue==0)
        assert(r.data.stats.currentWinStreak==0 and r.data.stats.longestWinStreak==1)
    end)
    t.test("crate transactions merge queued match stats into the same committed profile",function()
        local service,player,r=fixture(1);I.grant(r.data,"crate_season1",1)
        local ok=service:mutate(player,function(data) return I.open(data,"crate_season1","open:1",0) end)
        assert(ok and r.data.stats.matchesPlayed==1 and r.data.stats.cratesOpened==1 and #r.statsQueue==0)
    end)
end
