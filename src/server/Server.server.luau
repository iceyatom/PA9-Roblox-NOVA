local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local shared = game.ReplicatedStorage:WaitForChild("NOVA")
local Config = require(shared.Config)
local Maps = require(shared.Map1)
local map = Maps.active()
local progression=require(script.Parent.ProgressionService).new()
local inventory=require(script.Parent.InventoryService).new()
local CrateDrop=require(shared.CrateDrop)
local Bots=require(shared.Bots)
local function recordStats(player,sim,outcome,seat)
    local body=sim.bodies[seat]
    -- Returns the quest rows this result moved, for the results screen.
    return inventory:recordStats(player,{key=("%s/%d/%d/%d"):format(inventory.session,sim.roomId,sim.round,player.UserId),
        mapId=sim.map.id,mapName=sim.map.title or sim.map.id,outcome=outcome,shots=body.acceptedShots or 0,hits=body.hits or 0,
        flawless=outcome=="win" and sim.reason=="Elimination" and body.hp==sim.cfg.Health,time=os.time()})
end
inventory.questXP=function(player,amount) return progression:grant(player,amount,"Quest rewards") end
local lobbies
lobbies = require(script.Parent.Lobbies).new(map,Config,Maps.choose,function(sim)
    -- Bot duels pay XP by difficulty and roll for crates at half chance.
    local bot=sim.botDuel==true
    for i,p in sim.seats do
        if Bots.is(p) then continue end
        inventory:finishTutorial(p)
        if not bot then sim.questRecaps[i]=recordStats(p,sim,sim.winner==0 and "draw" or sim.winner==i and "win" or "loss",i) end
        local outcome=CrateDrop.outcome(sim.winner,sim.reason,i)
        if bot and outcome~="win" then outcome=nil end
        local results=sim.chestResults
        if outcome and not results[i] then
            local key=("%s/%d/%d/%d"):format(inventory.session,sim.roomId,sim.round,p.UserId)
            local result={key=key,status="Reward saving",outcome=outcome,bot=bot or nil,
                chance=inventory:crateChance(p)*(bot and Bots.CrateChanceScale or 1)}
            results[i]=result
            inventory:awardMatch(p,key,os.time()+86400,outcome,function(status,receipt)
                result.status=status;result.receipt=receipt
                if sim.chestResults==results then lobbies.dirty[sim.roomId]=true end
            end,bot)
        end
        local opponent=sim.seats[3-i]
        local botLevel=Bots.is(opponent) and opponent.level or nil
        sim.rewards[i],sim.xpRecaps[i]=progression:award(p,sim.winner==i,inventory:boostActive(p,"xp"),botLevel)
    end
end)
local LobbyWorld = require(script.Parent.LobbyWorld)
local world = LobbyWorld.ensure()
local SideDuelWorld=require(script.Parent.SideDuelWorld)
local sideDuels=SideDuelWorld.build(world)
require(script.Parent.SeasonCrateStand).ensure(world)
local practiceWorld=require(script.Parent.PracticeWorld).ensure(world)
local botWorld=require(script.Parent.BotWorld).ensure(world)
local practice=require(script.Parent.Practice).new()
progression.canPrestige=function(p) return not lobbies.membership[p] and not practice.sessions[p] end
inventory.canUse=progression.canPrestige
inventory.canUseResultToken=function(player)
    local entry=lobbies.membership[player]
    return entry and entry.room.sim.phase=="Results"
end
inventory.currentPrestige=function(p) return progression:view(p) end
inventory.savedPrestige=function(p) return progression:savedRank(p) end
require(script.Parent.ShopService).new(inventory)
local leaderboard=require(script.Parent.PracticeLeaderboard).new(practiceWorld.Leaderboard)
local statsBoards=require(script.Parent.StatsWorld).ensure(world,practiceWorld.Leaderboard)
local statsLeaderboards=require(script.Parent.StatsLeaderboards).new(statsBoards)
inventory.statsChanged=function(player,stats) statsLeaderboards:submit(player,stats) end
local signKicker = world:FindFirstChild("Kicker",true)
if signKicker then signKicker.Text = ("%d MAPS IN RANDOM ROTATION"):format(#Maps.pool()) end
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
local practiceState=remote("PracticeState")
local practiceInput=remote("PracticeInput")
local sideDuelInvite=Instance.new("RemoteFunction")
sideDuelInvite.Name="SideDuelInvite"
sideDuelInvite.Parent=shared
inventory.crateOpened=require(script.Parent.LobbyCrates).broadcast(world,remote("LobbyCrates"),inventory.canUse)
local function sendPractice(p,s)
    if p.Parent~=Players then return end
    practiceState:FireClient(p,{id=s.id,phase=s.phase,starts=s.starts,ends=s.ends,score=s.score,
        best=leaderboard.best[p.UserId],saveStatus=s.saveStatus})
end
leaderboard.updated=function(uid,status)
    for p,s in practice.sessions do
        if p.UserId==uid and s.phase=="Results" then s.saveStatus=status; sendPractice(p,s) end
    end
end
local function broadcast(room)
    local sim=room.sim
    local snap = {lobby=room.id,private=room.private,sideDuel=room.sideDuel,botDuel=sim.botDuel==true,phase=sim.phase,round=sim.round,mapId=sim.map.id,tick=sim.stepNumber,ends=workspace:GetServerTimeNow()+sim.count,
        winner=sim.winner,reason=sim.reason,players={},shots={},maxHP=sim.cfg.Health,session=sim:sessionView(workspace:GetServerTimeNow())}
    for i=1,2 do
        local p,b = sim.seats[i],sim.bodies[i]
        local bot=Bots.is(p) and p.level or nil
        snap.players[i] = {uid=p and p.UserId,name=p and p.DisplayName,username=p and not bot and p.Name or nil,bot=bot,x=b.x,y=b.y,hp=b.hp,acceptedShots=b.acceptedShots or 0,vote=sim.votes[i] == true,
            winStreak=p and not bot and p:GetAttribute("WinStreak") or 0,
            progression=p and progression:view(p),cosmetics=p and inventory:view(p),xpAward=sim.rewards[i],xpRecap=sim.xpRecaps[i],questRecap=sim.questRecaps[i]}
    end
    for i,b in sim.bullets do snap.shots[i]={b.id,b.x,b.y,b.seat,b.vx,b.vy} end
    for seat,p in sim.seats do
        if p.Parent==Players then
            local personal=table.clone(snap);personal.chest=sim.chestResults[seat]
            state:FireClient(p,personal)
        end
    end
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
    if p.Parent==Players and not lobbies.membership[p] and not practice.sessions[p] then p:LoadCharacter() end
end
local function track(p)
    task.spawn(function() progression:load(p) end)
    task.spawn(function() inventory:load(p) end)
    p.CharacterAdded:Connect(function(character)
        character:WaitForChild("Humanoid").Died:Connect(function()
            task.wait(3)
            if p.Character==character then spawnInLobby(p) end
        end)
    end)
    spawnInLobby(p)
end
Players.PlayerAdded:Connect(track)
for _,p in Players:GetPlayers() do task.spawn(track,p) end

local function removeCharacter(p)
    local character=p.Character
    p.Character=nil
    if character then character:Destroy() end
end
local function canEnterFromLobby(p)
    if p.Parent~=Players or lobbies.membership[p] or practice.sessions[p] then return false end
    local character=p.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    return humanoid~=nil and humanoid.Health>0 and character:FindFirstChild("HumanoidRootPart")~=nil
        and inventory:canMoveInTutorial(p)==true and progression:ready(p) and inventory:ready(p)
end
local function enterQueue(p)
    if not canEnterFromLobby(p) then return false end
    lobbies:join(p)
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
local function enterSideDuel(left,right)
    if not lobbies:joinSideDuel(left,right) then return false end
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

lobbies.sessionEnded=function(p,sideDuel)
    if p.Parent~=Players then return end
    if sideDuel then
        lobbies:join(p)
        return
    end
    state:FireClient(p,{phase="Lobby"})
    task.spawn(spawnInLobby,p)
end

local function enterPractice(p)
    if not canEnterFromLobby(p) then return false end
    local s=practice:start(p,workspace:GetServerTimeNow())
    removeCharacter(p)
    sendPractice(p,s)
    return true
end
local playModes={bots=enterBots,duels=enterQueue,practice=enterPractice}
local lobbyPlay=Instance.new("RemoteFunction")
lobbyPlay.Name="LobbyPlay"
lobbyPlay.OnServerInvoke=function(p,mode)
    local enter=type(mode)=="string" and playModes[mode]
    if not enter then return false end
    return enter(p)
end
lobbyPlay.Parent=shared
practiceInput.OnServerEvent:Connect(function(p,kind,id,sequence)
    local s=practice.sessions[p]
    if not s or s.id~=id or p.Parent~=Players then return end
    if kind=="fire" then
        if practice:fire(p,id,sequence,workspace:GetServerTimeNow()) then sendPractice(p,s) end
    elseif kind=="leave" then
        practice:remove(p)
        practiceState:FireClient(p,{phase="Lobby"})
        spawnInLobby(p)
    elseif kind=="retry" and s.phase=="Results" then
        sendPractice(p,practice:start(p,workspace:GetServerTimeNow()))
    end
end)

-- Queue anyone standing on the pad and keep the sign's counts current.
local status=world:FindFirstChild("Status",true)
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
    if not enterSideDuel(left,right) then return false end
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
        local inLobby=not lobbies.membership[p] and not practice.sessions[p]
        local canWalk=inventory:canMoveInTutorial(p)
        setTutorialAnchor(p,inLobby and canWalk==false)
        if inLobby and canWalk then
            if LobbyWorld.onPad(practiceWorld,p.Character,"PracticePad",9) then enterPractice(p)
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
    if status then
        local queued,live=0,0
        for _,room in lobbies.rooms do
            local seats=room.sim.seats
            if room.private then continue end
            if seats[1] and seats[2] and not room.sim.botDuel then live+=1
            elseif room.sim.botDuel or room.sim.phase=="Waiting" then queued+=1 end
        end
        status.Text=("%d QUEUED\n%d LIVE DUEL%s"):format(queued,live,live==1 and "" or "S")
    end
end)

Players.PlayerRemoving:Connect(function(p)
    nextInviteRequest[p]=nil
    tutorialAnchors[p]=nil
    practice:remove(p)
    local entry=lobbies.membership[p]
    if entry and entry.room.sim.phase=="Playing" and not entry.room.sim.botDuel then recordStats(p,entry.room.sim,"loss",entry.seat) end
    lobbies:remove(p)
    flush()
    inventory:remove(p)
    progression:remove(p)
end)
input.OnServerEvent:Connect(function(p,kind,lobbyId,round,a,b)
    if p.Parent~=Players then return end
    local entry=lobbies.membership[p]
    if not entry or entry.room.id~=lobbyId or entry.room.sim.round~=round then return end
    local phase=entry.room.sim.phase
    if kind == "leave" and (phase == "Results" or phase == "Waiting") then
        if entry.room.sideDuel then
            lobbies:remove(p)
            lobbies:join(p)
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
    practice:step(workspace:GetServerTimeNow(),sendPractice,function(p,s)
        s.saveStatus=leaderboard:submit(p,s.score)
        sendPractice(p,s)
    end)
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
