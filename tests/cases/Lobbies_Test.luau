return function(t)
    local Lobbies=require(game.ServerScriptService.NOVA.Lobbies)
    local map=require(game.ReplicatedStorage.NOVA.Map1).arena
    local cfg=require(game.ReplicatedStorage.NOVA.Config)
    local function make() return Lobbies.new(map,cfg) end
    local function size(items) local n=0 for _ in items do n+=1 end return n end
    t.test("Beginner tutorial plays the intro privately and returns after one result",function()
        for winner=0,2 do
            local service=Lobbies.new(map,cfg,function() return map end)
            local returned
            service.sessionEnded=function(p) returned=p end
            local entry=service:joinTutorial(1)
            local sim=entry.room.sim
            assert(sim.phase=="Selecting" and sim.tutorial and sim.seats[2].level=="beginner")
            assert(not service:joinTutorial(1) and service:join(2).room~=entry.room)
            service:step(cfg.MapRollDuration)
            assert(sim.phase=="Countdown" and sim.count==cfg.TutorialCountdown)
            service:step(cfg.TutorialCountdown)
            assert(sim.phase=="Playing")
            sim:finish(winner,"Elimination")
            assert(sim.session.complete and not returned)
            assert(not service:intent(1,entry.room.id,sim.round,"rematch"))
            assert(not service:intent(1,entry.room.id,sim.round,"bot","veteran"))
            service:step(cfg.TutorialReturnDelay)
            assert(returned==1 and not service.membership[1] and not service.rooms[entry.room.id])
        end
    end)
    t.test("seven players form three duels and one waiting lobby",function()
        local service=make()
        for i=1,7 do service:join(i) end
        assert(size(service.rooms)==4)
        for i=1,6,2 do
            local a,b=service.membership[i],service.membership[i+1]
            assert(a.room==b.room and a.seat~=b.seat and a.room.sim.phase=="Countdown")
        end
        assert(service.membership[7].room.sim.phase=="Waiting")
        assert(service:join(7)==service.membership[7] and size(service.rooms)==4)
    end)
    t.test("foreign lobby packets and stale rematch rounds are rejected",function()
        local service=make()
        for i=1,4 do service:join(i) end
        service:step(3)
        local a,b=service.membership[1].room,service.membership[3].room
        assert(not service:intent(1,b.id,1,"fire",1))
        assert(#a.sim.bullets==0 and #b.sim.bullets==0)
        assert(service:intent(1,a.id,1,"fire",1))
        assert(#a.sim.bullets==1 and #b.sim.bullets==0)
        a.sim:finish(1,"Elimination")
        service:intent(1,a.id,1,"rematch")
        assert(a.sim.phase=="Results" and b.sim.phase=="Playing")
        service:intent(2,a.id,1,"rematch")
        assert(a.sim.round==2 and b.sim.round==1)
        assert(not service:intent(1,a.id,1,"fire",2))
    end)
    t.test("waiting survivors merge and old lobby requests cannot follow them",function()
        local service=make()
        for i=1,3 do service:join(i) end
        local old=service.membership[3].room.id
        service:remove(2)
        assert(size(service.rooms)==1)
        local room=service.membership[1].room
        assert(service.membership[3].room==room and room.sim.phase=="Countdown")
        assert(not service:intent(3,old,1,"jump"))
        service:remove(1); service:remove(3)
        assert(not next(service.rooms) and not next(service.membership))
    end)
    t.test("disconnect, return to lobby and tuning stay isolated",function()
        local service=make()
        for i=1,5 do service:join(i) end
        service:step(3)
        local a,b=service.membership[1].room,service.membership[3].room
        a.sim.cfg.Speed=15
        assert(b.sim.cfg.Speed==cfg.Speed)
        service:remove(2)
        assert(a.sim.phase=="Results" and a.sim.winner==1 and b.sim.phase=="Playing")
        service:intent(1,a.id,a.sim.round,"rematch")
        assert(service.membership[1].room==service.membership[5].room)
        assert(service.membership[1].room.sim.phase=="Countdown" and b.sim.phase=="Playing")
    end)
    t.test("both direct-duel modes keep the same opponents for eleven matches",function()
        for _,party in {false,true} do
            local service=make()
            assert(service:joinSideDuel(1,2,party))
            local room=service.membership[1].room
            local sim=room.sim
            assert(room.private and room.sideDuel and sim.party==party)
            assert(service:join(3,party).room~=room)
            for game=1,11 do
                service:step(sim.cfg.Countdown)
                assert(sim.phase=="Playing" and sim.seats[1]==1 and sim.seats[2]==2)
                assert(sim:sessionView(0).game==game and sim.cfg.SessionMatchLimit==11)
                sim:finish(1,"Elimination")
                assert(sim.session.wins[1]==game and sim.session.played==game)
                if game<11 then
                    local modifier=sim.modifier
                    assert(service:intent(1,room.id,sim.round,"rematch") and sim.phase=="Results")
                    assert(service:intent(2,room.id,sim.round,"rematch") and sim.phase=="Countdown")
                    if party then assert(modifier and sim.modifier~=modifier) end
                end
            end
            assert(sim.session.complete and not service:intent(1,room.id,sim.round,"rematch"))
            local returned={}
            service.sessionEnded=function(player,sideDuel,mode)
                assert(sideDuel and mode==party)
                returned[player]=true
            end
            service:step(sim.cfg.SessionReturnDelay)
            assert(returned[1] and returned[2] and not service.rooms[room.id])
        end
    end)
    t.test("a disconnected direct-duel rival cannot be replaced in the private room",function()
        local service=make()
        assert(service:joinSideDuel(1,2,true))
        local room=service.membership[1].room
        service:step(room.sim.cfg.Countdown)
        service:remove(2)
        assert(room.sim.reason=="Disconnect" and room.sim.winner==1)
        assert(not service:intent(1,room.id,room.sim.round,"bot","beginner"))
        service.sessionEnded=function(player,sideDuel,party)
            assert(player==1 and sideDuel and party)
            service:join(player,party)
        end
        assert(service:intent(1,room.id,room.sim.round,"rematch"))
        assert(not service.rooms[room.id])
        local queued=service.membership[1].room
        assert(not queued.private and queued.sim.party and queued.sim.phase=="Waiting")
    end)
end
