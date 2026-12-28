local W=require(script.Parent.Widgets)
local Art=require(script.Parent.TournamentArt)
local C=W.colors
local gold=W.rgb("ffcf60")
local violet=W.rgb("c09aff")
local prize=require(game.ReplicatedStorage.NOVA.Config).TournamentPrize.." Season 1 crates"
local bold=Enum.Font.GothamBold
local heavy=Enum.Font.GothamBlack
local Bracket={}
Bracket.__index=Bracket

local function surface(parent,name,x,y,w,h,color)
    local f=W.box(parent,name,x,y,w,h,color)
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,9)
    corner.Parent=f
    return f
end

local function series(parent,index,small)
    local w,h=small and 206 or 296,small and 98 or 116
    local root=surface(parent,"Series"..index,0,0,w,h,W.rgb("1c2031"))
    local title=W.text(root,"Stage",12,4,w-24,24,({"SEMIFINAL A","SEMIFINAL B","FINAL"})[index],small and 15 or 14,index==3 and gold or violet,heavy)
    local rows={}
    for i=1,2 do
        local y=28+(i-1)*(small and 32 or 40)
        local name=W.text(root,"Name"..i,12,y,w-59,small and 31 or 37,"",small and 20 or 19,C.white,bold)
        local score=W.text(root,"Score"..i,w-42,y,33,small and 31 or 37,"",22,C.white,heavy)
        score.TextXAlignment=Enum.TextXAlignment.Center
        rows[i]={name=name,score=score}
    end
    W.box(root,"Divider",12,small and 60 or 68,w-24,1,C.line)
    W.stroke(root,index==3 and gold or C.line,1)
    return {root=root,rows=rows,title=title}
end

function Bracket.new(gui,rightRail)
    local self=setmetatable({full={},mini={}},Bracket)
    local overlay=W.box(gui,"Tournament",0,0,0,0,C.ink,60)
    overlay.Size=UDim2.fromScale(1,1)
    overlay.Visible=false
    overlay.BackgroundTransparency=.06
    self.overlay=overlay
    local panel=surface(overlay,"Bracket",0,0,750,420,C.panel)
    panel.AnchorPoint=Vector2.new(.5,.5)
    panel.Position=UDim2.fromScale(.5,.5)
    W.stroke(panel,C.line,2)
    local fit=Instance.new("UIScale")
    fit.Parent=panel
    Art.cup(panel,23,15,66)
    W.text(panel,"Label",103,14,260,21,"TOURNAMENT   /   BEST OF 3",14,gold,heavy)
    self.heading=W.text(panel,"Headline",102,35,0,43,"",30,C.white,heavy)
    self.heading.Size=UDim2.new(1,-119,0,43)
    self.hint=W.text(panel,"Status",30,0,0,42,"",18,C.muted,bold)
    self.hint.Position=UDim2.new(0,30,1,-63)
    self.hint.Size=UDim2.new(1,-60,0,42)
    self.hint.TextWrapped=true
    self.leave=W.actionButton(panel,"LeaveQueue",0,0,168,44,"Leave queue")
    self.leave.Position=UDim2.new(1,-114,1,-42)
    local lines={}
    for i=1,4 do lines[i]=W.box(panel,"Connector",0,0,0,0,violet) end
    local rail=W.box(rightRail,"Bracket",1195,228,206,316)
    self.rail=rail
    rail.Visible=false
    for i=1,3 do
        self.full[i]=series(panel,i,false)
        self.mini[i]=series(rail,i,true)
        self.mini[i].root.Position=UDim2.fromOffset(0,(i-1)*108)
    end
    local railFit=Instance.new("UIScale")
    railFit.Parent=rail
    local function layout()
        local v=overlay.AbsoluteSize
        local narrow=v.X<v.Y
        -- Portrait leaves space above the fixed-aspect arena for a larger bracket.
        local above=narrow and v.X>0
        rail.Parent=above and gui or rightRail
        rail.AnchorPoint=above and Vector2.new(.5,1) or Vector2.zero
        rail.Size=above and UDim2.fromOffset(424,206) or UDim2.fromOffset(206,316)
        rail.Position=above and UDim2.new(.5,0,.5,-v.X*9/32-12) or UDim2.fromOffset(1195,228)
        railFit.Scale=above and math.clamp(math.min((v.X-20)/424,(v.Y/2-v.X*9/32-60)/206),.1,1.35) or 1
        for i,card in self.mini do
            card.root.Position=above and UDim2.fromOffset(({0,218,109})[i],i==3 and 108 or 0) or UDim2.fromOffset(0,(i-1)*108)
        end
        local w,h=narrow and 370 or 750,narrow and 608 or 426
        panel.Size=UDim2.fromOffset(w,h)
        fit.Scale=math.clamp(math.min((v.X-24)/w,(v.Y-48)/h),.01,1.35)
        self.heading.TextSize=narrow and 20 or 30
        self.hint.TextSize=narrow and 16 or 18
        self.hint.Position=UDim2.new(0,30,1,narrow and -118 or -63)
        self.leave.Position=narrow and UDim2.new(.5,0,1,-43) or UDim2.new(1,-114,1,-42)
        for i,card in self.full do
            card.root.Position=narrow and UDim2.fromOffset(37,94+(i-1)*135) or UDim2.fromOffset(i==3 and 424 or 30,({94,232,163})[i])
        end
        local geometry=narrow and {{18,151,19,3},{18,286,19,3},{18,151,3,273},{18,421,19,3}}
            or {{326,151,50,3},{326,289,50,3},{375,151,3,141},{375,220,49,3}}
        for i,r in geometry do
            lines[i].Position=UDim2.fromOffset(r[1],r[2])
            lines[i].Size=UDim2.fromOffset(r[3],r[4])
        end
    end
    overlay:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    layout()
    return self
end

function Bracket:update(snap,seat)
    local b=snap.bracket
    if b==self.current and snap.phase==self.phase then return end
    self.current,self.phase=b,snap.phase
    local large=snap.phase=="Waiting" or snap.phase=="Results"
    self.overlay.Visible=b~=nil and large
    self.rail.Visible=b~=nil and not large
    if not b then return end
    self.leave.Visible=not b.started
    self.leave.Active=not b.started
    local session=snap.session
    self.deadline=session.returnAt
    if not b.started then
        self.heading.Text=("Waiting for players  ·  %d/4"):format(#b.names)
        self.hint.Text="Prize   •   "..prize
    elseif snap.phase=="Waiting" then
        self.heading.Text="Through to the final"
        self.hint.Text="Waiting for the other semifinal to finish"
    elseif snap.phase=="Results" then
        local won=snap.winner==seat
        if session.complete then
            self.heading.Text=won and (b.champion and "Tournament champion" or "Semifinal won") or (b.champion and "Runner-up" or "Eliminated")
            self.message=won and (b.champion and "+"..prize.."   •   Lobby" or "Advancing to the final") or "Returning to lobby"
        else
            self.heading.Text=snap.winner==0 and "Draw" or won and "Game won" or "Game lost"
            self.message=snap.winner==0 and "Replay" or "Next game"
        end
        self:tick()
    end
    for i,card in large and self.full or self.mini do
        for j,row in card.rows do
            local seed=i==3 and b.finalists[j] or (i-1)*2+j
            local name=b.names[seed]
            local score=b.scores[i][j]
            local winner=score==2
            local mine=i==b.index and seat==j
            row.name.Text=not large and mine and "You" or name or (i==3 and ("Winner "..(j==1 and "A" or "B")) or "Open slot")
            row.score.Text=name and tostring(score) or "–"
            local color=winner and C.mint or not name and C.muted or mine and gold or C.white
            row.name.TextColor3=color
            row.score.TextColor3=color
        end
    end
end

function Bracket:tick()
    if self.overlay.Visible and self.deadline then
        self.hint.Text=("%s in %ds"):format(self.message,math.max(0,math.ceil(self.deadline-workspace:GetServerTimeNow())))
    end
end
return Bracket
