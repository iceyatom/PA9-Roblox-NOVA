local Run=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local shared=game.ReplicatedStorage.NOVA
local Info=require(shared.ProgressionInfo)
local Ranks=require(shared.RankIcons)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local RankIcon=require(script.Parent.RankIcon)
local C=W.colors

local Track={}; Track.__index=Track
local spacing,first,railY=152,75,65
local last=#Ranks.entries-1
local canvasWidth=first*2+last*spacing

local function center(label)
    label.TextXAlignment=Enum.TextXAlignment.Center
    return label
end

function Track.new(parent,onSelect)
    local self=setmetatable({nodes={},value=0},Track)
    local scroll=Instance.new("ScrollingFrame")
    scroll.Name="PrestigeTrack"; scroll.BorderSizePixel=0
    scroll.BackgroundColor3=C.ink; scroll.CanvasSize=UDim2.fromOffset(canvasWidth,0)
    scroll.ScrollingDirection=Enum.ScrollingDirection.X
    scroll.ScrollBarThickness=6; scroll.ScrollBarImageColor3=C.purple
    scroll.ElasticBehavior=Enum.ElasticBehavior.Never
    scroll.Active=true; scroll.Parent=parent
    Style.round(scroll,12)
    self.scroll=scroll
    local rail=W.box(scroll,"Rail",first,railY-6,last*spacing,12,C.line,2)
    Style.round(rail,6)
    self.fill=W.box(rail,"Fill",0,0,0,12,C.purple,2)
    Style.round(self.fill,6)
    local color=Instance.new("UIGradient")
    color.Color=ColorSequence.new(C.purple,Color3.fromRGB(186,143,255))
    color.Parent=self.fill
    self.edge=W.box(scroll,"LeadingEdge",first,railY,8,8,C.white,6)
    self.edge.AnchorPoint=Vector2.new(.5,.5); self.edge.Visible=false; W.round(self.edge)

    for i in Ranks.entries do
        local button=W.button(scroll,"Prestige"..i,first+(i-1)*spacing-71,3,142,148,"",false)
        button.BackgroundTransparency=1; button.AutoButtonColor=false
        local circle=W.box(button,"Milestone",32,23,78,78,C.panel,1)
        W.round(circle)
        W.stroke(circle,C.line,2)
        local stroke=circle:FindFirstChildOfClass("UIStroke")
        local crop=W.box(circle,"FillClip",0,78,78,0,nil,2)
        crop.ClipsDescendants=true
        local fill=W.box(crop,"MilestoneFill",0,-78,78,78,C.purple)
        W.round(fill)
        local icon=RankIcon.new(button,"RankIcon",41,32,60)
        RankIcon.set(icon,{prestige=math.min(i-1,10),master=i==#Ranks.entries})
        center(W.text(button,"Title",0,105,142,22,Info.title(i),15,C.white,Enum.Font.GothamBold))
        local status=center(W.text(button,"State",0,126,142,18,"",11,C.muted,Enum.Font.GothamBold))
        button.Activated:Connect(function() onSelect(i,true) end)
        button.SelectionGained:Connect(function() onSelect(i,false) end)
        self.nodes[i]={button=button,crop=crop,fill=fill,stroke=stroke,status=status}
    end
    scroll.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
            self.follow=false
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if not self.connection or input.UserInputType~=Enum.UserInputType.MouseWheel then return end
        local at=Vector2.new(input.Position.X,input.Position.Y)
        local pos,size=scroll.AbsolutePosition,scroll.AbsoluteSize
        if at.X>=pos.X and at.Y>=pos.Y and at.X<pos.X+size.X and at.Y<pos.Y+size.Y then
            self.follow=false
            scroll.CanvasPosition-=Vector2.new(input.Position.Z*spacing*.65,0)
        end
    end)
    return self
end

function Track:center(value)
    local scroll=self.scroll
    local scale=scroll.AbsoluteCanvasSize.X/canvasWidth
    local width=scroll.AbsoluteWindowSize.X
    if width<=0 or scale<=0 then return end
    scroll.CanvasPosition=Vector2.new(math.clamp((first+value*spacing)*scale-width*.5,0,math.max(0,scroll.AbsoluteCanvasSize.X-width)),0)
end

function Track:select(index)
    self.follow=false
    self:center(index-1)
end

function Track:status(data,selected)
    local current=Info.current(data)
    for i,node in self.nodes do
        local status=Info.status(data,i)
        node.status.Text=(selected==i and "• " or "")..status:upper()
        node.status.TextColor3=(i<=current or status=="Ready") and C.mint or C.muted
        node.stroke.Color=selected==i and C.white or i<=current and C.purple or C.line
    end
end

function Track:draw()
    local value=self.value
    local x=first+value*spacing
    if value~=self.drawn then
        self.drawn=value
        self.fill.Size=UDim2.fromOffset(value*spacing,12)
        self.edge.Position=UDim2.fromOffset(x,railY)
        self.edge.Visible=math.abs(value-math.round(value))*spacing>37
        for i,node in self.nodes do
            local height=78*math.clamp(value-i+2,0,1)
            node.crop.Position=UDim2.fromOffset(0,78-height)
            node.crop.Size=UDim2.fromOffset(78,height)
            node.fill.Position=UDim2.fromOffset(0,height-78)
        end
    end
    if self.follow then self:center(value) end
end

function Track:target(value)
    if self.goal==value then return end
    self.from=self.value; self.goal=value; self.started=os.clock()
    self.duration=self.reduced and 0 or math.clamp(.42+math.abs(value-self.from)*.62,.45,1.8)
    if self.duration==0 then self.value=value end
end

function Track:open(value,base,reduced,saved)
    self:close()
    self.reduced=reduced
    self.follow=true
    self.value=math.min(self.lastSeen or saved or base,value)
    self.goal=nil
    self:target(value)
    self:draw()
    self.connection=Run.RenderStepped:Connect(function()
        local now=os.clock()
        if self.value~=self.goal then
            local t=math.clamp((now-self.started)/self.duration,0,1)
            self.value=t==1 and self.goal or self.from+(self.goal-self.from)*(1-(1-t)^3)
        end
        self:draw()
    end)
end

function Track:close()
    if not self.connection then return end
    self.connection:Disconnect(); self.connection=nil
    self.lastSeen=self.value
end

return Track
