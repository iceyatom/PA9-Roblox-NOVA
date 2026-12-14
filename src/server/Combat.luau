local Combat = {}
local ShotLimiter=require(script.Parent.ShotLimiter)

-- Parametric entry time along a segment into an expanded rectangle (slab method).
local function interval(pos, delta, low, high)
    if math.abs(delta) < 1e-10 then
        if pos < low or pos > high then return math.huge,-math.huge end
        return -math.huge,math.huge
    end
    local a,b = (low-pos)/delta,(high-pos)/delta
    return math.min(a,b),math.max(a,b)
end

local function entry(x,y,dx,dy,x0,y0,x1,y1)
    local a,b = interval(x,dx,x0,x1)
    local c,d = interval(y,dy,y0,y1)
    local t = math.max(a,c,0)
    if t > math.min(b,d,1) then return math.huge end
    return t,a>=t-1e-9,c>=t-1e-9
end

-- True when a shot from one point to another clears every shot-blocking tile.
function Combat.sight(map,cfg,x0,y0,x1,y1)
    local radius=cfg.BulletRadius
    for _,r in map.shot do
        if entry(x0,y0,x1-x0,y1-y0,r.x-radius,r.y-radius,r.x2+radius,r.y2+radius)~=math.huge then return false end
    end
    return true
end

-- spread (radians) turns the aim; only server-run bots pass it.
function Combat.fire(sim, seat, sequence, spread)
    local owner,target = sim.bodies[seat],sim.bodies[3-seat]
    if typeof(sequence) ~= "number" or sequence%1 ~= 0 or sequence <= owner.lastShot or sequence > 2147483647 then return false end
    owner.lastShot = sequence
    local dx,dy = target.x-owner.x,target.y-owner.y
    local length = math.sqrt(dx*dx+dy*dy)
    if length < 1e-7 or length ~= length then return false end
    if not ShotLimiter.allow(owner,(sim.fireClock or os.clock)()) then return false end
    owner.acceptedShots=(owner.acceptedShots or 0)+1
    if spread then
        local c,s=math.cos(spread),math.sin(spread)
        dx,dy=dx*c-dy*s,dx*s+dy*c
    end
    local speed = sim.cfg.BulletSpeed
    local angle=sim.cfg.TripleSpread
    for i=0,angle and 2 or 0 do
        local vx,vy=dx/length*speed,dy/length*speed
        if i>0 then
            local a=i==1 and angle or -angle
            local c,s=math.cos(a),math.sin(a)
            vx,vy=vx*c-vy*s,vx*s+vy*c
        end
        sim.serial += 1
        table.insert(sim.bullets,{id=sim.serial,seat=seat,x=owner.x,y=owner.y,vx=vx,vy=vy,bounces=sim.cfg.Bounces})
    end
    return true
end

-- Find the earliest blocking surface. A corner flips both axes for one bounce.
local function surface(map,b,dx,dy,radius)
    local wall,flipX,flipY=math.huge,false,false
    if b.bounces then
        local xEdge=dx>0 and map.width-radius or radius
        local yEdge=dy>0 and map.height-radius or radius
        local tx=dx~=0 and (xEdge-b.x)/dx or math.huge
        local ty=dy~=0 and (yEdge-b.y)/dy or math.huge
        if math.min(tx,ty)<=1 then
            wall=math.max(0,math.min(tx,ty))
            flipX,flipY=tx<=ty+1e-9,ty<=tx+1e-9
        end
    end
    for _,r in map.shot do
        local t,x,y=entry(b.x,b.y,dx,dy,r.x-radius,r.y-radius,r.x2+radius,r.y2+radius)
        if t<wall-1e-9 then
            wall,flipX,flipY=t,x,y
        elseif t~=math.huge and math.abs(t-wall)<=1e-9 then
            flipX,flipY=flipX or x,flipY or y
        end
    end
    return wall,flipX,flipY
end

-- Sweep the remaining fraction of the tick after each reflection. Interpolate
-- the opponent over the same fraction so their motion is never counted twice.
local function advance(sim,b,dt,previous)
    local map,cfg=sim.map,sim.cfg
    local radius=cfg.BulletRadius
    local targetSeat=3-b.seat
    local target=sim.bodies[targetSeat]
    local old=previous and previous[targetSeat]
    local ox,oy=old and old.X or target.x,old and old.Y or target.y
    local tx,ty=cfg.BodyWidth/2+radius,cfg.BodyHeight/2+radius
    local remaining=1
    b.fromX,b.fromY=b.fromX or b.x,b.fromY or b.y
    while remaining>0 do
        local dx,dy=b.vx*dt*remaining,b.vy*dt*remaining
        local mx,my=target.x-ox,target.y-oy
        local hit=entry(b.x,b.y,dx-mx,dy-my,ox-tx,oy-ty,ox+tx,oy+ty)
        local wall,flipX,flipY=surface(map,b,dx,dy,radius)
        if hit<wall then
            b.x,b.y=b.x+dx*hit,b.y+dy*hit
            b.targetX,b.targetY=ox+mx*hit,oy+my*hit
            return false,targetSeat
        end
        if wall==math.huge then
            b.x,b.y=b.x+dx,b.y+dy
            return b.x>=0 and b.y>=0 and b.x<=map.width and b.y<=map.height
        end
        if not b.bounces or b.bounces==0 or not (flipX or flipY) then return false end
        b.bounces-=1
        -- Move just outside the contact plane to avoid hitting it again at t=0.
        b.x,b.y=b.x+dx*wall,b.y+dy*wall
        if flipX then b.vx=-b.vx; b.x+=math.sign(b.vx)*1e-7 end
        if flipY then b.vy=-b.vy; b.y+=math.sign(b.vy)*1e-7 end
        b.fromX,b.fromY=b.x,b.y
        ox,oy=ox+mx*wall,oy+my*wall
        remaining*=1-wall
    end
    return true
end

function Combat.step(sim,dt,previous)
    local damage = {0,0}
    local keep = 0
    for _,b in sim.bullets do
        local alive,hit=advance(sim,b,dt,previous)
        if hit then
            damage[hit]+=1
            if damage[hit]==sim.bodies[hit].hp then
                sim.finalShot={fromX=b.fromX,fromY=b.fromY,x=b.x,y=b.y,
                    targetX=b.targetX,targetY=b.targetY,vx=b.vx,vy=b.vy}
            end
            local owner=sim.bodies[b.seat]
            owner.hits=(owner.hits or 0)+1
        elseif alive then
            keep+=1
            sim.bullets[keep]=b
        end
    end
    for i=#sim.bullets,keep+1,-1 do sim.bullets[i]=nil end
    for i=1,2 do sim.bodies[i].hp=math.max(0,sim.bodies[i].hp-damage[i]) end
end
return Combat
