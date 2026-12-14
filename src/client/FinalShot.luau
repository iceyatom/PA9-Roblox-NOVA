-- A private display of the last straight segment, after the server settles the round.
local Arena=require(script.Parent.Arena)
local W=require(script.Parent.Widgets)
local Maps=require(game.ReplicatedStorage.NOVA.Map1)
local Audio=require(script.Parent.RevealAudio)
local Replay={duration=1.32}
Replay.__index=Replay
local contact=1.03
local function phase(t,start,length)
    return math.clamp((t-start)/length,0,1)
end

function Replay.new(gui,snap)
    local hit=snap.finalShot
    local self=setmetatable({},Replay)
    local root=W.box(gui,"FinalShot",0,0,0,0,W.rgb("03030a"),79)
    root.Size=UDim2.fromScale(1,1)
    self.root=root
    local map=Maps.load(snap.mapId)
    local arena=Arena.new(root,map)
    self.arena=arena
    self.center=Vector2.new(map.width,map.height)/2
    self.finish=Vector2.new(hit.x,hit.y)
    self.target=Vector2.new(hit.targetX,hit.targetY)
    local origin=Vector2.new(hit.fromX,hit.fromY)
    local delta=self.finish-origin
    self.start=self.finish-delta*math.min(1,4/math.max(.001,delta.Magnitude))
    local view=table.clone(snap)
    view.shots={{1,self.start.X,self.start.Y,snap.winner,hit.vx,hit.vy}}
    arena:update(view,os.clock())
    self.victim=arena.actors[3-snap.winner]
    self.victim.target=self.target
    for _,actor in arena.actors do
        actor.label.Visible=false
        actor.bar.Parent.Visible=false
    end
    local shot=arena.shots[1]
    shot.frame.ZIndex=7
    local trail=W.box(arena.field,"Afterglow",0,0,0,0,W.colors.white,4)
    trail.AnchorPoint=Vector2.new(.5,.5)
    local g=Instance.new("UIGradient",trail)
    g.Transparency=NumberSequence.new(1,.1)
    self.trail=trail
    self.rays={}
    for i=1,24 do
        local ray=W.box(root,"Shards",0,0,0,0,i%3==0 and W.colors.white or self.victim.color,3)
        ray.AnchorPoint=Vector2.new(.5,.5)
        ray.Rotation=i*15+math.sin(i)*5
        self.rays[i]=ray
    end
    for i=0,1 do
        local bar=W.box(root,"Letterbox",0,0,0,0,Color3.new(),5)
        bar.Size=UDim2.fromScale(1,.095)
        bar.Position=UDim2.fromScale(0,i*.905)
    end
    self.cut=W.box(root,"Cut",0,0,0,0,Color3.new(),6)
    self.cut.Size=UDim2.fromScale(1,1)
    self.audio=Audio.new(root)
    self.audio.rising.PlaybackSpeed=Audio.RiseTime/contact
    self.audio.rising.Volume=.18
    self.audio.impact.PlaybackSpeed=.64
    self.audio:rise()
    return self
end

function Replay:draw(t)
    local arena=self.arena
    local shot=arena.shots[1]
    local u=phase(t,.09,contact-.09)
    local zoom=1-(1-phase(t,.06,.9))^3
    local burst=phase(t,contact,.29)
    local point=self.start:Lerp(self.finish,1-(1-u)^1.35)
    shot.start,shot.target=point,point
    shot.frame.Visible=t<contact
    if t>=contact and not self.hit then
        self.hit=true
        self.victim.flash=os.clock()+.14
        self.audio:land(true)
    end
    arena:draw(os.clock())
    local scale=math.min(self.root.AbsoluteSize.X/1440,self.root.AbsoluteSize.Y/810)
    local magnification=scale*(1+5.8*zoom+.5*burst)
    arena.fieldScale.Scale=magnification
    local focus=self.center:Lerp(point:Lerp(self.target,.38),1-(1-phase(t,.06,.47))^3)
    local shift=(self.center-focus)*arena.unit*magnification
    arena.field.Position=UDim2.new(.5,shift.X,.5,shift.Y)
    local length=math.min(1.8,(point-self.start).Magnitude)*arena.unit
    local mid=point*arena.unit-shot.direction*(length/2)
    self.trail.Position=UDim2.fromOffset(mid.X,mid.Y)
    self.trail.Size=UDim2.fromOffset(length,1.8)
    self.trail.Rotation=math.deg(math.atan2(shot.direction.Y,shot.direction.X))
    self.trail.BackgroundTransparency=.24+.76*burst
    local offset=(self.finish-focus)*arena.unit*magnification
    for i,ray in self.rays do
        ray.Visible=burst>0
        if ray.Visible then
            local a=math.rad(ray.Rotation)
            local r=(85+i%5*48)*scale*burst^.55
            ray.Position=UDim2.new(.5,offset.X+r*math.cos(a),.5,offset.Y+r*math.sin(a))
            ray.Size=UDim2.fromOffset(78*(1-burst)*scale,5*scale)
            ray.BackgroundTransparency=burst
        end
    end
    self.cut.BackgroundTransparency=phase(t,.055,.12)*(1-phase(t,1.22,.1))
end

function Replay:destroy()
    self.audio:stop()
    self.root:Destroy()
end
return Replay
