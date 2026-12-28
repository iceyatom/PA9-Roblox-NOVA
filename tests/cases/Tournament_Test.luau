return function(t)
    local Lobbies=require(game.ServerScriptService.NOVA.Lobbies)
    local shared=game.ReplicatedStorage.NOVA
    local Stats=require(shared.Stats)
    local map=require(shared.Map1).arena
    local cfg=require(shared.Config)
    local function make(count)
        local host=Lobbies.new(map,cfg)
        local people={}
        local events={}
        host.tournamentEvent=function(p,id,event)
            events[p]=events[p] or Stats.new()
            assert(Stats.record(events[p],{key=id..event,tournament=event}))
        end
        for i=1,count do
            people[i]={UserId=i,DisplayName="Player "..i}
            assert(host:joinTournament(people[i]))
        end
        return host,people,events
    end
    local function finish(room,winner)
        local sim=room.sim
        if sim.phase=="Countdown" then sim:step(cfg.Countdown) end
        assert(sim.phase=="Playing")
        sim:finish(winner,"Elimination")
        sim:finish(winner,"Elimination")
    end
    t.test("Tournament waits for four real players and releases unfilled seats",function()
        local host,p,events=make(3)
        local r=host.membership[p[1]].room
        assert(not r.bracket.started and #r.bracket.names==3 and not next(events))
        assert(not host:joinTournament(p[1]) and not host:joinTournament({bot=true}))
        assert(not host:intent(p[1],r.id,0,"bot","beginner"))
        host:remove(p[2])
        assert(#r.bracket.names==2 and r.bracket.names[2]==p[3].DisplayName)
        host:remove(p[1]);host:remove(p[3])
        assert(not host.openCup and not next(host.rooms) and not next(events))
    end)
    t.test("Independent semifinals, draws, best of three and exactly one champion",function()
        local host,p,events=make(5)
        local a,b=host.membership[p[1]].room,host.membership[p[4]].room
        assert(a~=b and a.cup==b.cup and host.openCup~=a.cup and not events[p[5]])
        finish(a,1);finish(b,0)
        assert(not host:intent(p[1],a.id,1,"rematch"))
        host:step(cfg.TournamentIntermission)
        finish(a,1);finish(b,1)
        host:step(cfg.TournamentIntermission)
        local waitRoom=host.membership[p[1]].room
        assert(not host.membership[p[2]] and waitRoom.sim.phase=="Waiting" and waitRoom.bracket.scores[2][1]==1)
        finish(b,2);host:step(cfg.TournamentIntermission)
        finish(b,2);host:step(cfg.TournamentIntermission)
        local final=host.membership[p[1]].room
        assert(final.index==3 and final.sim.seats[2]==p[4] and not host.membership[p[3]])
        for _,winner in {1,2,2} do finish(final,winner);host:step(cfg.TournamentIntermission) end
        assert(not host.membership[p[1]] and not host.membership[p[4]])
        for i=1,4 do
            assert(events[p[i]].tournamentsEntered==1 and events[p[i]].tournamentsWon==(i==4 and 1 or 0))
        end
        host:remove(p[5]);assert(not next(host.rooms))
    end)
    t.test("Veteran replaces active players and waiting finalists with no score reset",function()
        local host,p,events=make(4)
        local a,b=host.membership[p[1]].room,host.membership[p[3]].room
        finish(a,1);finish(b,1);host:step(cfg.TournamentIntermission)
        a.sim:step(cfg.Countdown)
        a.sim.bodies[2].hp=3
        host:remove(p[2])
        assert(a.sim.seats[2].level=="veteran" and a.sim.bodies[2].hp==3 and a.sim.session.wins[1]==1)
        finish(a,1);finish(b,2);host:step(cfg.TournamentIntermission)
        host:remove(p[1])
        finish(b,1);host:step(cfg.TournamentIntermission)
        local final=host.membership[p[3]].room
        assert(final.sim.seats[1].level=="veteran" and final.sim.botDuel)
        finish(final,1);host:step(cfg.TournamentIntermission)
        finish(final,1);host:step(cfg.TournamentIntermission)
        for _,stats in events do assert(stats.tournamentsWon==0) end
        assert(not next(host.rooms))
    end)
    t.test("Abandoned brackets stop when the last human is eliminated",function()
        local host,p=make(4)
        local a=host.membership[p[1]].room
        host:remove(p[2]);host:remove(p[3]);host:remove(p[4])
        finish(a,2);host:step(cfg.TournamentIntermission)
        finish(a,2);host:step(cfg.TournamentIntermission)
        assert(not next(host.rooms) and not next(host.membership))
    end)
    t.test("Tournament events migrate and replay independently of duel stats",function()
        local old=Stats.new()
        old.tournamentsEntered=nil;old.tournamentsWon=nil
        local stats=assert(Stats.validate(old))
        for _,kind in {"entered","won","entered","won"} do assert(Stats.record(stats,{key=kind,tournament=kind})) end
        assert(stats.tournamentsEntered==1 and stats.tournamentsWon==1 and stats.matchesPlayed==0 and Stats.validate(stats))
    end)
end
