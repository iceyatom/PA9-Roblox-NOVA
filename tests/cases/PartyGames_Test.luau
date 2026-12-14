return function(t)
    local F=require(script.Parent.Parent.Fixture)
    local shared=game.ReplicatedStorage.NOVA
    local Modes=require(shared.PartyModes)
    local Config=require(shared.Config)
    local Maps=require(shared.Map1)
    local Lobbies=require(game.ServerScriptService.NOVA.Lobbies)
    local function make()
        return Lobbies.new(Maps.arena,Config,function() return Maps.arena end)
    end

    t.test("party queues and disconnected survivors only pair with their own mode",function()
        local lobbies=make()
        local a=lobbies:join(1,true).room
        local b=lobbies:join(2).room
        assert(a~=b and not a.sim.modifier)
        assert(lobbies:join(3,true).room==a)
        assert(a.sim.phase=="Selecting" and a.sim.modifier)
        lobbies:remove(3)
        assert(a.sim.phase=="Waiting" and not a.sim.modifier and a.sim.cfg.Speed==Config.Speed)
        assert(lobbies:join(4).room==b and not b.sim.modifier)
        lobbies:join(5,true)
        lobbies:join(6,true)
        lobbies:remove(5)
        assert(lobbies.membership[6].room==a and a.sim.phase=="Selecting")
        assert(b.sim.cfg.Health==Config.Health and b.sim.cfg.BulletSpeed==Config.BulletSpeed)
    end)

    t.test("party bot warmup is interrupted only by a party rival",function()
        local lobbies=make()
        local room=lobbies:join(1,true).room
        assert(lobbies:intent(1,room.id,0,"bot",require(shared.Bots).order[1]))
        assert(room.sim.botDuel and room.sim.modifier)
        assert(lobbies:join(2).room~=room and room.sim.botDuel)
        assert(lobbies:join(3,true).room==room and not room.sim.botDuel)
        assert(room.sim.phase=="Selecting" and room.sim.modifier and room.sim.session.played==0)
        local solo=lobbies:joinPrivate(4).room
        assert(solo.sim:setBot(1,require(shared.Bots).order[1]) and not solo.sim.modifier)
    end)

    t.test("party rematches roll a different rule from base values before countdown",function()
        local lobbies=make()
        local sim=lobbies:join(1,true).room.sim
        lobbies:join(2,true)
        for n=1,6 do
            local index=sim.modifier
            local expected=Modes.config(Config,index)
            assert(sim.phase=="Selecting" and sim.round==n and sim.count==Config.MapRollDuration)
            assert(sim.cfg.Speed==expected.Speed and sim.cfg.BulletSpeed==expected.BulletSpeed)
            assert(sim.bodies[1].hp==expected.Health and sim.bodies[2].hp==expected.Health)
            assert(not sim:intent(1,n,"modifier",1))
            sim:step(Config.MapRollDuration)
            assert(sim.phase=="Countdown")
            sim:step(Config.Countdown)
            sim:finish(1,"Elimination")
            assert(sim:intent(1,n,"rematch") and sim:intent(2,n,"rematch"))
            assert(sim.modifier~=index)
        end
    end)

    t.test("each modifier affects only its specified physics and health",function()
        assert(#Modes.list==5)
        for i,values in {{1,1,1},{Config.Health,1,1},{Config.Health,1,.7},{Config.Health,1,1},{Config.Health,2,2}} do
            local sim=F.duel()
            sim.cfg=Modes.config(Config,i)
            sim:reset("Playing")
            assert(sim.bodies[1].hp==values[1] and sim.bodies[2].hp==values[1])
            local x=sim.bodies[1].x
            assert(sim:intent(1,sim.round,"move",1))
            sim:step(Config.Step)
            F.near(sim.bodies[1].x-x,Config.Speed*Config.Step*values[2])
            assert(sim:intent(1,sim.round,"move",0))
            assert(sim:intent(1,sim.round,"fire",1))
            F.near(sim.bullets[1].vx,Config.BulletSpeed*values[3])
            F.advance(sim,90)
            assert(sim.bodies[2].hp==values[1]-1)
            assert(i==1 and sim.winner==1 or i~=1 and sim.phase=="Playing")
        end
    end)

    local Combat=require(game.ServerScriptService.NOVA.Combat)
    local function shot(index)
        local sim=F.duel()
        sim.cfg=Modes.config(Config,index)
        assert(sim:intent(1,sim.round,"fire",1))
        return sim,sim.bullets[1]
    end

    t.test("triple shot uses one rate-limited input and three distinct paths",function()
        local sim,center=shot(4)
        local left,right=sim.bullets[2],sim.bullets[3]
        assert(#sim.bullets==3 and left.id~=right.id and left.id~=center.id)
        assert(center.vy==0 and left.vy>0 and right.vy<0)
        F.near(left.vy,-right.vy)
        F.near(left.vx^2+left.vy^2,Config.BulletSpeed^2)
        assert(not sim:intent(1,sim.round,"fire",2))
        assert(#sim.bullets==3 and sim.bodies[1].acceptedShots==1)
    end)

    t.test("big bullets hit a near miss with their enlarged radius",function()
        local sim=shot(3)
        F.near(sim.cfg.BulletRadius,3*Config.BulletRadius)
        sim.bodies[2].y-=.75
        Combat.step(sim,1.3)
        assert(sim.bodies[2].hp==9)
    end)

    t.test("ricochet reflects three times and expires on the fourth impact",function()
        local sim,b=shot(2)
        sim.bodies[2].y=2
        for i=1,3 do
            Combat.step(sim,1.2)
            assert(#sim.bullets==1 and b.bounces==3-i and b.vx*(-1)^i>0)
        end
        Combat.step(sim,1.6)
        assert(#sim.bullets==0 and sim.bodies[1].hp==10)
    end)

    t.test("ricochet can hit after reflecting off a shot shield within one tick",function()
        local sim,b=shot(2)
        sim.map.shot={{x=6,x2=7,y=10,y2=12}}
        sim.bodies[2].x=1
        Combat.step(sim,.5)
        assert(b.vx<0 and b.bounces==2 and sim.bodies[2].hp==9)
    end)

    t.test("a corner reverses both axes and consumes one bounce",function()
        local sim,b=shot(2)
        b.x,b.y,b.vx,b.vy=2,2,-4,-4
        Combat.step(sim,.6)
        assert(b.vx==4 and b.vy==4 and b.bounces==2)
    end)
end
