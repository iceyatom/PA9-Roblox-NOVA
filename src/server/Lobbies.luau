local Match=require(script.Parent.Match)
local Bots=require(game.ReplicatedStorage.NOVA.Bots)
local Tournament=require(script.Parent.Tournament)
local Lobbies={}
Lobbies.__index=Lobbies

function Lobbies.new(map,cfg,chooseMap,finished)
    return setmetatable({map=map,cfg=cfg,chooseMap=chooseMap,finished=finished,rooms={},membership={},nextId=0,dirty={}},Lobbies)
end

local function humans(sim)
    local count,who=0,nil
    for i=1,2 do
        local key=sim.seats[i]
        if key and not Bots.is(key) then count+=1;who=key end
    end
    return count,who
end
-- A room a real opponent can take: one player waiting alone, or fighting a bot
-- while still in the queue. Private bot-practice rooms never match.
local function loneWaiting(room)
    local sim=room.sim
    return not room.private and humans(sim)==1 and (sim.botDuel==true or sim.phase=="Waiting")
end

function Lobbies:joinTournament(player)
    return Tournament.join(self,player)
end

function Lobbies:join(player,party)
    party=party==true
    if self.membership[player] then return self.membership[player] end
    local target
    for _,room in self.rooms do
        if room.sim.party==party and loneWaiting(room) and (not target or room.id<target.id) then target=room end
    end
    if not target then target=self:create(false,party) end
    -- A real opponent ends a queue bot duel at once, with no result.
    target.sim:dropBot()
    local entry={room=target,seat=assert(target.sim:join(player))}
    self.membership[player]=entry
    self.dirty[target.id]=true
    return entry
end

function Lobbies:create(private,party)
    self.nextId+=1
    local room={id=self.nextId,private=private or nil,sim=Match.new(self.map,self.cfg,self.chooseMap,party)}
    room.sim.roomId=room.id
    room.sim.finished=self.finished
    self.rooms[room.id]=room
    return room
end

-- Bot practice from the lobby pad: a room outside matchmaking.
function Lobbies:joinPrivate(player)
    if self.membership[player] then return self.membership[player] end
    local room=self:create(true)
    local entry={room=room,seat=assert(room.sim:join(player))}
    self.membership[player]=entry
    self.dirty[room.id]=true
    return entry
end

-- Seat both participants before the first broadcast so no difficulty picker appears.
function Lobbies:joinTutorial(player)
    if self.membership[player] then return false end
    local entry=self:joinPrivate(player)
    local sim=entry.room.sim
    sim.tutorial=true
    sim.cfg.Countdown=self.cfg.TutorialCountdown
    assert(sim:setBot(entry.seat,"beginner"))
    return entry
end

function Lobbies:joinSideDuel(left,right,party)
    if left==right or self.membership[left] or self.membership[right] then return false end
    local room=self:create(true,party)
    room.sideDuel=true
    for _,player in {left,right} do
        self.membership[player]={room=room,seat=assert(room.sim:join(player))}
    end
    self.dirty[room.id]=true
    return true
end

function Lobbies:remove(player)
    local entry=self.membership[player]
    if not entry then return end
    self.membership[player]=nil
    local room=entry.room
    if room.cup then return room.cup:remove(player,entry) end
    room.sim:depart(entry.seat)
    if humans(room.sim)==0 then
        table.clear(room.sim.seats)
        self.rooms[room.id]=nil
        self.dirty[room.id]=nil
    elseif room.sideDuel and room.sim.phase=="Waiting" then
        self:closeSession(room)
    else
        self.dirty[room.id]=true
    end
    self:pairWaiting()
end

-- Keep completed duels reserved for their rematch decisions. Only Waiting rooms pair.
function Lobbies:pairWaiting()
    local queues={[true]={},[false]={}}
    for _,room in self.rooms do
        if loneWaiting(room) then table.insert(queues[room.sim.party],room) end
    end
    for _,waiting in queues do self:pairQueue(waiting) end
end

function Lobbies:pairQueue(waiting)
    table.sort(waiting,function(a,b) return a.id<b.id end)
    for i=1,#waiting-1,2 do
        local destination,source=waiting[i],waiting[i+1]
        destination.sim:dropBot();source.sim:dropBot()
        local player=source.sim.seats[1] or source.sim.seats[2]
        local entry=self.membership[player]
        source.sim:depart(entry.seat)
        entry.room=destination
        entry.seat=assert(destination.sim:join(player))
        self.rooms[source.id]=nil
        self.dirty[source.id]=nil
        self.dirty[destination.id]=true
    end
end

function Lobbies:intent(player,roomId,round,kind,a,b)
    local entry=self.membership[player]
    if not entry or entry.room.id~=roomId then return false end
    local room=entry.room
    if room.cup and (kind=="bot" or kind=="rematch") then return false end
    if room.sideDuel and kind=="bot" then return false end
    local accepted=room.sim:intent(entry.seat,round,kind,a,b)
    if accepted and (kind=="rematch" or kind=="bot") then
        if room.sideDuel and room.sim.phase=="Waiting" then self:closeSession(room)
        else self.dirty[room.id]=true end
        self:pairWaiting()
    end
    return accepted
end

-- Detach both seats before callbacks so neither can pair into another duel here.
function Lobbies:closeSession(room)
    local sim=room.sim
    local cancelled=room.sideDuel and sim.phase=="Waiting"
    if self.rooms[room.id]~=room or not (cancelled or sim.session.complete and sim.session.remaining<=0) then return false end
    local players={}
    for _,player in room.sim.seats do
        local entry=self.membership[player]
        if entry and entry.room==room then
            self.membership[player]=nil
            table.insert(players,player)
        end
    end
    self.rooms[room.id]=nil
    self.dirty[room.id]=nil
    table.clear(room.sim.seats)
    for _,player in players do
        if self.sessionEnded then self.sessionEnded(player,room.sideDuel,sim.party) end
    end
    return true
end

function Lobbies:step(dt)
    local expired={}
    for _,room in self.rooms do
        local old=room.sim.phase
        room.sim:step(dt)
        if room.sim.phase~=old then self.dirty[room.id]=true end
        if room.sim.phase=="Results" and (room.cup or room.sim.session.complete) and room.sim.session.remaining<=0 then table.insert(expired,room) end
    end
    for _,room in expired do
        if room.cup then room.cup:advance(room) else self:closeSession(room) end
    end
end
return Lobbies
