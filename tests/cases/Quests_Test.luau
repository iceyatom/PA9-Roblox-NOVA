return function(t)
    local shared=game.ReplicatedStorage.NOVA
    local Q=require(shared.Quests)
    local S=require(shared.Stats)
    local I=require(shared.Inventory)
    local day=20000
    local now=day*Q.DaySeconds+3600
    local function event(key,outcome,extra)
        local e={key=key,outcome=outcome,mapId="SplitCircuit",mapName="Split Circuit",shots=10,hits=5,time=now}
        for name,value in extra or {} do e[name]=value end
        return e
    end
    -- Deal a known hand so cases do not depend on the day's rotation.
    local function hand(daily,weekly)
        local state=Q.new();Q.roll(state,now)
        state.daily.list={};state.weekly.list={}
        for _,id in daily or {} do table.insert(state.daily.list,{id=id,progress=0,claimed=false}) end
        for _,id in weekly or {} do table.insert(state.weekly.list,{id=id,progress=0,claimed=false}) end
        return state
    end
    local function row(list,title) for _,entry in list do if entry.title==title then return entry end end end
    t.test("Streak Breaker saves qualifying wins and makes its reward claimable",function()
        local state=hand()
        local legacy=S.new()
        legacy.streakBreakWins=nil
        local stats=assert(S.validate(legacy))
        assert(S.record(stats,event("short-streak","win",{opponentStreak=2})))
        assert(S.record(stats,event("loss","loss",{opponentStreak=3})))
        assert(S.record(stats,event("disconnect","win")))
        assert(S.record(stats,event("draw","draw",{opponentStreak=6})))
        local before=Q.view(state,stats,now)
        assert(row(before.expert,"Streak Breaker").progress==0)

        local win=event("streak-break","win",{opponentStreak=3})
        assert(S.record(stats,win))
        assert(S.record(stats,win))
        stats=assert(S.validate(stats))
        assert(stats.streakBreakWins==1)
        local after=Q.view(state,stats,now)
        local challenge=row(after.expert,"Streak Breaker")
        assert(challenge.complete and after.ready==1)
        local recap=row(Q.changes(before,after),"Streak Breaker")
        assert(recap and recap.complete)

        assert(S.record(stats,event("higher-streak","win",{opponentStreak=6})))
        assert(stats.streakBreakWins==2)
    end)
    t.test("both Expert challenges grant the same rewards once at each cumulative milestone",function()
        local milestones={1,3,5,10,20}
        local xp={500,1000,2500,5000,10000}
        for _,def in Q.expert do
            local data=I.new()
            for tier,goal in milestones do
                data.stats[def.stat]=goal-1
                local before=row(Q.view(data.quests,data.stats,now).expert,def.title)
                assert(before.tier==tier and before.tiers==5 and before.goal==goal and not before.complete)
                assert(not I.claimQuest(data,before.key,now))
                data.stats[def.stat]=goal
                local ok,reward=I.claimQuest(data,before.key,now)
                assert(ok and reward.xp==xp[tier] and reward.tier==tier)
                assert(not I.claimQuest(data,before.key,now))
                assert((data.owned.crate_season1 or 0)==({0,3,3,13,23})[tier])
                assert((data.owned.crate_mystic or 0)==(tier==5 and 1 or 0))
                assert((data.owned.token_xp_30 or 0)==(tier>=2 and 1 or 0))
                assert((data.owned.token_crate_60 or 0)==(tier>=4 and tier-3 or 0))
                assert((data.owned.token_xp_60 or 0)==(tier==5 and 1 or 0))
            end
            assert(data.quests.claimedXP==19000)
        end
    end)
    t.test("quest rotation is the same on every server and mixes quest types",function()
        local changed=false
        for offset=0,60 do
            for _,kind in {"daily","weekly"} do
                local a,b=Q.selection(kind,day+offset),Q.selection(kind,day+offset)
                assert(#a==3 and table.concat(a,",")==table.concat(b,","))
                local metrics={}
                for _,id in a do
                    local prefix=id:match("^._(%a+)")
                    assert(not metrics[prefix],"two quests of one type on the same reset");metrics[prefix]=true
                end
            end
            if table.concat(Q.selection("daily",day+offset),",")~=table.concat(Q.selection("daily",day),",") then changed=true end
        end
        assert(changed,"daily quests never rotate")
    end)
    t.test("daily and weekly periods reset at UTC midnight and Monday",function()
        assert(Q.period("daily",86399)==0 and Q.period("daily",86400)==1)
        -- 1 Jan 1970 was a Thursday, so the first Monday is day 4.
        assert(Q.period("weekly",4*86400-1)==0 and Q.period("weekly",4*86400)==1 and Q.period("weekly",11*86400)==2)
        assert(Q.resetAt("daily",1)==2*86400 and Q.resetAt("weekly",1)==11*86400)
    end)
    t.test("match results advance matching quests and cap at the goal",function()
        local state=hand({"d_play3","d_win2","d_hits25"},{"w_play20","w_streak3","w_flawless1"})
        Q.record(state,event("1","win",{flawless=true}));Q.record(state,event("2","loss",{hits=30}))
        local view=Q.view(state,S.new(),now)
        assert(row(view.daily.list,"Warm-up").progress==2 and row(view.daily.list,"Double down").progress==1)
        assert(row(view.daily.list,"On target").progress==25 and row(view.daily.list,"On target").complete)
        assert(row(view.weekly.list,"Dedicated").progress==2 and row(view.weekly.list,"Untouched").complete)
        assert(row(view.weekly.list,"Hat trick").progress==1 and view.ready==2)
    end)
    t.test("streak quests need consecutive wins and map quests count distinct maps",function()
        local state=hand({"d_streak2","d_maps2"})
        Q.record(state,event("1","win"));Q.record(state,event("2","draw"));Q.record(state,event("3","win"))
        assert(state.daily.list[1].progress==1 and state.daily.list[2].progress==1)
        Q.record(state,event("4","win",{mapId="Nexus"}))
        assert(state.daily.list[1].progress==2 and state.daily.list[2].progress==2)
        Q.record(state,event("5","loss",{mapId="Nexus"}))
        assert(state.daily.list[1].progress==2 and state.daily.list[2].progress==2)
    end)
    t.test("Party rounds progress both quest types once and share streaks with standard duels",function()
        local state=hand({"d_partyplay2","d_partywin1","d_play3"},{"w_partyplay10","w_partywin5","w_streak3"})
        Q.record(state,event("party:1","draw",{party=true}))
        Q.record(state,event("party:2","win",{party=true}))
        state=assert(Q.validate(state))
        Q.record(state,event("party:2","win",{party=true}))
        assert(state.daily.list[1].progress==2 and state.daily.list[2].progress==1)
        assert(state.weekly.list[1].progress==2 and state.weekly.list[2].progress==1)
        assert(state.daily.list[3].progress==2 and state.weekly.list[3].progress==1)
        assert(state.weekly.run==1 and state.weekly.maps.SplitCircuit)
        Q.record(state,event("standard:1","win"))
        assert(state.daily.list[3].progress==3 and state.weekly.list[3].progress==2)
        assert(state.weekly.list[1].progress==2 and state.weekly.list[2].progress==1)
        local ok,reward=Q.claim(state,S.new(),("daily:%d:d_partywin1"):format(day),now)
        assert(ok and reward.xp==300)
    end)
    t.test("claims pay once and reject unfinished repeated and stale requests",function()
        local state=hand({"d_win1","d_play3"})
        local key=("daily:%d:d_win1"):format(day)
        assert(not Q.claim(state,S.new(),key,now) and state.claimedXP==0)
        Q.record(state,event("1","win"))
        local ok,reward=Q.claim(state,S.new(),key,now)
        assert(ok and reward.xp==250 and state.claimedXP==250)
        assert(not Q.claim(state,S.new(),key,now) and state.claimedXP==250)
        assert(not Q.claim(state,S.new(),("daily:%d:d_win1"):format(day-1),now))
        assert(not Q.claim(state,S.new(),("daily:%d:d_missing"):format(day),now))
        assert(not Q.claim(state,S.new(),"daily",now) and not Q.claim(state,S.new(),12,now))
        state=assert(Q.validate(state));assert(state.daily.list[1].claimed and state.claimedXP==250)
    end)
    t.test("unclaimed finished quests pay out automatically when they reset",function()
        local state=hand({"d_win1","d_play3"},{"w_play20"})
        Q.record(state,event("1","win"))
        assert(Q.claim(state,S.new(),("daily:%d:d_win1"):format(day),now))
        Q.record(state,event("2","win"));Q.record(state,event("3","win"))
        assert(state.daily.list[2].progress==3 and state.claimedXP==250 and not Q.stale(state,now))
        local tomorrow=now+Q.DaySeconds
        assert(Q.stale(state,tomorrow))
        -- Viewing never changes the saved state.
        assert(Q.view(state,S.new(),tomorrow).autoXP==250 and state.claimedXP==250)
        Q.roll(state,tomorrow)
        assert(state.claimedXP==500 and state.autoXP==250 and state.daily.period==day+1 and #state.daily.list==3)
        for _,entry in state.daily.list do assert(entry.progress==0 and not entry.claimed) end
        Q.roll(state,tomorrow);Q.roll(state,now)
        assert(state.claimedXP==500 and state.daily.period==day+1)
        assert(Q.ack(state) and state.autoXP==0 and state.claimedXP==500)
    end)
    t.test("results from a finished period do not count toward the new one",function()
        local state=hand({"d_play3"})
        Q.roll(state,now+Q.DaySeconds)
        local before=state.daily.list[1].progress
        Q.record(state,event("late","win"))
        assert(state.daily.period==day+1 and state.daily.list[1].progress==before and state.daily.run==0)
    end)
    t.test("career quests use lifetime stats and climb five scaled tiers",function()
        local state=Q.new();local stats=S.new()
        for i=1,5 do assert(S.record(stats,event(tostring(i),"win",{flawless=i==1}))) end
        local view=Q.view(state,stats,now)
        local champion=row(view.career,"Champion")
        assert(champion.tier==1 and champion.tiers==5 and champion.goal==5 and champion.complete and champion.xp==500)
        assert(row(view.expert,"Untouchable").complete and row(view.career,"Sharpshooter").progress==25)
        assert(not Q.claim(state,stats,"career:c_wins:2",now))
        assert(Q.claim(state,stats,"career:c_wins:1",now) and state.claimedXP==500)
        assert(not Q.claim(state,stats,"career:c_wins:1",now) and not Q.claim(state,stats,"career:c_wins:2",now))
        champion=row(Q.view(state,stats,now).career,"Champion")
        assert(champion.tier==2 and champion.goal==25 and champion.xp==1000 and not champion.complete)
        local last
        for _,def in Q.career do
            assert(#def.tiers==5)
            for i=2,5 do assert(def.tiers[i].goal>def.tiers[i-1].goal and def.tiers[i].xp>def.tiers[i-1].xp) end
            assert(def.tiers[2].items and def.tiers[4].items and def.tiers[5].items)
            assert(not def.tiers[1].items and not def.tiers[3].items)
            last=def
        end
        state.career[last.id]=5
        local done=row(Q.view(state,stats,now).career,last.title)
        assert(done.claimed and not done.complete and not Q.claim(state,stats,("career:%s:6"):format(last.id),now))
    end)
    t.test("expert quest bundles commit once with claim state and remain stored while boosts are active",function()
        local data=I.new()
        for i=1,20 do assert(S.record(data.stats,event(tostring(i),"win",{flawless=true}))) end
        data.quests.career.c_flawless=4
        data.quests.claimedXP=9000
        data.boosts.xp=now+600
        data.boosts.crate=now+600
        data.owned.token_crate_60=1000000
        local tier=row(Q.view(data.quests,data.stats,now,data.owned).expert,"Untouchable")
        assert(tier.complete and #tier.items==4)
        assert(not I.claimQuest(data,tier.key,now))
        assert(data.quests.career.c_flawless==4 and data.quests.claimedXP==9000)
        assert(not data.owned.crate_season1 and not data.owned.crate_mystic and not data.owned.token_xp_60)
        data.owned.token_crate_60=0
        local ok,reward=I.claimQuest(data,tier.key,now)
        assert(ok and reward.xp==10000 and #reward.items==4)
        assert(data.owned.crate_season1==10 and data.owned.crate_mystic==1
            and data.owned.token_xp_60==1 and data.owned.token_crate_60==1)
        assert(data.boosts.xp==now+600 and data.boosts.crate==now+600)
        data=assert(I.validate(data))
        assert(not I.claimQuest(data,tier.key,now) and data.quests.claimedXP==19000
            and data.owned.crate_season1==10 and data.owned.crate_mystic==1)
    end)
    t.test("Untouchable keeps its career claim history and appears in the expert group and recap",function()
        local state=hand()
        state.career.c_flawless=1
        state.claimedXP=500
        state=assert(Q.validate(state))
        local stats=S.new()
        stats.flawlessWins=2
        local before=Q.view(state,stats,now)
        assert(not row(before.career,"Untouchable") and before.ready==0)
        local expert=row(before.expert,"Untouchable")
        assert(expert.tier==2 and expert.progress==2 and expert.goal==3 and not expert.complete)
        stats.flawlessWins=3
        local after=Q.view(state,stats,now)
        local recap=Q.changes(before,after)
        assert(after.ready==1 and #recap==1 and recap[1].kind=="career" and recap[1].title=="Untouchable")
        assert(not Q.claim(state,stats,"career:c_flawless:1",now))
        local ok,reward=Q.claim(state,stats,expert.key,now)
        assert(ok and reward.xp==1000 and state.claimedXP==1500 and state.career.c_flawless==2)
    end)
    t.test("Cosmetic Collector uses existing unique cosmetic ownership for display and claims",function()
        local data=I.new()
        local ids={}
        for _,item in require(shared.InventoryCatalog).items do
            if not item.default and item.category~="crates" and item.category~="tokens" then
                table.insert(ids,item.id)
                if #ids==5 then break end
            end
        end
        for i=1,4 do assert(I.grant(data,ids[i],1)) end
        data.owned[ids[1]]=3
        data.owned.skin_default=1
        data.owned.crate_season1=20
        data.owned.token_xp_30=2
        data.owned.unknown_cosmetic=1
        local view=Q.view(data.quests,data.stats,now,data.owned)
        local collector=row(view.career,"Cosmetic Collector")
        assert(collector.progress==4 and collector.goal==5 and not collector.complete)
        assert(not Q.claim(data.quests,data.stats,collector.key,now,data.owned))
        assert(I.grant(data,ids[5],1))
        data=assert(I.validate(data))
        view=Q.view(data.quests,data.stats,now,data.owned)
        assert(row(view.career,"Cosmetic Collector").complete and view.ready==1)
        local ok,reward=Q.claim(data.quests,data.stats,collector.key,now,data.owned)
        assert(ok and reward.xp==500 and not Q.claim(data.quests,data.stats,collector.key,now,data.owned))
        collector=row(Q.view(data.quests,data.stats,now,data.owned).career,"Cosmetic Collector")
        assert(collector.tier==2 and collector.progress==5 and collector.goal==15)
    end)
    t.test("match recap lists moved quests with finished ones first",function()
        local state=hand({"d_play3","d_win1","d_shots60"},{"w_play20"})
        local stats=S.new()
        for i=1,4 do S.record(stats,event("old"..i,"win")) end
        local before=Q.view(state,stats,now)
        local e=event("new","win");S.record(stats,e);Q.record(state,e)
        local rows=Q.changes(before,Q.view(state,stats,now))
        assert(#rows==Q.RecapRows and rows[1].complete and rows[1].title=="First blood" and rows[1].from==0 and rows[1].to==1)
        local champion=false
        for _,entry in rows do if entry.kind=="career" then champion=entry.title=="Champion" end end
        assert(champion,"a newly finished career tier is reported")
        assert(#Q.changes(Q.view(state,stats,now),Q.view(state,stats,now))==0)
    end)
    t.test("crate openings count toward quests in the same inventory transaction",function()
        local d=I.new();I.grant(d,"crate_season1",5)
        Q.roll(d.quests,os.time());d.quests.weekly.list={{id="w_crates3",progress=0,claimed=false}}
        assert(I.open(d,"crate_season1","open:1",0));assert(d.quests.weekly.list[1].progress==1)
        assert(I.open(d,"crate_season1","open:1",0));assert(d.quests.weekly.list[1].progress==1)
        assert(I.openMany(d,"crate_season1","open:2",3,{0,0,0}));assert(d.quests.weekly.list[1].progress==3)
        d=assert(I.validate(d));assert(d.quests.weekly.list[1].progress==3)
    end)
    t.test("daily and weekly crate bonuses can each be claimed once without claiming XP",function()
        local data=I.new()
        data.quests=hand({"d_win1","d_play3","d_hits25"},{"w_streak3","w_hits150","w_flawless1"})
        local function win(i,hits)
            Q.record(data.quests,event(tostring(i),"win",{hits=hits,flawless=true}))
        end
        local dailyKey=("daily:%d"):format(data.quests.daily.period)
        local weeklyKey=("weekly:%d"):format(data.quests.weekly.period)
        win(1,25);win(2,0)
        assert(not I.claimQuestSet(data,dailyKey,now) and data.owned.crate_season1==nil)
        win(3,0)
        assert(Q.view(data.quests,data.stats,now).daily.bonusKey==dailyKey and data.owned.crate_season1==nil)
        local ok,reward=I.claimQuestSet(data,dailyKey,now)
        assert(ok and reward.quantity==3 and reward.kind=="daily")
        assert(data.owned.crate_season1==3 and data.quests.daily.bonusAwarded)
        win(4,125)
        assert(not I.claimQuestSet(data,"weekly:0",now))
        assert(I.claimQuestSet(data,weeklyKey,now))
        assert(data.owned.crate_season1==13 and data.quests.weekly.bonusAwarded)
        assert(data.quests.claimedXP==0)
        data=assert(I.validate(data))
        assert(Q.view(data.quests,data.stats,now).daily.bonusAwarded)
        win(5,150)
        assert(not I.claimQuestSet(data,dailyKey,now) and not I.claimQuestSet(data,weeklyKey,now))
        assert(Q.claim(data.quests,data.stats,("daily:%d:d_win1"):format(day),now))
        assert(data.owned.crate_season1==13 and data.quests.claimedXP==250)
        I.rollQuests(data,now+7*Q.DaySeconds)
        assert(not data.quests.daily.bonusAwarded and not data.quests.weekly.bonusAwarded)
        assert(data.owned.crate_season1==13)
    end)
    t.test("earned but unclaimed quest bonuses are banked once when the rotation resets",function()
        local data=I.new()
        data.quests=hand({"d_win1","d_play3","d_hits25"},{"w_streak3","w_hits150","w_flawless1"})
        for i=1,3 do Q.record(data.quests,event(tostring(i),"win",{hits=50,flawless=true})) end
        local tomorrow=now+Q.DaySeconds
        local nextWeek=Q.resetAt("weekly",data.quests.weekly.period)
        I.rollQuests(data,tomorrow)
        assert(data.owned.crate_season1==(tomorrow>=nextWeek and 13 or 3))
        I.rollQuests(data,math.max(tomorrow,nextWeek))
        data=assert(I.validate(data))
        I.rollQuests(data,math.max(tomorrow,nextWeek))
        assert(data.owned.crate_season1==13)
    end)
    t.test("a crate batch can finish the weekly set and replay without another bonus",function()
        local data=I.new()
        local current=os.time()
        Q.roll(data.quests,current)
        data.quests.weekly.list={
            {id="w_crates3",progress=0,claimed=false},
            {id="w_play20",progress=20,claimed=true},
            {id="w_flawless1",progress=1,claimed=false},
        }
        assert(I.grant(data,"crate_season1",3))
        assert(I.openMany(data,"crate_season1","open:1",3,{0,0,0}))
        data=assert(I.validate(data))
        local key=assert(Q.view(data.quests,data.stats,current).weekly.bonusKey)
        assert(data.owned.crate_season1==nil and I.claimQuestSet(data,key,current))
        assert(data.owned.crate_season1==10 and data.quests.weekly.bonusAwarded)
        local ok,_,replay=I.openMany(data,"crate_season1","open:1",3,{0,0,0})
        assert(ok and replay and data.owned.crate_season1==10 and data.stats.cratesOpened==3)
    end)
    t.test("older profiles gain quests and hit stats without losing saved data",function()
        local raw=I.new();raw.quests=nil;raw.stats.shotsHit=nil;raw.stats.flawlessWins=nil;raw.shards=77
        local d=assert(I.validate(raw))
        assert(d.shards==77 and d.quests.claimedXP==0 and d.stats.shotsHit==0 and d.stats.flawlessWins==0)
        assert(#Q.view(d.quests,d.stats,now).daily.list==3)
    end)
    t.test("malformed quest saves are rejected instead of replacing a profile",function()
        local function broken(change) local s=hand({"d_win1"});change(s);return Q.validate(s)==nil end
        assert(broken(function(s) s.claimedXP=-1 end))
        assert(broken(function(s) s.autoXP=5 end))
        assert(broken(function(s) s.daily.list[1].progress=0.5 end))
        assert(broken(function(s) s.daily.list[1].claimed=true end))
        assert(broken(function(s) s.daily.bonusAwarded=1 end))
        assert(broken(function(s) s.daily.maps[1]=true end))
        assert(broken(function(s) s.weekly=nil end))
        assert(broken(function(s) s.career.c_wins=-1 end))
        local raw=I.new();raw.quests={};assert(not I.validate(raw))
        local s=hand({"d_win1"});table.insert(s.daily.list,{id="d_retired",progress=9,claimed=false});s.career.c_retired=2
        s=assert(Q.validate(s));assert(#s.daily.list==1 and not s.career.c_retired)
        local e=event("x","win");e.hits=-1;assert(not S.record(S.new(),e))
        e=event("x","win");e.flawless="yes";assert(not S.record(S.new(),e))
    end)
end
