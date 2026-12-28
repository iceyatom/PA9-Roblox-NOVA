-- One bracket owns private Match rooms. A seed stays fixed even if its player leaves.
local Bots=require(game.ReplicatedStorage.NOVA.Bots)
local Tournament={}
Tournament.__index=Tournament

function Tournament.join(host,player)
    if host.membership[player] or Bots.is(player) then return false end
    local cup=host.openCup
    if not cup then
        cup=setmetatable({host=host,slots={},rooms={},scores={{0,0},{0,0},{0,0}},finalists={}},Tournament)
        host.openCup=cup
    end
    local seed=#cup.slots+1
    cup.slots[seed]=player
    if seed<4 then
        cup:waitForOpponent(seed)
    else
        host.openCup=nil
        cup.started=true
        for room in cup.rooms do cup:discard(room) end
        cup.id=host.nextId+1
        cup:series(1,1,2)
        cup:series(2,3,4)
        for _,p in cup.slots do cup:record(p,"entered") end
    end
    cup:refresh()
    return true
end

function Tournament:record(player,event)
    if self.host.tournamentEvent and not Bots.is(player) then
        self.host.tournamentEvent(player,self.id,event)
    end
end

function Tournament:discard(room)
    local host=self.host
    self.rooms[room]=nil
    host.rooms[room.id]=nil
    host.dirty[room.id]=nil
    for _,p in room.sim.seats do
        if host.membership[p] and host.membership[p].room==room then host.membership[p]=nil end
    end
end

function Tournament:seat(room,seed)
    local player=self.slots[seed]
    local seat=assert(room.sim:join(player))
    if not Bots.is(player) then self.host.membership[player]={room=room,seat=seat} end
end

function Tournament:waitForOpponent(seed)
    local room=self.host:create(true)
    room.cup=self
    self.rooms[room]=true
    self:seat(room,seed)
end

function Tournament:series(index,a,b)
    local room=self.host:create(true)
    room.cup,room.index,room.seeds=self,index,{a,b}
    self.rooms[room]=true
    local sim=room.sim
    sim.tournament=true
    sim.finished=function()
        self.scores[index]=table.clone(sim.session.wins)
        if sim.session.complete then
            local seed=room.seeds[sim.winner]
            if index==3 then
                self.champion=seed
                self:record(self.slots[seed],"won")
            else
                self.finalists[index]=seed
            end
        end
        self:refresh()
        if self.host.finished then self.host.finished(sim) end
    end
    self:seat(room,a)
    self:seat(room,b)
    sim.botDuel=Bots.is(self.slots[a]) or Bots.is(self.slots[b])
end

-- Only publish bracket changes. Never send another room's input, bodies or rewards.
function Tournament:refresh()
    local names={}
    for i,p in self.slots do names[i]=p.DisplayName end
    for room in self.rooms do
        room.bracket={names=names,index=room.index,started=self.started,scores=self.scores,
            finalists={self.finalists[1] or 0,self.finalists[2] or 0},champion=self.champion}
        self.host.dirty[room.id]=true
    end
end

function Tournament:closeIfEmpty()
    for _,p in self.slots do
        local current=self.host.membership[p]
        if current and current.room.cup==self then return false end
    end
    for other in self.rooms do self:discard(other) end
    return true
end

function Tournament:remove(player,entry)
    local room=entry.room
    local seed=assert(table.find(self.slots,player))
    if not self.started then
        table.remove(self.slots,seed)
        self:discard(room)
        if #self.slots==0 then self.host.openCup=nil end
    else
        -- Keep the same body, health, projectiles and series score.
        local bot=Bots.key("veteran")
        bot.UserId=-10000-seed
        bot.DisplayName="NOVA Bot "..seed
        self.slots[seed]=bot
        local sim=room.sim
        sim.seats[entry.seat]=bot
        sim.botDuel=true
        local body=sim.bodies[entry.seat]
        body.jump,body.jumpHeld,body.axis=false,false,0
        if not room.index then self:discard(room) end
        self:closeIfEmpty()
    end
    self:refresh()
end

-- Called after the result intermission, outside the room iteration.
function Tournament:advance(room)
    if not self.rooms[room] then return end
    local sim=room.sim
    if not sim.session.complete then
        sim:startRound()
        self.host.dirty[room.id]=true
        return
    end
    self:discard(room)
    for seat,p in sim.seats do
        if not Bots.is(p) then
            if room.index<3 and seat==sim.winner then
                self:waitForOpponent(room.seeds[seat])
            elseif self.host.sessionEnded then self.host.sessionEnded(p) end
        end
    end
    if room.index==3 or self:closeIfEmpty() then return end
    -- The other semifinal may still be showing its result.
    for other in self.rooms do if other.index then self:refresh();return end end
    for other in self.rooms do self:discard(other) end
    local a,b=self.finalists[1],self.finalists[2]
    if Bots.is(self.slots[a]) and Bots.is(self.slots[b]) then return end
    self:series(3,a,b)
    self:refresh()
end
return Tournament
