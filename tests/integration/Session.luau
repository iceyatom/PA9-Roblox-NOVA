-- Real Studio server and two Player/PlayerGui instances, with hardware-equivalent input.
return function()
    local test=game:GetService("StudioTestService")
    local players=game:GetService("Players")
    local shared=game.ReplicatedStorage:WaitForChild("NOVA")
    local channel=Instance.new("RemoteEvent")
    channel.Name="AcceptanceProbe"; channel.Parent=shared
    local ready,results,log={}, {}, {}
    local id=0
    local function note(s) table.insert(log,s); print("[NOVA ACCEPTANCE]",s) end
    local function untilTrue(fn,timeout,label)
        local deadline=os.clock()+timeout
        repeat
            local value=fn()
            if value then return value end
            task.wait(.05)
        until os.clock()>=deadline
        error("Timed out: "..label)
    end
    channel.OnServerEvent:Connect(function(p,kind,n,ok,value)
        if kind=="probeReady" then ready[p]=true
        elseif kind=="reply" and results[n] and results[n].owner==p then
            results[n].answer={ok,value}
        end
    end)
    local function install(p)
        local gui=p:WaitForChild("PlayerGui",20)
        if not gui or gui:FindFirstChild("NOVAProbe") then return end
        -- Lobby respawns clear loose PlayerGui scripts, so the probe lives in a persistent ScreenGui.
        local host=Instance.new("ScreenGui"); host.Name="NOVAProbe"; host.ResetOnSpawn=false
        if test:GetTestArgs()=="NOVA/batch-stress" then script.Parent.BatchStress:Clone().Parent=host end
        local probe=script.Parent.Probe:Clone(); probe.Name="Probe"; probe.Parent=host
        host.Parent=gui
    end
    players.PlayerAdded:Connect(install)
    for _,p in players:GetPlayers() do task.spawn(install,p) end
    local function request(p,cmd,arg)
        id+=1; local n=id
        results[n]={owner=p}
        channel:FireClient(p,n,cmd,arg)
        local ans=untilTrue(function() return results[n].answer end,cmd=="batchStress" and 90 or cmd=="batchDelivery" and 65 or cmd=="settings" and 20 or 7,cmd.." from "..p.Name)
        results[n]=nil
        assert(ans[1],tostring(ans[2])); return ans[2]
    end
    local function read(p) return request(p,"read") end
    local function waitPhase(p,phase)
        return untilTrue(function() local r=read(p); return r.phase==phase and (phase~="Results" or r.resultsReady) and r end,phase=="Results" and 18 or 12,phase)
    end
    local skippedTutorial={}
    -- These match scenarios start after onboarding.
    local function queue(p)
        local root=untilTrue(function() return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end,20,"lobby character for "..p.Name)
        if not skippedTutorial[p] then
            untilTrue(function() return p:GetAttribute("InventoryReady") end,15,"inventory for "..p.Name)
            assert(request(p,"skipTutorial"))
            skippedTutorial[p]=true
        end
        local pad=workspace.NOVALobby.QueuePad
        root.Parent:PivotTo(CFrame.new(pad.Position+Vector3.new(0,4,0)))
        untilTrue(function()
            local phase=read(p).phase
            return phase=="Waiting" or phase=="Selecting" or phase=="Countdown" or phase=="Playing"
        end,6,"queue for "..p.Name)
        assert(p.Character==nil,"Queued player keeps no 3D character")
    end
    local function batch()
        -- Deterministic test-only draws exercise a miss, then an earned crate/open.
        local Service=require(game.ServerScriptService.NOVA.InventoryService)
        local originalAward=Service.awardMatch;local draws={.8,.1}
        Service.awardMatch=function(self,p,key,expires,outcome,report)
            if outcome~="win" then return originalAward(self,p,key,expires,outcome,report) end
            local random=self.random;local roll=table.remove(draws,1)
            assert(roll~=nil,"Unexpected extra win reward")
            self.random={NextNumber=function() return roll end}
            local ok,err=pcall(originalAward,self,p,key,expires,outcome,report)
            self.random=random;assert(ok,err)
        end
        local p1=untilTrue(function() return next(ready) end,45,"first client")
        untilTrue(function() return p1:GetAttribute("InventoryReady") end,15,"inventory")
        local grant=game.ServerScriptService.NOVA.GrantInventory
        for _,category in {"skins","bullets","tracers","backgrounds","sounds"} do
            grant:Invoke(p1,"b1_"..category.."_crimson_singularity",1)
        end
        local assets=0;for _ in require(shared.BatchOneAssets) do assets+=1 end
        assert(request(p1,"batchDelivery")==assets)
        note("All "..assets.." current cosmetic textures and audio assets loaded on a real client")
        assert(request(p1,"batchSetup"))
        queue(p1)
        test:AddPlayers(1)
        local p2=untilTrue(function() for p in ready do if p~=p1 then return p end end end,55,"second client")
        queue(p2)
        local wonCrates=0;local expectedChance=25
        for round=1,2 do
            waitPhase(p1,"Playing");waitPhase(p2,"Playing")
            request(p1,"batchFire");waitPhase(p1,"Results")
            local settled=untilTrue(function()
                local r=read(p1)
                return r.chest and r.chest.receipt and r.dropSettled and r
            end,25,"saved and animated crate chance")
            local receipt=settled.chest.receipt
            assert(receipt.chance==expectedChance)
            if receipt.awarded then wonCrates+=1 end
            expectedChance=receipt.nextChance
            local data=request(p1,"batchProfile")
            assert((data.owned.crate_season1 or 0)==wonCrates and data.crateChance==expectedChance)
            local loser=request(p2,"batchProfile")
            assert(not loser.owned.crate_season1 and math.abs(loser.crateChance-25*1.2^round)<.00001)
            untilTrue(function() local r=read(p2);return r.chest and r.chest.receipt and r.dropSettled end,25,"loser chance increase")
            request(p2,"batchSave")
            if round==2 and receipt.awarded then
                request(p1,"batchOpen")
                untilTrue(function() return request(p1,"batchReveal")=="settled" end,12,"crate reveal after lobby return")
                wonCrates-=1
                assert((request(p1,"batchProfile").owned.crate_season1 or 0)==wonCrates)
            else
                request(p1,"batchSave")
                if round==1 then request(p1,"vote");request(p2,"vote")
                else request(p1,"leave") end
            end
            note(("Round %d: %s at %.1f%%; next chance %.1f%%; loser boosted without a crate"):format(round,receipt.awarded and "crate earned/opened" or "miss",receipt.chance,receipt.nextChance))
        end
        note("Chance receipts, animated results, dismissal and conditional crate opening passed")
        queue(p1)
        waitPhase(p1,"Playing"); waitPhase(p2,"Playing")
        channel:FireClient(p1,-1,"disconnect")
        local left=waitPhase(p2,"Results")
        assert(left.title=="Victory" and not left.chest and not request(p2,"batchProfile").owned.crate_season1)
        note("A playing-phase disconnect produced Victory and zero chests")
    end
    local function exercise()
        local p1=untilTrue(function() return next(ready) end,35,"first client ready")
        assert(read(p1).phase=="","Clients start in the lobby without a duel")
        request(p1,"settings")
        note("Lobby Settings button opened the menu; F2 did not. PC rebinding, conflicts, session saves and reset defaults passed")
        untilTrue(function() return p1:GetAttribute("InventoryReady") end,15,"inventory profile")
        game.ServerScriptService.NOVA.GrantInventory:Invoke(p1,"samples")
        request(p1,"inventory")
        note("Inventory launcher, UI equip/favorite, developer grants, duplicate currency and idempotent crate retry passed; client grant rejected")
        queue(p1)
        untilTrue(function() local r=read(p1); return r.phase=="Waiting" and r.title=="Waiting for a rival" and r.visible end,5,"waiting screen")
        note("One real client displayed Waiting")
        test:AddPlayers(1)
        local p2=untilTrue(function() for p in ready do if p~=p1 then return p end end end,40,"second client ready")
        queue(p2)
        local r1,r2=waitPhase(p1,"Playing"),waitPhase(p2,"Playing")
        assert(r1.seat==1 and r2.seat==2 and r1.round==r2.round)
        assert(r1.p[1].cosmetics.skins=="skin_mint" and r2.p[1].cosmetics.bullets=="bullet_solar")
        assert(r1.skinColor1=="50e4ac" and r2.skinColor1=="50e4ac" and r1.cardVisible1 and r2.cardVisible1)
        assert(not r1.inventoryVisible and not r2.inventoryVisible)
        note("Both real duel clients rendered the equipped skin and player-card background; inventory stayed hidden outside the lobby")
        assert(r1.seen.Countdown and r2.seen.Countdown,"Missing countdown on client")
        local firstMap=require(shared.Map1).load(r1.mapId)
        assert(r1.mapId==r2.mapId and r1.seen.Selecting and r2.seen.Selecting)
        assert(r1.p[1].x==firstMap.spawns[1].X and r2.p[2].x==firstMap.spawns[2].X and r1.p[1].hp==10 and r2.p[2].hp==10)
        note("Both clients saw the same countdown, seats, spawns and full health")
        test:AddPlayers(2)
        local extras=untilTrue(function()
            local found={}
            for p in ready do if p~=p1 and p~=p2 then table.insert(found,p) end end
            return #found==2 and found
        end,40,"second lobby clients")
        queue(extras[1]); queue(extras[2])
        local e1,e2=waitPhase(extras[1],"Playing"),waitPhase(extras[2],"Playing")
        assert(e1.lobby==e2.lobby and e1.lobby~=r1.lobby)
        assert(e1.p[1].uid~=r1.p[1].uid and e1.p[2].uid~=r1.p[2].uid)
        request(extras[1],"lane"); task.wait(.15)
        request(extras[1],"hold"); task.wait(.6)
        local otherSeat=3-e1.seat
        assert(read(extras[2]).p[otherSeat].hp==9)
        request(p1,"foreign",e1.lobby); task.wait(.2)
        assert(read(extras[1]).p[1].hp==read(extras[2]).p[1].hp)
        assert(read(p1).p[2].hp==10 and read(p2).p[1].hp==10)
        note("Four clients occupied two separate live lobbies; shots and foreign-lobby requests stayed isolated")
        request(p1,"keys","D"); request(p2,"keys","A"); task.wait(.12)
        r1,r2=read(p1),read(p2)
        assert(r1.p[1].x>firstMap.spawns[1].X and r2.p[2].x<firstMap.spawns[2].X,"A/D movement")
        local laneY=request(p1,"lane"); task.wait(.2)
        request(p1,"keys","Space"); assert(read(p1).p[1].y<laneY,"Blue Space jump")
        request(p2,"keys","Space"); assert(read(p2).p[2].y<laneY,"Red Space jump")
        note("Two clients drove movement through keyboard events")
        request(p1,"lane"); task.wait(.2)
        request(p1,"settingsUnavailable")
        note("Settings stayed hidden and unavailable during the duel, including when F2 was pressed")
        laneY=request(p1,"lane"); task.wait(.2)
        local held=request(p1,"holdJump")
        assert(held.takeoffs>=2,"Held Space must jump again on landing")
        assert(math.abs(held.settled-laneY)<.001 and math.abs(held.final-laneY)<.001,"Release must stop auto-jump")
        note("Holding Space repeated jumps on landing; releasing Space settled the player")
        request(p1,"lane"); task.wait(.2)
        request(p1,"forged"); task.wait(.15)
        assert(read(p2).p[2].hp==10)
        request(p1,"hold"); task.wait(.55)
        r1,r2=read(p1),read(p2)
        assert(r1.p[2].hp==9 and r2.p[2].hp==9,"hold must emit exactly one shot")
        for _,view in {r1,r2} do
            assert(view.cosmeticShot.bullet=="ffc857" and view.cosmeticShot.tracer=="50e4ec")
            assert(view.cosmeticShot.sound=="rbxasset://sounds/volume_slider.ogg")
        end
        note("Both clients rendered the equipped bullet, tracer and shot sound from real authoritative projectiles")
        local sharedSamples=0
        for tick,pos in r1.trail do
            if r2.trail[tick] then assert(r2.trail[tick]==pos); sharedSamples+=1 end
        end
        assert(sharedSamples>=2,"Both clients must see the same flight")
        note(("%d matching projectile positions across both clients"):format(sharedSamples))
        request(p1,"fire",8); task.wait(.7)
        assert(read(p1).p[2].hp==1 and read(p2).hp=="01 / 10 HP","nine hits")
        request(p1,"fire",1)
        r1,r2=waitPhase(p1,"Results"),waitPhase(p2,"Results")
        assert(r1.title=="Victory" and r2.title=="Defeat" and r1.visible and r2.visible and r2.bar==0)
        note("Held click fired once. Both clients saw one HP after nine hits and the correct result after ten")
        local location=request(p1,"vote")
        untilTrue(function()
            r1,r2=read(p1),read(p2)
            return r1.phase=="Results" and r2.vote=="Accept rematch"
        end,3,"first rematch vote "..location)
        request(p2,"vote")
        r1,r2=waitPhase(p1,"Countdown"),waitPhase(p2,"Countdown")
        local nextMap=require(shared.Map1).load(r1.mapId)
        assert(r1.mapId==r2.mapId and r1.mapId~=firstMap.id,"Rematch must select another map for both clients")
        assert(r1.round==2 and r2.round==2 and r1.p[2].hp==10 and r2.p[1].x==nextMap.spawns[1].X)
        waitPhase(p1,"Playing"); waitPhase(p2,"Playing")
        note("Both rematch buttons, new countdown and round-two reset verified")
        request(p2,"lane"); task.wait(.15)
        request(p2,"fire",10)
        r1,r2=waitPhase(p1,"Results"),waitPhase(p2,"Results")
        assert(r1.title=="Defeat" and r2.title=="Victory")
        channel:FireClient(p2,-1,"leave")
        waitPhase(p1,"Waiting")
        untilTrue(function() return read(p2).phase=="Lobby" and p2.Character and p2.Character:FindFirstChild("HumanoidRootPart") end,8,"Leave button returns red to the 3D lobby")
        assert(p2.Parent==players)
        note("Red won the second full duel. Leave respawned red in the 3D lobby and restored blue's Waiting room")
        test:AddPlayers(1)
        local replacement=untilTrue(function()
            for p in ready do
                if p~=p1 and p~=p2 and p~=extras[1] and p~=extras[2] and p.Parent==players then return p end
            end
        end,35,"replacement client")
        queue(replacement)
        waitPhase(p1,"Playing"); waitPhase(replacement,"Playing")
        channel:FireClient(replacement,-1,"disconnect")
        r1=waitPhase(p1,"Results")
        assert(r1.title=="Victory" and r1.vote=="Find new rival")
        request(p1,"vote"); waitPhase(p1,"Waiting")
        note("Active disconnect awarded victory; remaining player returned to Waiting")
        e1,e2=read(extras[1]),read(extras[2])
        assert(e1.phase=="Playing" and e2.phase=="Playing" and e1.round==1 and e2.round==1)
        assert(e1.p[otherSeat].hp==9 and e2.p[otherSeat].hp==9)
        note("The second lobby stayed live throughout the first lobby's rematch, Leave, replacement and disconnect")
    end
    local function stress()
        local p=untilTrue(function() return next(ready) end,45,"stress client")
        note(request(p,"batchStress"))
    end
    local function stats()
        local p1=untilTrue(function() return next(ready) end,45,"stats client")
        untilTrue(function() return p1:GetAttribute("InventoryReady") end,15,"stats inventory")
        game.ServerScriptService.NOVA.GrantInventory:Invoke(p1,"crate_season1",7)
        request(p1,"statsCrates");assert(request(p1,"statsUI",{crates=4,matches=0}))
        note("Stats launcher and map tab worked; single and triple crate openings counted once despite replay")
        queue(p1);test:AddPlayers(1)
        local p2=untilTrue(function() for p in ready do if p~=p1 then return p end end end,55,"second stats client")
        queue(p2)
        waitPhase(p1,"Playing");waitPhase(p2,"Playing")
        assert(request(p1,"statsHidden") and request(p2,"statsHidden"))
        request(p1,"lane");request(p1,"fire",10);waitPhase(p1,"Results")
        local first=request(p1,"batchProfile").stats;local loser=request(p2,"batchProfile").stats
        assert(first.matchesPlayed==1 and first.wins==1 and first.longestWinStreak==1 and first.shotsFired==10)
        assert(loser.matchesPlayed==1 and loser.losses==1 and loser.shotsFired==0)
        note("Real duel win/loss and ten accepted shots reached career stats; stats hid during the duel")
        request(p1,"vote");request(p2,"vote");waitPhase(p1,"Playing");waitPhase(p2,"Playing")
        request(p2,"lane");request(p2,"fire",10);waitPhase(p2,"Results")
        local second=request(p1,"batchProfile").stats
        assert(second.matchesPlayed==2 and second.wins==1 and second.losses==1 and second.currentWinStreak==0 and second.longestWinStreak==1)
        local maps=0;for _ in second.maps do maps+=1 end;assert(maps==2)
        note("Rematch recorded a distinct map and loss reset the current streak without changing the best")
        request(p1,"vote");request(p2,"vote");waitPhase(p1,"Playing");waitPhase(p2,"Playing")
        local Service=require(game.ServerScriptService.NOVA.InventoryService);local remove=Service.remove;local departed
        Service.remove=function(self,p)
            local r=self.records[p];remove(self,p);if p==p2 and r then departed=r.data.stats end
        end
        channel:FireClient(p2,-1,"disconnect");waitPhase(p1,"Results")
        untilTrue(function() return departed end,10,"departing player's final stats")
        Service.remove=remove
        assert(departed.matchesPlayed==3 and departed.losses==2 and departed.currentWinStreak==0)
        local third=request(p1,"batchProfile").stats
        assert(third.matchesPlayed==3 and third.wins==2 and third.shotsFired==10)
        local boards=workspace.NOVALobby.StatsLeaderboards
        assert(boards.matchesPlayed.Rankings.Row1.Score.Text=="3")
        assert(boards.wins.Rankings.Row1.PlayerName.Text==p1.Name and boards.wins.Rankings.Row1.Score.Text=="2")
        assert(boards.cratesOpened.Rankings.Row1.PlayerName.Text==p1.Name and boards.cratesOpened.Rankings.Row1.Score.Text=="4")
        assert(boards.longestWinStreak.Rankings.Row1.Score.Text=="1")
        note("Combat disconnect recorded survivor victory and departing forfeit; all four wall boards showed the correct session rankings")
        request(p1,"leave");untilTrue(function() return p1.Character end,10,"stats lobby return")
        assert(request(p1,"statsUI",{crates=4,matches=3}))
        note("Returning to the lobby showed updated career and map stats")
    end
    local function session()
        -- Only shorten map selection/countdown in this test; play eleven real duels,
        -- retain the production 30-second result window, and use real rematch buttons.
        local Match=require(game.ServerScriptService.NOVA.Match)
        local original=Match.new
        Match.new=function(map,cfg,choose)
            local tuned=table.clone(cfg);tuned.Countdown=.25;tuned.MapRollDuration=.5
            return original(map,tuned,choose)
        end
        local p1=untilTrue(function() return next(ready) end,45,"session client")
        untilTrue(function() return p1:GetAttribute("InventoryReady") and p1:GetAttribute("ProgressionReady") end,15,"session profiles")
        queue(p1);test:AddPlayers(1)
        local p2=untilTrue(function() for p in ready do if p~=p1 then return p end end end,55,"second session client")
        untilTrue(function() return p2:GetAttribute("InventoryReady") and p2:GetAttribute("ProgressionReady") end,15,"second session profiles")
        queue(p2)
        local wins={0,0}
        for game=1,11 do
            local a,b=waitPhase(p1,"Playing"),waitPhase(p2,"Playing")
            assert(a.session.game==game and b.session.game==game and a.session.played==game-1)
            assert(a.sessionVisible and b.sessionVisible)
            local winner=game%2==1 and p1 or p2
            local seat=read(winner).seat
            request(winner,"sessionWin")
            a,b=waitPhase(p1,"Results"),waitPhase(p2,"Results")
            wins[seat]+=1
            for _,view in {a,b} do
                assert(view.session.played==game and view.session.wins[1]==wins[1] and view.session.wins[2]==wins[2])
                assert(view.sessionWins[1]==tostring(wins[1]) and view.sessionWins[2]==tostring(wins[2]))
            end
            note(("Match %d / 11: both clients show %d-%d"):format(game,wins[1],wins[2]))
            if game<11 then
                assert(a.rematchVisible and b.rematchVisible)
                request(p1,"vote");request(p2,"vote")
            else
                assert(a.session.complete and b.session.complete and not a.rematchVisible and not b.rematchVisible)
                assert(a.sessionMatch=="SESSION COMPLETE" and b.sessionMatch=="SESSION COMPLETE")
                request(p1,"forceRematch");request(p2,"forceRematch");task.wait(.3)
                assert(read(p1).round==a.round and read(p2).phase=="Results","Forged votes started match 12")
            end
        end
        untilTrue(function()
            return read(p1).phase=="Lobby" and read(p2).phase=="Lobby" and p1.Character and p2.Character
        end,40,"automatic lobby return after match eleven")
        note("Final rematch buttons hid, forged votes were rejected, and both characters returned to the lobby automatically")
        queue(p1);queue(p2)
        local fresh=waitPhase(p1,"Playing")
        assert(fresh.session.played==0 and fresh.session.game==1 and fresh.session.wins[1]==0 and fresh.session.wins[2]==0)
        note("Queueing again created a fresh 0-0 session at match 1 / 11")
        Match.new=original
    end
    local function sideDuels()
        local Match=require(game.ServerScriptService.NOVA.Match)
        local original=Match.new
        Match.new=function(map,cfg,choose,party)
            local tuned=table.clone(cfg);tuned.Countdown=.25;tuned.MapRollDuration=.5;tuned.SessionReturnDelay=15
            return original(map,tuned,choose,party)
        end
        local party=test:GetTestArgs()=="NOVA/side-duel-invite"
        local function view(p) return request(p,"sideDuelState") end
        local function phase(p,name)
            return untilTrue(function()
                local snapshot=view(p)
                return snapshot.phase==name and (name~="Results" or snapshot.resultsReady) and snapshot
            end,15,name)
        end
        local function prepare(p)
            untilTrue(function()
                return p.Character and p:GetAttribute("InventoryReady") and p:GetAttribute("ProgressionReady")
            end,20,"lobby profiles")
            assert(request(p,"skipTutorial"))
        end
        local function stand(p,pad)
            p.Character:PivotTo(CFrame.new(pad.Position+Vector3.new(0,3.8,0)))
        end
        local regular=untilTrue(function() return next(ready) end,45,"first client")
        prepare(regular)
        stand(regular,workspace.NOVALobby.QueuePad)
        local publicRoom=phase(regular,"Waiting").lobby
        test:AddPlayers(2)
        local pair=untilTrue(function()
            local found={}
            for p in ready do if p~=regular then table.insert(found,p) end end
            if #found==2 then return found end
        end,55,"direct-duel clients")
        local left,right=table.unpack(pair)
        for _,p in pair do prepare(p) end
        local stations=workspace.NOVALobby.SideDuels
        assert(#stations:GetChildren()==4)
        for i=1,4 do
            local sign=stations[("Station%02d"):format(i)].Monitor.Matchup.Title.Text
            assert(sign:find(i>=3 and "PARTY GAMES 1V1" or "DIRECT 1V1",1,true))
        end
        local first,second=stations.Station01,stations.Station02
        if party then first,second=stations.Station03,stations.Station04 end
        stand(left,first.Blue.Pad)
        stand(right,second.Red.Pad)
        untilTrue(function()
            return first.Blue.LightRing.Material==Enum.Material.Neon and second.Red.LightRing.Material==Enum.Material.Neon
        end,5,"pads show occupancy")
        task.wait(2)
        assert(left.Character and right.Character and view(regular).phase=="Waiting","Different stations must not pair")
        if party then
            untilTrue(function() return request(right,"sideDuelInvite")==left.DisplayName end,6,"waiting opponent popup")
            assert(request(right,"sideDuelInviteTitle")=="PARTY GAMES 1V1")
            assert(request(regular,"sideDuelInvite")=="","Regular queue showed a direct-duel invite")
            local offset=workspace.NOVALobby.Floor.CFrame.RightVector*10+Vector3.new(0,3.8,0)
            left.Character:PivotTo(CFrame.new(first.Blue.Pad.Position+offset))
            untilTrue(function() return request(right,"sideDuelInvite")=="" end,6,"invite clears after leaving pad")
            assert(request(right,"sideDuelTryStaleInvite",{station=3,userId=left.UserId})==true,"Accepted an expired invite")
            right.Character:PivotTo(CFrame.new(second.Red.Pad.Position+offset))
            stand(left,first.Blue.Pad)
            untilTrue(function() return request(right,"sideDuelInvite")==left.DisplayName end,6,"new invite after returning to pad")
            request(right,"sideDuelJoin")
            note("Invite showed the waiting player, expired off the pad, and paired through the Join button")
        else
            stand(right,first.Red.Pad)
        end
        local a,b=phase(left,"Playing"),phase(right,"Playing")
        assert(a.lobby==b.lobby and a.lobby~=publicRoom and a.session.limit==11 and b.session.limit==11)
        assert(a.party==party and b.party==party and (not party or a.modifier and a.modifier==b.modifier))
        assert(a.players[1].uid==left.UserId and a.players[2].uid==right.UserId and view(regular).phase=="Waiting")
        assert(first.Blue.LightRing.Material~=Enum.Material.Neon and first.Red.LightRing.Material~=Enum.Material.Neon)
        assert(second.Red.LightRing.Material~=Enum.Material.Neon,"Stepping off did not clear the other station")
        local directRoom=a.lobby
        local matches=party and 2 or 11
        for game=1,matches do
            assert(a.lobby==directRoom and b.lobby==directRoom and a.session.game==game and b.session.game==game)
            local modifier=a.modifier
            request(left,"sessionWin")
            a,b=phase(left,"Results"),phase(right,"Results")
            assert(a.session.played==game and b.session.played==game and a.session.wins[1]==game and b.session.wins[1]==game)
            assert(a.session.complete==(game==11) and b.session.complete==(game==11))
            assert(a.rematch==(game<11) and b.rematch==(game<11))
            note(("Direct %s match %d: both clients show %d-0"):format(party and "Party Games" or "1v1",game,game))
            if game<matches then
                request(left,"vote");request(right,"vote")
                a,b=phase(left,"Playing"),phase(right,"Playing")
                if party then assert(a.modifier and a.modifier~=modifier and a.modifier==b.modifier) end
            end
        end
        if party then
            request(left,"leave")
            local joined=phase(left,"Playing")
            assert(joined.party and joined.lobby~=directRoom and joined.session.played==0)
            assert(phase(right,"Playing").lobby==joined.lobby and view(regular).phase=="Waiting")
            note("Leaving a direct Party Games session hands both rivals to the Party Games queue")
        else
            request(left,"forceRematch");request(right,"forceRematch")
            assert(view(left).round==a.round and view(right).phase=="Results","Votes started match 12")
            request(left,"leave")
            local joined=phase(left,"Playing")
            assert(joined.lobby==publicRoom and joined.session.limit==11)
            local timed=untilTrue(function()
                local snapshot=view(right)
                return snapshot.phase=="Waiting" and snapshot.lobby~=directRoom and snapshot
            end,20,"automatic public queue handoff")
            assert(timed.session.played==0 and not right.Character)
            note("Final votes were blocked and both manual and timed handoffs used the Standard queue")
        end
        Match.new=original
    end
    local function party()
        local p1=untilTrue(function() return next(ready) end,45,"party pad client")
        local function prepare(p)
            untilTrue(function() return p:GetAttribute("InventoryReady") and p.Character end,15,"party profile")
            assert(request(p,"skipTutorial"))
            untilTrue(function() return p:GetAttribute("LobbyPlayReady") end,10,"party access")
        end
        prepare(p1)
        local lobby=workspace.NOVALobby
        assert(not lobby:FindFirstChild("HighScorePractice") and #lobby.StatsLeaderboards:GetChildren()==4)
        p1.Character:PivotTo(CFrame.new(lobby.PartyGames.PartyPad.Position+Vector3.new(0,4,0)))
        untilTrue(function() return not p1.Character end,6,"party pad")
        test:AddPlayers(1)
        local p2=untilTrue(function() for p in ready do if p~=p1 then return p end end end,55,"party menu client")
        prepare(p2)
        assert(request(p2,"partyQueue"))
        local function phase(p,name)
            return untilTrue(function()
                local s=request(p,"partyState")
                return s.phase==name and s
            end,15,name)
        end
        local a,b=phase(p1,"Selecting"),phase(p2,"Selecting")
        local rule=require(shared.PartyModes).list[a.modifier]
        assert(a.party and b.party and a.lobby==b.lobby and a.map==b.map and a.modifier==b.modifier)
        assert(a.rolling and b.rolling and a.selection==rule.title and b.selection==rule.title)
        note("Party pad and Play paired both clients on "..a.map.." with "..rule.title)
        for _,p in {p1,p2} do
            untilTrue(function() return request(p,"faceoff")==a.round end,9,"face-off")
        end
        note("Both clients showed the same two names and career records after the reels")
        for _,p in {p1,p2} do assert(not phase(p,"Countdown").introVisible) end
        for _,p in {p1,p2} do
            local s=phase(p,"Playing")
            assert(s.rule==rule.title and s.hp==(rule.health or require(shared.Config).Health))
        end
        request(p1,"sessionWin")
        local function partySaved(p,round)
            local profile=request(p,"batchProfile")
            if #(profile.quests.partyReceipts or {})~=round then return false end
            local stats=profile.stats
            local wins=p==p1 and round or 0
            assert(stats.matchesPlayed==round and stats.wins==wins and stats.losses==round-wins)
            assert(stats.currentWinStreak==wins and stats.longestWinStreak==wins)
            assert(p:GetAttribute("WinStreak")==wins)
            return true
        end
        for _,p in {p1,p2} do
            local s=phase(p,"Results")
            assert(s.result==1 and s.xp>0)
            assert(s.impact and s.replay and s.title==(p==p1 and "VICTORY" or "DEFEAT"))
            untilTrue(function() return partySaved(p,1) end,6,"first Party result")
        end
        for _,p in {p1,p2} do
            untilTrue(function()
                local s=request(p,"partyState")
                return s.complete and not s.replay
            end,9,"final-shot replay and result slam")
        end
        note("Both clients replayed the final hit, showed opposite results and cleared the replay")
        note("Party win awarded XP and updated both career records")
        request(p1,"forceRematch");request(p2,"forceRematch")
        local c,d=phase(p1,"Selecting"),phase(p2,"Selecting")
        assert(c.round==2 and d.round==2 and c.modifier~=a.modifier and c.modifier==d.modifier and c.map==d.map)
        note("Both clients rerolled the same new modifier on rematch")
        for _,p in {p1,p2} do
            untilTrue(function() return request(p,"faceoff")==c.round end,9,"rematch face-off")
        end
        phase(p1,"Playing")
        request(p1,"sessionWin")
        for _,p in {p1,p2} do
            untilTrue(function() return partySaved(p,2) end,9,"rematch Party result")
        end
        note("Both Party rounds counted once for quests and stats, with a two-win streak")
    end
    local driver=({["NOVA/party"]=party,["NOVA/batch1"]=batch,["NOVA/batch-stress"]=stress,["NOVA/stats"]=stats,["NOVA/session"]=session,
        ["NOVA/side-duels"]=sideDuels,["NOVA/side-duel-invite"]=sideDuels})[test:GetTestArgs()] or exercise
    local ok,err=xpcall(driver,debug.traceback)
    if not ok then note(tostring(err)) end
    test:EndTest({passed=ok,observations=log})
end
