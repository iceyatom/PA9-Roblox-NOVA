local Tween=game:GetService("TweenService")
local player=game:GetService("Players").LocalPlayer
local shared=game.ReplicatedStorage.NOVA
local Quests=require(shared.Quests)
local Catalog=require(shared.InventoryCatalog)
local Season=require(shared.SeasonOne)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local Preview=require(script.Parent.InventoryPreview)
local C=W.colors

local Board={}
Board.__index=Board
local xpGold=W.rgb("ffd078")
local lavender=W.rgb("c3a6ff")
local mint=W.rgb("75efc7")
local night=W.rgb("101524")
local slate=W.rgb("202943")

local function text(parent,name,x,y,w,h,value,size,color,font)
    local node=W.text(parent,name,x,y,w,h,value,size,color,font or Enum.Font.GothamBold)
    node.TextWrapped=true
    node.TextTruncate=Enum.TextTruncate.None
    return node
end

local function fit(node,minSize)
    local limit=Instance.new("UITextSizeConstraint")
    limit.MinTextSize=minSize
    limit.MaxTextSize=node.TextSize
    limit.Parent=node
    node.TextScaled=true
    return node
end

local function fill(parent,name,x,y,w,h,top,bottom,radius)
    local frame=W.box(parent,name,x,y,w,h,top)
    frame.BackgroundColor3=Color3.new(1,1,1)
    Style.round(frame,radius)
    local gradient=Instance.new("UIGradient")
    gradient.Color=ColorSequence.new(top,bottom);gradient.Rotation=90;gradient.Parent=frame
    return frame
end

local function clock(seconds)
    seconds=math.max(0,seconds)
    local days=math.floor(seconds/86400)
    if days>0 then return ("%dd %dh"):format(days,math.floor(seconds%86400/3600)) end
    return ("%02d:%02d:%02d"):format(math.floor(seconds/3600),math.floor(seconds%3600/60),seconds%60)
end

local function bar(parent,x,y,width,fraction,color)
    local track=W.box(parent,"Track",x,y,width,10,W.rgb("303751"),3)
    Style.round(track,5)
    local progress=W.box(track,"Fill",0,0,0,10,color)
    Style.round(progress,5)
    progress.Size=UDim2.new(math.clamp(fraction,0,1),0,1,0)
    progress.Visible=fraction>0
end

function Board.new(parent)
    return setmetatable({root=W.box(parent,"List",0,0,0,0),dials={},timers={},actions={}},Board)
end

function Board:setMotion(active)
    local enabled=active and player:GetAttribute("ReducedEffects")~=true
    for _,dial in self.dials do
        if enabled and not dial.tween then
            dial.wheel.Rotation=0
            dial.tween=Tween:Create(dial.wheel,TweenInfo.new(dial.period,Enum.EasingStyle.Linear,Enum.EasingDirection.InOut,-1),{Rotation=360})
            dial.tween:Play()
        elseif not enabled and dial.tween then
            dial.tween:Cancel();dial.tween:Destroy();dial.tween=nil;dial.wheel.Rotation=0
        end
    end
end

function Board:halo(parent,x,y,size,color,period)
    local wheel=W.box(parent,"RewardDial",x,y,size,size,nil,1)
    local ring=W.box(wheel,"OuterRing",3,3,size-6,size-6)
    W.round(ring);W.stroke(ring,color,1);ring.UIStroke.Transparency=.68
    local inner=W.box(wheel,"InnerRing",size*.13,size*.13,size*.74,size*.74,color)
    inner.BackgroundTransparency=.85;W.round(inner);W.stroke(inner,color,1)
    inner.UIStroke.Transparency=.58
    for index=0,11 do
        local angle=math.rad(index*30)
        local long=index%3==0
        local tick=W.box(wheel,"Tick",0,0,long and 3 or 2,math.max(3,size*(long and .09 or .055)),color)
        tick.AnchorPoint=Vector2.new(.5,.5)
        tick.Position=UDim2.fromScale(.5+.46*math.sin(angle),.5-.46*math.cos(angle))
        tick.Rotation=index*30;tick.BackgroundTransparency=long and .20 or .55
        Style.round(tick,2)
    end
    table.insert(self.dials,{wheel=wheel,period=period})
    return wheel
end

function Board:updateTimers()
    for _,timer in self.timers do timer.label.Text="Refreshes in "..clock(timer.resetAt-os.time()) end
end

function Board:action(button,key,first)
    button:SetAttribute("QuestKey",key)
    self.actions[key]=button
    if first or not self.first then self.first=button end
end

function Board:bonus(parent,kind,rotation,x,y,width,hero,compact,short,busy,claim)
    local isWeekly=kind=="weekly"
    local ready=rotation.bonusKey~=nil
    local complete=0
    for _,row in rotation.list do if row.complete then complete+=1 end end
    local low=hero and short
    local height=hero and (low and 158 or compact and 208 or 244) or 172
    local color=ready and mint or isWeekly and lavender or W.rgb("81baff")
    local card=fill(parent,hero and "WeeklyBonus" or "DailyBonus",x,y,width,height,
        isWeekly and W.rgb("432777") or W.rgb("1a3862"),isWeekly and W.rgb("201533") or W.rgb("122039"),14)
    W.stroke(card,color,ready and 2 or 1)
    card.UIStroke.Transparency=ready and .18 or .52
    card.ClipsDescendants=true

    local pad=compact and 14 or 22
    local artWidth=hero and (compact and 105 or math.min(268,math.floor(width*.30))) or 104
    local artX=width-artWidth-pad
    local mainWidth=artX-pad-12
    local dialSize=hero and (low and math.min(126,artWidth) or compact and 112 or 206) or 94
    local center=artX+artWidth/2
    local artY=(height-dialSize)/2
    self:halo(card,center-dialSize/2,artY,dialSize,color,22)
    local size=math.floor(dialSize*(hero and 1.01 or .88))
    Preview.icon(card,Catalog.byId[Season.id],center-size/2,(height-size)/2-2,size)
    local quantity=Quests.SetBonusCrates[kind]
    local count=text(card,"CrateCount",artX,height-(low and 33 or hero and 54 or 46),artWidth,low and 26 or 36,
        "×"..quantity,low and 23 or hero and 32 or 25,C.white,Enum.Font.GothamBlack)
    count.TextXAlignment=Enum.TextXAlignment.Center
    count.TextStrokeTransparency=.22

    local title=isWeekly and "Weekly Bonus" or "Daily Bonus"
    fit(text(card,"Title",pad,low and 7 or hero and 15 or 10,mainWidth,low and 39 or hero and (compact and 45 or 60) or 37,title,
        low and 36 or hero and (compact and 36 or 56) or 32,C.white,Enum.Font.GothamBlack),19)
    local subtitleY=low and 45 or hero and (compact and 62 or 80) or 47
    fit(text(card,"Reward",pad,subtitleY,mainWidth,low and 24 or 32,"Season 1 Crates",
        hero and not low and 27 or 20,xpGold),14)
    local progressY=subtitleY+(low and 25 or 33)
    local progress=("%d / %d quests complete"):format(complete,#rotation.list)
    fit(text(card,"Progress",pad,progressY,mainWidth,26,progress,compact and 17 or 20,C.white),13)
    bar(card,pad,progressY+28,mainWidth,complete/math.max(1,#rotation.list),color)

    local stateY=progressY+42
    if ready then
        local button=Style.button(card,"ClaimCrates",pad,stateY,math.min(mainWidth,190),hero and not low and 38 or 32,
            busy and "Claiming…" or "Claim crates",true)
        button.BackgroundColor3=W.rgb("5b35ba")
        button.TextSize=compact and 17 or 20
        button.Active=not busy;button.Selectable=not busy
        if not busy then
            self:action(button,rotation.bonusKey,hero)
            button.Activated:Connect(function() claim("claimQuestSet",rotation.bonusKey) end)
        end
    else
        local status=rotation.bonusAwarded and "Claimed" or "Complete all "..kind.." quests"
        fit(text(card,"Status",pad,stateY,mainWidth,hero and 36 or 32,status,compact and 17 or 20,
            rotation.bonusAwarded and mint or color),13)
    end
    return height
end

function Board:card(parent,row,x,y,width,height,compact,busy,claim)
    local ready=row.complete and not row.claimed
    local pad=compact and 12 or 16
    local itemEntries=row.items or {}
    local hasItems=#itemEntries>0
    local artWidth=compact and (hasItems and 104 or 89) or (hasItems and 168 or 130)
    local artX=width-artWidth-pad
    local mainWidth=artX-pad-11
    local color=ready and mint or row.claimed and C.muted or lavender
    local card=W.button(parent,"QuestCard",x,y,width,height,"",false)
    card.BackgroundColor3=Color3.new(1,1,1)
    card.AutoButtonColor=ready and not busy
    card.Active=ready and not busy;card.Selectable=card.Active
    card:SetAttribute("Claimable",ready);card:SetAttribute("QuestKey",row.key)
    Style.round(card,12);W.stroke(card,ready and mint or W.rgb("384363"),ready and 2 or 1)
    local shade=Instance.new("UIGradient")
    shade.Color=ColorSequence.new(ready and W.rgb("234745") or slate,ready and W.rgb("142a30") or night)
    shade.Rotation=90;shade.Parent=card
    if card.Selectable then
        self:action(card,row.key)
        card.Activated:Connect(function() claim("claimQuest",row.key) end)
    end

    local metadata=row.kind=="career" and ("%s · Tier %d of %d"):format(row.title,row.tier,row.tiers) or row.title
    fit(text(card,"QuestName",pad,9,mainWidth,28,metadata,compact and 17 or 19,color),13)
    local goal=fit(text(card,"Title",pad,39,mainWidth,76,row.text,
        compact and 29 or 38,C.white,Enum.Font.GothamBlack),17)
    goal.TextYAlignment=Enum.TextYAlignment.Top
    local progress=("%s / %s"):format(Quests.commas(row.progress),Quests.commas(row.goal))
    local state=row.claimed and (row.kind=="career" and "All tiers claimed" or "Claimed")
        or ready and (busy and "Claiming…" or "Claim reward")
    if state then progress=progress.."   ·   "..state end
    fit(text(card,"Progress",pad,height-56,mainWidth,32,progress,compact and 18 or 22,
        (ready or row.claimed) and mint or C.white),13)
    bar(card,pad,height-20,mainWidth,row.progress/row.goal,(ready or row.claimed) and mint or lavender)

    if row.claimed and row.kind=="career" then return end
    local area=W.box(card,"RewardArt",artX,5,artWidth,height-10,nil,1)
    if hasItems then
        local spacing=artWidth/#itemEntries
        local ring=math.min(compact and 59 or 85,math.floor(spacing)+4)
        self:halo(area,(artWidth-ring)/2,9,ring,color,18)
        for i,entry in itemEntries do
            local item=Catalog.byId[entry.id]
            if not item then continue end
            local size=math.min(compact and 57 or 67,spacing-2)
            local center=(i-.5)*spacing
            Preview.icon(area,item,center-size/2,10,size)
            local amount=item.tokenKind and ("2× %s\n%dm"):format(item.tokenKind=="xp" and "XP" or "Crates",item.minutes)
                or "×"..entry.quantity
            local caption=fit(text(area,"ItemAmount",center-spacing/2,11+size,spacing,34,amount,
                compact and 15 or 17,C.white),10)
            caption.TextXAlignment=Enum.TextXAlignment.Center
        end
    else
        local size=compact and 73 or 88
        self:halo(area,(artWidth-size)/2,8,size,xpGold,20)
        local coinSize=math.floor(size*.60)
        local coin=fill(area,"XPBadge",(artWidth-coinSize)/2,8+(size-coinSize)/2,coinSize,coinSize,
            W.rgb("ffe6a7"),W.rgb("e59b3f"),30)
        coin.ZIndex=2
        W.stroke(coin,W.rgb("fff4c9"),1)
        local glyph=text(coin,"XP",0,0,coinSize,coinSize,"XP",compact and 24 or 29,W.rgb("35200f"),Enum.Font.GothamBlack)
        glyph.TextXAlignment=Enum.TextXAlignment.Center
    end
    local amount=fit(text(area,"Reward",0,height-49,artWidth,37,"+"..Quests.commas(row.xp).." XP",
        compact and 23 or 30,xpGold,Enum.Font.GothamBlack),15)
    amount.TextXAlignment=Enum.TextXAlignment.Center
end

function Board:column(id,heading,rotation,x,y,width,compact,short,busy,claim)
    local inline=rotation and short and width>=315
    local header=text(self.root,heading,x,y,inline and 127 or width,46,heading,(compact or inline) and 34 or 42,C.white,Enum.Font.GothamBlack)
    if rotation then
        local timer=fit(text(self.root,id.."Refresh",inline and x+134 or x,inline and y+12 or y+45,
            inline and width-134 or width,28,"",19,C.muted),14)
        table.insert(self.timers,{label=timer,resetAt=rotation.resetAt})
    end
    local nextY=y+(inline and 49 or rotation and 79 or header.Size.Y.Offset+8)
    local rows=rotation and rotation.list or nil
    local height=compact and 174 or 183
    for _,row in rows or {} do
        self:card(self.root,row,x,nextY,width,height,compact,busy,claim)
        nextY+=height+10
    end
    return nextY
end

function Board:render(tab,view,width,short,busy,claim)
    self:setMotion(false)
    self.root:ClearAllChildren()
    self.dials,self.timers,self.actions,self.first={},{},{},nil
    local compact=width<540
    local height
    if not view then
        text(self.root,"Empty",0,0,width,72,"Loading quests…",29,C.muted)
        height=72
    elseif tab=="challenges" then
        local top=self:bonus(self.root,"weekly",view.weekly,0,0,width,true,compact,short,busy,claim)+(short and 10 or 18)
        local stacked=width<860
        local columnWidth=stacked and width or (width-18)/2
        local dailyEnd=self:column("daily","Daily",view.daily,0,top,columnWidth,compact,short,busy,claim)
        dailyEnd+=self:bonus(self.root,"daily",view.daily,0,dailyEnd,columnWidth,false,compact,short,busy,claim)
        local weeklyEnd=self:column("weekly","Weekly",view.weekly,stacked and 0 or columnWidth+18,
            stacked and dailyEnd+18 or top,columnWidth,compact,short,busy,claim)
        height=math.max(dailyEnd,weeklyEnd)
    else
        local title=tab=="expert" and "Expert milestones" or "Career milestones"
        height=self:column(tab,title,nil,0,0,width,compact,short,busy,claim)
        local cardHeight=compact and 174 or 183
        for _,row in view[tab] do
            self:card(self.root,row,0,height,width,cardHeight,compact,busy,claim)
            height+=cardHeight+10
        end
    end
    self:updateTimers()
    return height
end

return Board
