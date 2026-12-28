local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local shared = game.ReplicatedStorage:WaitForChild("NOVA")
local Config = require(shared.Config)
local Maps = require(shared.Map1)
local map = Maps.active()
local progression=require(script.Parent.ProgressionService).new()
local inventory=require(script.Parent.InventoryService).new()
local Pass=require(shared.BattlePass)
local CrateDrop=require(shared.CrateDrop)
local Bots=require(shared.Bots)
local function recordStats(player,sim,outcome,seat,opponentStreak)
    local body=sim.bodies[seat]
    -- Returns the quest rows this result moved, for the results screen.
    return inventory:recordStats(player,{key=("%s/%d/%d/%d"):format(inventory.session,sim.roomId,sim.round,player.UserId),
        party=sim.party==true,mapId=sim.map.id,mapName=sim.map.title or sim.map.id,outcome=outcome,shots=body.acceptedShots or 0,hits=body.hits or 0,
        flawless=outcome=="win" and sim.reason=="Elimination" and body.hp==sim.cfg.Health,
        opponentStreak=opponentStreak,time=os.time()})
end
inventory.questXP=function(player,amount) return progression:grant(player,amount,"Quest rewards") end
progression.passClaimed=function(player)
    local record=inventory.records[player]
    return record and record.data and record.data.passes[Pass.Id].free
end
inventory.passChanged=function(player) progression:publish(player) end
local lobbies
lobbies = require(script.Parent.Lobbies).new(map,Config,Maps.choose,function(sim)
    -- Bot duels pay XP by difficulty and roll for crates at half chance.
    local bot=sim.botDuel==true
    local opponentStreak
    if not bot and sim.winner~=0 and sim.reason=="Elimination" then
        -- The losing seat may be recorded first, which resets its streak.
        opponentStreak=inventory:winStreak(sim.seats[3-sim.winner])
    end
    for i,p in sim.seats do
        if Bots.is(p) then continue end
        if sim.tutorial then inventory:finishTutorialDuel(p) end
        if not bot then
            local won=sim.winner==i
            local outcome=sim.winner==0 and "draw" or won and "win" or "loss"
            sim.questRecaps[i]=recordStats(p,sim,outcome,i,won and opponentStreak or nil)
        end
        if sim.tournament then continue end
        local opponent=sim.seats[3-i]
        local botLevel=Bots.is(opponent) and opponent.level or nil
        local outcome=CrateDrop.outcome(sim.winner,sim.reason,i)
        if bot and (not botLevel or outcome~="win") then outcome=nil end
        local results=sim.chestResults
        if outcome and not results[i] then
            local key=("%s/%d/%d/%d"):format(inventory.session,sim.roomId,sim.round,p.UserId)
            local result={key=key,status="Reward saving",outcome=outcome,bot=bot or nil,
                chance=inventory:crateChance(p)*(bot and Bots.CrateChanceScale or 1)}
            results[i]=result
            inventory:awardMatch(p,key,os.time()+86400,outcome,function(status,receipt)
                result.status=status;result.receipt=receipt
                if sim.chestResults==results then lobbies.dirty[sim.roomId]=true end
            end,botLevel)
        end
        sim.rewards[i],sim.xpRecaps[i]=progression:award(p,sim.winner==i,inventory:boostActive(p,"xp"),botLevel)
    end
end)
lobbies.tournamentEvent=function(p,id,event)
    inventory:recordStats(p,{key=("%s/cup/%d/%s/%d"):format(inventory.session,id,event,p.UserId),tournament=event})
end
local LobbyWorld = require(script.Parent.LobbyWorld)
local world = LobbyWorld.ensure()
local SideDuelWorld=require(script.Parent.SideDuelWorld)
local sideDuels=SideDuelWorld.build(world)
require(script.Parent.SeasonCrateStand).ensure(world)
local botWorld,partyWorld=require(script.Parent.DuelPads).ensure(world)
progression.canPrestige=function(p) return not lobbies.membership[p] end
inventory.canUse=progression.canPrestige
inventory.canUseResultToken=function(player)
    local entry=lobbies.membership[player]
    return entry and entry.room.sim.phase=="Results"
end
inventory.currentPrestige=function(p) return progression:view(p) end
inventory.savedPrestige=function(p) return progression:savedRank(p) end
local shop=require(script.Parent.ShopService).new(inventory)
require(script.Parent.BattlePassService)(inventory,shop)
require(script.Parent.PromoService).new(inventory)
local statsBoards=require(script.Parent.StatsWorld).ensure(world)
local statsLeaderboards=require(script.Parent.StatsLeaderboards).new(statsBoards)
inventory.statsChanged=function(player,stats) statsLeaderboards:submit(player,stats) end
local status,partyStatus=require(script.Parent.PadBanners)(world,#Maps.pool())
if Run:IsStudio() then print(("[NOVA] Map rotation: %d maps"):format(#Maps.pool())) end
-- Characters exist only in the 3D lobby. Queued and dueling players use the 2D stage.
Players.CharacterAutoLoads = false

local function remote(name)
    local event = Instance.new("RemoteEvent")
    event.Name = name
    event.Parent = shared
    return event
end
local state = remote("State")
local input = remote("Input")
local sideDuelInvite=Instance.new("RemoteFunction")
sideDuelInvite.Name="SideDuelInvite"
for i,station in sideDuels do sideDuelInvite:SetAttribute("Station"..i.."Party",station.party) end
sideDuelInvite.Parent=shared
inventory.crateOpened=require(script.Parent.LobbyCrates).broadcast(world,remote("LobbyCrates"),inventory.canUse)
local function broadcast(room)
    local sim=room.sim
    -- State is reliable and ordered. Send bracket changes once, outside the 60 Hz combat stream.
    local bracket=room.bracket~=room.sentBracket and room.bracket or nil
    local snap = {bracket=bracket,lobby=room.id,tutorial=sim.tutorial,party=sim.party,modifier=sim.modifier,bulletRadius=sim.cfg.BulletRadius,private=room.private,sideDuel=room.sideDuel,botDuel=sim.botDuel==true,phase=sim.phase,round=sim.round,mapId=sim.map.id,tick=sim.stepNumber,ends=workspace:GetServerTimeNow()+sim.count,
        winner=sim.winner,reason=sim.reason,players={},shots={},maxHP=sim.cfg.Health,session=sim:sessionView(workspace:GetServerTimeNow())}
    if sim.phase=="Results" and sim.reason=="Elimination" and sim.winner~=0 then snap.finalShot=sim.finalShot end
    for i=1,2 do
        local p,b = sim.seats[i],sim.bodies[i]
        local bot=Bots.is(p) and p.level or nil
        snap.players[i] = {uid=p and p.UserId,name=p and p.DisplayName,username=p and not bot and p.Name or nil,bot=bot,x=b.x,y=b.y,hp=b.hp,acceptedShots=b.acceptedShots or 0,vote=sim.votes[i] == true,
            winStreak=p and not bot and p:GetAttribute("WinStreak") or 0,
            record=sim.phase=="Selecting" and p and not bot and inventory:duelRecord(p) or nil,
            progression=p and progression:view(p),cosmetics=p and inventory:view(p),xpAward=sim.rewards[i],xpRecap=sim.xpRecaps[i],questRecap=sim.questRecaps[i]}
    end
    for i,b in sim.bullets do snap.shots[i]={b.id,b.x,b.y,b.seat,b.vx,b.vy} end
    for seat,p in sim.seats do
        if p.Parent==Players then
            local personal=table.clone(snap);personal.chest=sim.chestResults[seat]
            state:FireClient(p,personal)
        end
    end
    room.sentBracket=room.bracket
    if Run:IsStudio() and sim.phase ~= room.lastPhase then
        room.lastPhase = sim.phase
        print(("[NOVA] Lobby %d / Round %d / %s"):format(room.id,sim.round,sim.phase))
    end
end

local function flush()
    for id in lobbies.dirty do
        local room=lobbies.rooms[id]
        if room then broadcast(room) end
    end
    table.clear(lobbies.dirty)
end

local function spawnInLobby(p)
    if p.Parent==Players and not lobbies.membership[p] then p:LoadCharacter() end
end
local awaitingClient={}
local function track(p)
    awaitingClient[p]=true
    task.spawn(function() progression:load(p) end)
    task.spawn(function() inventory:load(p) end)
    p.CharacterAdded:Connect(function(character)
        character:WaitForChild("Humanoid").Died:Connect(function()
            task.wait(3)
            if p.Character==character then spawnInLobby(p) end
        end)
    end)
    -- Wait for the client's State listener before starting the timed map reel.
    while p.Parent==Players and (awaitingClient[p] or not inventory:ready(p)) do task.wait(.1) end
    if p.Parent~=Players then return end
    if inventory:needsTutorialDuel(p) and not (Run:IsStudio() and shared:FindFirstChild("AcceptanceProbe")) then
        while p.Parent==Players and not (progression:ready(p) and inventory:ready(p)) do task.wait(.1) end
        if p.Parent~=Players then return end
        lobbies:joinTutorial(p)
        flush()
    else
        state:FireClient(p,{phase="Lobby"})
        spawnInLobby(p)
    end
end
Players.PlayerAdded:Connect(track)
for _,p in Players:GetPlayers() do task.spawn(track,p) end

local function removeCharacter(p)
    local character=p.Character
    p.Character=nil
    if character then character:Destroy() end
end
local function canEnterFromLobby(p)
    if p.Parent~=Players or lobbies.membership[p] then return false end
    local character=p.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    return humanoid~=nil and humanoid.Health>0 and character:FindFirstChild("HumanoidRootPart")~=nil
        and inventory:canMoveInTutorial(p)==true and progression:ready(p) and inventory:ready(p)
end
local function enterQueue(p,party)
    if not canEnterFromLobby(p) then return false end
    lobbies:join(p,party)
    removeCharacter(p)
    flush()
    return true
end
local function enterBots(p)
    if not canEnterFromLobby(p) then return false end
    lobbies:joinPrivate(p)
    removeCharacter(p)
    flush()
    return true
end
local function enterSideDuel(left,right,party)
    if not lobbies:joinSideDuel(left,right,party) then return false end
    removeCharacter(left)
    removeCharacter(right)
    flush()
    return true
end
local function returnToLobby(p)
    lobbies:remove(p)
    state:FireClient(p,{phase="Lobby"})
    flush()
    spawnInLobby(p)
end

lobbies.sessionEnded=function(p,sideDuel,party)
    if p.Parent~=Players then return end
    if sideDuel then
        lobbies:join(p,party)
        return
    end
    state:FireClient(p,{phase="Lobby"})
    task.spawn(spawnInLobby,p)
end

local function enterTournament(p)
    if not canEnterFromLobby(p) or not lobbies:joinTournament(p) then return false end
    removeCharacter(p)
    flush()
    return true
end
local playModes={tournament=enterTournament,bots=enterBots,duels=enterQueue,party=function(p) return enterQueue(p,true) end}
local lobbyPlay=Instance.new("RemoteFunction")
lobbyPlay.Name="LobbyPlay"
lobbyPlay.OnServerInvoke=function(p,mode)
    local enter=type(mode)=="string" and playModes[mode]
    if not enter then return false end
    return enter(p)
end
lobbyPlay.Parent=shared
-- Queue anyone standing on the pad and keep the sign's counts current.
local nextInviteRequest={}

sideDuelInvite.OnServerInvoke=function(p,index,userId)
    local station=type(index)=="number" and index%1==0 and sideDuels[index]
    if not station or type(userId)~="number" or userId==p.UserId then return false end
    local attr="Station"..index
    if sideDuelInvite:GetAttribute(attr)~=userId or not canEnterFromLobby(p) then return false end
    local now=os.clock()
    if now<(nextInviteRequest[p] or 0) then return false end
    nextInviteRequest[p]=now+.5
    local candidates={}
    for _,candidate in Players:GetPlayers() do
        if canEnterFromLobby(candidate) then table.insert(candidates,candidate) end
    end
    local opponent,seat=SideDuelWorld.waitingPlayer(station,candidates)
    if not opponent or opponent.UserId~=userId then return false end
    local left,right=opponent,p
    if seat==2 then left,right=p,opponent end
    if not enterSideDuel(left,right,station.party) then return false end
    sideDuelInvite:SetAttribute(attr,nil)
    return true
end

local tutorialAnchors={}
local function setTutorialAnchor(player,locked)
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local anchored=tutorialAnchors[player]
    if anchored and (anchored~=root or not locked) then
        if anchored.Parent then anchored.Anchored=false end
        tutorialAnchors[player]=nil
    end
    if locked and root and not root.Anchored then
        root.Anchored=true
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
        tutorialAnchors[player]=root
    end
end
local scanElapsed=0
Run.Heartbeat:Connect(function(dt)
    scanElapsed+=dt
    if scanElapsed<0.1 then return end
    scanElapsed=0
    local sideCandidates={}
    for _,p in Players:GetPlayers() do
        local inLobby=not lobbies.membership[p]
        local canWalk=inventory:canMoveInTutorial(p)
        setTutorialAnchor(p,inLobby and canWalk==false)
        if inLobby and canWalk then
            if LobbyWorld.onPad(partyWorld,p.Character,"PartyPad",9) then enterQueue(p,true)
            elseif LobbyWorld.onPad(botWorld,p.Character,"BotPad",9) then enterBots(p)
            elseif LobbyWorld.onPad(world,p.Character) then enterQueue(p) end
        end
        local eligible=canEnterFromLobby(p)
        if eligible then table.insert(sideCandidates,p) end
        if p:GetAttribute("LobbyPlayReady")~=eligible then p:SetAttribute("LobbyPlayReady",eligible) end
    end
    SideDuelWorld.update(sideDuels,sideCandidates,workspace:GetServerTimeNow(),enterSideDuel)
    for i,station in sideDuels do
        local waiting=SideDuelWorld.waitingPlayer(station)
        local userId=waiting and waiting.UserId or nil
        local attr="Station"..i
        if sideDuelInvite:GetAttribute(attr)~=userId then sideDuelInvite:SetAttribute(attr,userId) end
    end
    local queued,live,partyQueued,partyLive=0,0,0,0
    for _,room in lobbies.rooms do
        if room.private then continue end
        local sim=room.sim
        if sim.seats[1] and sim.seats[2] and not sim.botDuel then
            if sim.party then partyLive+=1 else live+=1 end
        elseif sim.botDuel or sim.phase=="Waiting" then
            if sim.party then partyQueued+=1 else queued+=1 end
        end
    end
    local format="%d QUEUED   /   %d LIVE"
    status.Text=format:format(queued,live)
    partyStatus.Text=format:format(partyQueued,partyLive)
end)

Players.PlayerRemoving:Connect(function(p)
    awaitingClient[p]=nil
    nextInviteRequest[p]=nil
    tutorialAnchors[p]=nil
    local entry=lobbies.membership[p]
    if entry and not entry.room.cup and entry.room.sim.phase=="Playing" and not entry.room.sim.botDuel then recordStats(p,entry.room.sim,"loss",entry.seat) end
    lobbies:remove(p)
    flush()
    inventory:remove(p)
    progression:remove(p)
end)
input.OnServerEvent:Connect(function(p,kind,lobbyId,round,a,b)
    if p.Parent~=Players then return end
    if kind=="ready" then awaitingClient[p]=nil;return end
    local entry=lobbies.membership[p]
    if not entry or entry.room.id~=lobbyId or entry.room.sim.round~=round then return end
    local phase=entry.room.sim.phase
    if kind == "leave" and (phase == "Results" or phase == "Waiting") then
        if entry.room.cup and entry.room.cup.started then return end
        if entry.room.sideDuel then
            lobbies:remove(p)
            lobbies:join(p,entry.room.sim.party)
            flush()
        else
            returnToLobby(p)
        end
    else
        lobbies:intent(p,lobbyId,round,kind,a,b)
        flush()
    end
end)

if Run:IsStudio() then
    local controls = remote("StudioControls")
    local ranges = {Speed={2,22},Jump={8,42},Gravity={14,85},Launch={15,55},BulletSpeed={5,65}}
    controls.OnServerEvent:Connect(function(p,action,key,value)
        local entry=lobbies.membership[p]
        if not entry then return end
        local room=entry.room
        local sim=room.sim
        local function notify(...)
            for _,other in sim.seats do if not Bots.is(other) then controls:FireClient(other,...) end end
        end
        if action == "set" and ranges[key] and type(value)=="number" and value==value then
            sim.cfg[key]=math.clamp(value,unpack(ranges[key]))
            notify("tuned",key,sim.cfg[key])
        elseif action == "lane" and sim.phase == "Playing" then
            local left,right,y=sim:duelLane()
            if not left then return end
            table.clear(sim.bullets)
            for i,b in sim.bodies do
                b.x,b.y,b.vy,b.axis,b.jump,b.pad,b.grounded,b.jumpHeld = i==1 and left or right,y,0,0,false,false,true,false
            end
            notify("lane")
            broadcast(room)
        end
    end)
end

local accumulator,sendElapsed=0,0
Run.Heartbeat:Connect(function(dt)
    accumulator += math.min(dt,0.25)
    sendElapsed += dt
    while accumulator >= Config.Step do
        lobbies:step(Config.Step)
        accumulator -= Config.Step
    end
    if sendElapsed>=1/Config.SnapshotRate then
        sendElapsed=0
        for id,room in lobbies.rooms do
            if room.sim.phase=="Playing" then lobbies.dirty[id]=true end
        end
    end
    flush()
end)
