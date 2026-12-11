local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local shared=game.ReplicatedStorage.NOVA
local Catalog=require(shared.InventoryCatalog)
local Reel=require(shared.CrateReel)
local Model=require(script.Parent.LobbyCrateModel)
local Preview=require(script.Parent.InventoryPreview)
local ReelAudio=require(script.Parent.ReelAudio)
local RevealAudio=require(script.Parent.RevealAudio)
local Visuals=require(script.Parent.BatchOneVisuals)

local player=Players.LocalPlayer
local CardCount=5
local Stride=.29
local SpawnTime=.46
local HoldTime=2.1
local MaxCrates=15
local ink=Color3.fromHex("101827")
local LobbyCrates={}

local function label(parent,name,size,position)
    local text=Instance.new("TextLabel")
    text.Name=name;text.Size=size;text.Position=position
    text.BackgroundTransparency=1;text.TextColor3=Color3.new(1,1,1)
    text.Font=Enum.Font.GothamBold;text.TextScaled=true;text.TextTruncate=Enum.TextTruncate.AtEnd
    text.Parent=parent
    return text
end

local function makeReel(parent,anchor,crate)
    local gui=Instance.new("BillboardGui")
    gui.Name="SpectatorReel";gui.Adornee=anchor
    gui.Size=UDim2.fromScale(5.6,1.65);gui.StudsOffsetWorldSpace=Vector3.new(0,2.42,0)
    gui.LightInfluence=0;gui.MaxDistance=70;gui.Enabled=false;gui.Parent=parent
    local panel=Instance.new("Frame")
    panel.Name="Reel";panel.BackgroundColor3=ink;panel.Size=UDim2.fromScale(1,1)
    panel.BorderSizePixel=0;panel.Parent=gui
    local header=label(panel,"CrateType",UDim2.fromScale(1,.23),UDim2.fromScale(0,.015))
    header.Text=crate.name
    local track=Instance.new("Frame")
    track.Name="Track";track.ClipsDescendants=true;track.BackgroundTransparency=1
    track.Size=UDim2.fromScale(.97,.70);track.Position=UDim2.fromScale(.015,.27);track.Parent=panel
    local pin=Instance.new("Frame")
    pin.Name="SelectionPin";pin.BorderSizePixel=0;pin.ZIndex=5
    pin.BackgroundColor3=Color3.fromHex("9fffe1");pin.Size=UDim2.fromScale(.025,.05)
    pin.AnchorPoint=Vector2.new(.5,0);pin.Position=UDim2.fromScale(.5,.24);pin.Parent=panel
    return gui,track,pin
end

local function showCard(card,item,settled)
    if card.icon then
        Visuals.clear(card.icon)
        card.icon:Destroy()
    end
    local icon=Preview.icon(card.frame,item,0,0,1)
    icon.Position=UDim2.fromScale(settled and .06 or .21,.05)
    icon.Size=UDim2.fromScale(settled and .24 or .58,settled and .90 or .71)
    card.icon=icon
    card.name.Position=UDim2.fromScale(settled and .32 or .025,settled and .10 or .75)
    card.name.Size=UDim2.fromScale(settled and .64 or .95,settled and .64 or .21)
    card.name.Text=item.name
    local color=Color3.fromHex(Catalog.rarityColors[item.rarity])
    card.frame.BackgroundColor3=ink:Lerp(color,.29)
    card.bar.BackgroundColor3=color
end

local function makeCard(track)
    local frame=Instance.new("Frame")
    frame.BorderSizePixel=0;frame.AnchorPoint=Vector2.new(.5,0)
    frame.Size=UDim2.fromScale(Stride-.013,1);frame.Visible=false;frame.Parent=track
    local bar=Instance.new("Frame")
    bar.BorderSizePixel=0;bar.Size=UDim2.fromScale(1,.045);bar.Parent=frame
    local name=label(frame,"ItemName",UDim2.fromScale(.95,.21),UDim2.fromScale(.025,.75))
    return {frame=frame,name=name,bar=bar}
end

local function makeRow(parent,receipt,index,count,userId,start)
    local crate=Catalog.byId[receipt.crateId]
    local model,lid,interior,light=Model.new(crate,receipt.spot)
    local gui,track,pin=makeReel(model,interior,crate)
    local cards,winner=Reel.cards(receipt,index,count,userId)
    local delay,duration=Reel.timing(count,index)
    local slots={}
    for slot=1,CardCount do slots[slot]=makeCard(track) end
    model:SetAttribute("OpenerUserId",userId)
    model:SetAttribute("CrateId",crate.id)
    model:SetAttribute("Phase","waiting")
    local reduced=Visuals.reduced()
    local row={model=model,lid=lid,light=light,interior=interior,gui=gui,pin=pin,slots=slots,cards=cards,winner=winner,
        start=start+delay,duration=duration,userId=userId,reduced=reduced,scale=.15}
    if userId~=player.UserId then
        if not reduced then row.reelAudio=ReelAudio.new(interior,"LobbyCrateClick",true) end
        row.revealAudio=RevealAudio.new(interior,true)
    end
    -- Model scaling also scales sound falloff. Set the intended range at full size.
    model:ScaleTo(row.scale)
    model.Parent=parent
    return row
end

local function update(row,now)
    local age=now-row.start
    if age<0 then return true end
    local elapsed=age-SpawnTime
    if elapsed>=row.duration+HoldTime then return false end

    local growth=math.clamp(age/SpawnTime,0,1)
    local scale=row.reduced and 1 or .15+.85*Tween:GetValue(growth,Enum.EasingStyle.Back,Enum.EasingDirection.Out)
    if scale~=row.scale then row.model:ScaleTo(scale);row.scale=scale end
    local open=math.clamp((age-.15)/.32,0,1)
    if open~=row.open then
        row.open=open
        Model.open(row.model,row.lid,scale,math.rad(112)*Tween:GetValue(open,Enum.EasingStyle.Quad,Enum.EasingDirection.Out))
        row.light.Brightness=row.reduced and .45 or open*2.3
    end
    if elapsed<0 then return true end

    row.gui.Enabled=true
    local progress=math.clamp(elapsed/row.duration,0,1)
    if progress==1 then
        if not row.landed then
            row.landed=true
            row.model:SetAttribute("Phase","settled")
            local winner=row.cards[row.winner]
            row.model:SetAttribute("RewardId",winner.id)
            row.pin.Visible=false
            local first=row.slots[1]
            for _,card in row.slots do card.frame.Visible=card==first end
            first.frame.Position=UDim2.fromScale(.5,0)
            first.frame.Size=UDim2.fromScale(1,1)
            showCard(first,winner,true)
            row.light.Color=Color3.fromHex(Catalog.rarityColors[winner.rarity])
            row.interior.Color=row.light.Color
            if row.reelAudio then row.reelAudio:stop() end
            if row.revealAudio and elapsed-row.duration<.5 then row.revealAudio:land() end
        end
        return true
    end
    if not row.rolling then row.rolling=true;row.model:SetAttribute("Phase","spinning") end
    if row.reduced then
        -- Keep the case and timer visible without fast-moving cards.
        local first=row.slots[1]
        if not first.index then
            showCard(first,row.cards[1],true)
            first.index=1;first.name.Text="Opening…";first.frame.Visible=true
            first.frame.Size=UDim2.fromScale(1,1);first.frame.Position=UDim2.fromScale(.5,0)
            row.pin.Visible=false
        end
        return true
    end
    local position=1+(row.winner-1)*Tween:GetValue(progress,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)
    local center=math.floor(position+.5)
    for index=center-2,center+2 do
        local card=row.slots[(index-1)%CardCount+1]
        local item=row.cards[index]
        if item and card.index~=index then showCard(card,item,false);card.index=index end
        card.frame.Visible=item~=nil
        card.frame.Position=UDim2.fromScale(.5+(index-position)*Stride,0)
    end
    if row.reelAudio then row.reelAudio:advance(center) end
    if row.revealAudio and not row.rising and row.duration-elapsed<=RevealAudio.RiseTime then
        row.rising=true
        row.revealAudio:rise()
    end
    return true
end

function LobbyCrates.listen(remote)
    local folder=Instance.new("Folder")
    folder.Name="NOVALobbyCrateEffects";folder.Parent=workspace
    local rows={}
    local enabled=true
    local connection
    local function remove(index)
        local row=table.remove(rows,index)
        row.model:Destroy()
    end
    local function step()
        local now=workspace:GetServerTimeNow()
        for index=#rows,1,-1 do if not update(rows[index],now) then remove(index) end end
        if #rows==0 then connection:Disconnect();connection=nil end
    end
    remote.OnClientEvent:Connect(function(userId,start,receipts)
        if not enabled or not player.Character then return end
        for index=#rows,1,-1 do
            if rows[index].userId==userId then remove(index) end
        end
        for index,receipt in receipts do
            if receipt.spot then
                if #rows>=MaxCrates then remove(1) end
                table.insert(rows,makeRow(folder,receipt,index,#receipts,userId,start))
            end
        end
        if #rows>0 and not connection then connection=Run.RenderStepped:Connect(step) end
    end)
    return function(active)
        enabled=active
        if enabled then return end
        if connection then connection:Disconnect();connection=nil end
        while #rows>0 do remove(#rows) end
    end
end

return LobbyCrates
