local W=require(script.Parent.Widgets)
local C=W.colors
local Maps=require(game.ReplicatedStorage.NOVA.Map1)
local cfg=require(game.ReplicatedStorage.NOVA.Config)
local ReelAudio=require(script.Parent.ReelAudio)
local Faceoff=require(script.Parent.Faceoff)
local reelDuration=cfg.MapRollDuration-Faceoff.Duration
local PartyModes=require(game.ReplicatedStorage.NOVA.PartyModes)
local Roller={}
Roller.__index=Roller
local pitch,cardWidth,landing=280,260,23

local function card(parent,arena,index)
    local frame=W.box(parent,"MapCard"..index,(index-1)*pitch,0,cardWidth,256,C.panel)
    W.stroke(frame,C.line)
    local preview=W.box(frame,"Preview",10,10,240,180,C.ink)
    local unit=math.min(240/arena.width,180/arena.height)
    local ox,oy=(240-arena.width*unit)/2,(180-arena.height*unit)/2
    local colors={P=C.purple,D=C.dark,L=C.light,G=C.mint,Y=W.rgb("e7d342"),M=W.rgb("398756")}
    for _,r in arena.rects do
        W.box(preview,"Tile",ox+r.x*unit,oy+r.y*unit,(r.x2-r.x)*unit,(r.y2-r.y)*unit,colors[r.id])
    end
    W.text(frame,"Code",14,199,230,17,"MAP "..arena.code,12,C.purple)
    W.text(frame,"Title",14,222,230,26,arena.title,22,C.white,Enum.Font.GothamBold)
    return frame
end

-- The lower track travels in the opposite direction and stops just after the map.
local ruleLanding=3
local function ruleCard(parent,rule,index)
    local accent=W.rgb(rule.color)
    local frame=W.box(parent,"RuleCard"..index,(index-1)*pitch,1,cardWidth,90,C.panel)
    W.stroke(frame,C.line)
    W.box(frame,"Accent",0,0,cardWidth,4,accent)
    local tag=W.text(frame,"Tag",8,10,244,21,rule.tag,16,accent,Enum.Font.GothamBold)
    tag.TextXAlignment=Enum.TextXAlignment.Center
    local title=W.text(frame,"Title",8,31,244,52,rule.title,20,C.white,Enum.Font.GothamBold)
    title.TextXAlignment=Enum.TextXAlignment.Center
    title.TextWrapped=true
    return frame
end

function Roller.new(stage,mobile)
    local self=setmetatable({},Roller)
    local overlay=W.box(stage,"MapShuffle",273,220,894,366,C.ink,9)
    overlay.AnchorPoint=Vector2.new(.5,.5)
    overlay.Position=UDim2.fromOffset(720,403)
    if mobile then
        local scale=Instance.new("UIScale")
        scale.Scale=1.15
        scale.Parent=overlay
    end
    W.stroke(overlay,C.line)
    overlay.Active=true
    self.overlay=overlay
    self.faceoff=Faceoff.new(stage)
    self.audio=ReelAudio.new(overlay,"MapCycleClick")
    self.clickSounds=self.audio.sounds
    self.heading=W.text(overlay,"Heading",24,14,846,30,"SHUFFLING MAPS",22,C.white,Enum.Font.GothamBold)
    self.heading.TextXAlignment=Enum.TextXAlignment.Center
    local window=W.box(overlay,"ReelWindow",12,58,870,258)
    window.ClipsDescendants=true
    self.window=window
    W.box(overlay,"SelectionTop",445,48,4,10,C.purple,4)
    W.box(overlay,"SelectionBottom",445,316,4,10,C.purple,4)
    local rules=W.box(overlay,"Modifiers",12,333,870,148)
    self.rules=rules
    local label=W.text(rules,"Heading",0,0,870,28,"PARTY MODIFIER",18,W.rgb("ff72d9"),Enum.Font.GothamBold)
    label.TextXAlignment=Enum.TextXAlignment.Center
    self.ruleWindow=W.box(rules,"RuleWindow",0,42,870,92)
    self.ruleWindow.ClipsDescendants=true
    W.box(rules,"PinTop",433,32,4,10,W.rgb("ff72d9"),4)
    W.box(rules,"PinBottom",433,134,4,10,W.rgb("ff72d9"),4)
    self.detail=W.text(overlay,"Detail",24,333,846,22,"The next arena is on its way.",14,C.muted)
    self.detail.TextXAlignment=Enum.TextXAlignment.Center
    overlay.Visible=false
    return self
end

function Roller:hide()
    if not self.key then return end
    self.faceoff:hide()
    self.overlay.Visible=false
    self.key=nil
    self.lastPin=nil
    self.audio:stop()
end

function Roller:click()
    self.audio:click()
end

function Roller:update(snap)
    if snap.phase~="Selecting" then self:hide(); return end
    local key=snap.lobby..":"..snap.round
    if self.key==key then return end
    self.key=key
    self.lastPin=nil
    self.ends=snap.ends
    self.faceoff:prepare(snap.players)
    self.selected=Maps.load(snap.mapId)
    if self.strip then self.strip:Destroy() end
    self.strip=W.box(self.window,"Strip",0,0,(landing+2)*pitch,256)
    local pool=Maps.pool()
    local selectedIndex
    for i,arena in pool do
        if arena.id==self.selected.id then selectedIndex=i; break end
    end
    assert(selectedIndex,"Selected map is missing from the rotation")
    -- Align the whole cycle with the winning slot instead of replacing one card.
    -- Every map appears once per cycle, including the cards around the winner.
    for i=1,landing+2 do
        local arena=pool[(i-landing+selectedIndex-1)%#pool+1]
        local frame=card(self.strip,arena,i)
        if i==landing then self.winner=frame end
    end
    self.rule=PartyModes.list[snap.modifier]
    self.rules.Visible=self.rule~=nil
    self.overlay.Size=UDim2.fromOffset(894,self.rule and 522 or 366)
    self.detail.Position=UDim2.fromOffset(24,self.rule and 489 or 333)
    if self.ruleStrip then self.ruleStrip:Destroy();self.ruleStrip=nil end
    if self.rule then
        self.ruleStrip=W.box(self.ruleWindow,"Strip",0,0,(landing+2)*pitch,92)
        local rules=PartyModes.list
        for i=1,landing+2 do
            local rule=rules[(i-ruleLanding+snap.modifier-1)%#rules+1]
            local frame=ruleCard(self.ruleStrip,rule,i)
            if i==ruleLanding then self.ruleWinner=frame end
        end
    end
    self.overlay.Visible=true
    self:tick()
end

function Roller:tick()
    if not self.key then return end
    local elapsed=cfg.MapRollDuration-(self.ends-workspace:GetServerTimeNow())
    if elapsed>=reelDuration then
        if self.overlay.Visible then
            self.overlay.Visible=false
            self.audio:stop()
        end
        self.faceoff:tick(elapsed-reelDuration)
        return
    end
    local progress=math.clamp(elapsed/(reelDuration*0.81),0,1)
    local distance=(1+(landing-2)*(1-(1-progress)^4))*pitch
    self.strip.Position=UDim2.fromOffset((870-cardWidth)/2-distance,0)
    -- Each integer pitch is another card center passing the fixed selection pins.
    -- Establish a baseline on entry; never replay skipped clicks after a slow frame.
    local pin=math.floor(distance/pitch)
    if self.lastPin and pin>self.lastPin then self:click() end
    self.lastPin=pin
    local landed=progress>=1
    self.heading.Text=landed and "ARENA SELECTED" or "SHUFFLING MAPS"
    self.detail.Text=landed and "Get ready for "..self.selected.title or "The next arena is on its way."
    self.winner.BackgroundColor3=landed and W.rgb("2a1b43") or C.panel
    if self.rule then
        local spin=math.clamp(elapsed/(reelDuration*.84),0,1)
        local offset=(ruleLanding-1+(landing-ruleLanding)*(1-spin)^3)*pitch
        self.ruleStrip.Position=UDim2.fromOffset((870-cardWidth)/2-offset,0)
        self.ruleWinner.BackgroundColor3=spin>=1 and W.rgb("492343") or C.panel
        self.detail.Text=spin>=1 and (self.selected.title.."  /  "..self.rule.title) or "The same modifier applies to both players."
    end
end
return Roller
