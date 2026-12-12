local Gui=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local shared=game.ReplicatedStorage.NOVA
local Catalog=require(shared.InventoryCatalog)
local Shop=require(shared.ShopCatalog)
local W=require(script.Parent.Widgets)
local C=W.colors

return function(hud,inventory)
    local toggle=W.button(hud.notice,"DoubleXP",0,13,184,56,"2× Boosts",true)
    toggle.Position=UDim2.new(1,-206,0,13)
    toggle.TextSize=21
    toggle.Visible=false
    W.round(toggle)

    local shade=W.box(hud.gui,"ResultTokens",0,0,0,0,C.ink,100)
    shade.Size=UDim2.fromScale(1,1)
    shade.BackgroundTransparency=.22
    shade.Active=true
    shade.SelectionGroup=true
    for _,side in {"Up","Down","Left","Right"} do
        shade["SelectionBehavior"..side]=Enum.SelectionBehavior.Stop
    end
    shade.Visible=false
    local panel=W.box(shade,"Panel",0,0,820,462,C.panel)
    panel.AnchorPoint=Vector2.new(.5,.5)
    panel.Position=UDim2.fromScale(.5,.5)
    local scale=Instance.new("UIScale")
    scale.Parent=panel
    W.stroke(panel,C.purple,2)
    local art=require(shared.ShopArt)
    local names={xp="Double XP",crate="Double Crates"}
    W.text(panel,"Heading",24,12,600,40,"Boost tokens",29,C.white,Enum.Font.GothamBlack)
    local close=W.button(panel,"Close",676,14,120,52,"Done",false)
    close.TextSize=20
    W.round(close)
    W.text(panel,"Help",24,52,640,26,"Starts now for upcoming matches. Extra tokens extend the timer.",17,C.muted,Enum.Font.Gotham)
    local status=W.text(panel,"Status",24,405,772,48,"",18,C.muted,Enum.Font.Gotham)
    status.TextWrapped=true
    status.TextTruncate=Enum.TextTruncate.None
    local columns={}
    for i,kind in {"xp","crate"} do
        local card=W.box(panel,kind,24+(i-1)*394,90,378,308,C.ink)
        local accent=kind=="xp" and Color3.fromHex("bf95ff") or C.mint
        local corners=Instance.new("UICorner")
        corners.CornerRadius=UDim.new(0,14)
        corners.Parent=card
        local sprite=Instance.new("ImageLabel")
        sprite.Name="TokenSprite"
        sprite.BackgroundTransparency=1
        sprite.Image=art[kind]
        sprite.ScaleType=Enum.ScaleType.Fit
        sprite.Position=UDim2.fromOffset(14,10)
        sprite.Size=UDim2.fromOffset(76,76)
        sprite.Parent=card
        W.text(card,"Name",100,14,268,32,names[kind],25,C.white,Enum.Font.GothamBold)
        local timer=W.text(card,"Timer",100,48,268,28,"",20,accent,Enum.Font.GothamBold)
        columns[kind]={card=card,timer=timer,rows=0}
    end
    local rows={}
    local pending,round,last=false,nil,nil
    local function refresh()
        local data=inventory.data
        local now=workspace:GetServerTimeNow()
        local activeCount=0
        for kind,column in columns do
            local left=(data and data.boosts[kind] or 0)-now
            column.active=left>0
            column.timer.Text=column.active and "Active  ·  "..Shop.clock(left) or "Inactive"
            if column.active then activeCount+=1 end
        end
        toggle.Text=activeCount==0 and "2× Boosts" or activeCount==2 and "2 boosts active" or
            (columns.xp.active and "XP  " or "Crates  ")..Shop.clock(data.boosts[columns.xp.active and "xp" or "crate"]-now)
        local any=false
        for _,row in rows do
            local count=data and data.owned[row.item.id] or 0
            any=any or count>0
            row.count.Text=("%d min   ×%d"):format(row.item.minutes,count)
            local enabled=count>0 and not pending and inventory.profile and inventory.profile.ready and not inventory.busy
            row.use.Active=enabled==true
            row.use.Selectable=row.use.Active
            row.use.AutoButtonColor=row.use.Active
            row.use.BackgroundColor3=row.use.Active and C.purple or C.line
            row.use.Text=count==0 and "None left" or columns[row.item.tokenKind].active and "Add time" or "Activate"
        end
        status.Text=pending and "Activating…" or last or (not inventory.profile or not inventory.profile.ready) and "Inventory unavailable." or not any and "No boost tokens left." or "Double Crates doubles crates won from matches."
    end
    local function hide()
        if shade.Visible and Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(shade) then
            Gui.SelectedObject=toggle.Visible and toggle or nil
        end
        shade.Visible=false
    end
    close.Activated:Connect(hide)
    for _,id in Catalog.tokens do
        local item=Catalog.byId[id]
        local column=columns[item.tokenKind]
        if not column then continue end
        local y=96+column.rows*70
        column.rows+=1
        local count=W.text(column.card,id,20,y,172,58,"",21,C.white,Enum.Font.GothamBold)
        local use=W.button(column.card,"Use_"..id,196,y,164,58,"Activate",true)
        use.TextSize=20
        W.round(use)
        table.insert(rows,{item=item,count=count,use=use})
        use.Activated:Connect(function()
            if pending or not shade.Visible or not use.Active or not hud:resultsReady() then return end
            local key=round
            pending=true
            refresh()
            inventory.useToken(id,function(ok,message)
                pending=false
                if round~=key then return end
                last=ok and ("Added %d minutes of %s."):format(item.minutes,names[item.tokenKind]) or message
                refresh()
                if shade.Visible and Input:GetLastInputType().Name:find("Gamepad") then Gui.SelectedObject=close end
            end)
        end)
    end
    toggle.Activated:Connect(function()
        if not hud:resultsReady() then return end
        last=nil
        refresh()
        shade.Visible=true
        if Input:GetLastInputType().Name:find("Gamepad") then Gui.SelectedObject=close end
    end)
    local elapsed=0
    game:GetService("RunService").Heartbeat:Connect(function(dt)
        local ready=hud:resultsReady() and hud.notice.Visible
        local key=ready and hud.snap.lobby..":"..hud.snap.round or nil
        if key~=round then
            round=key
            toggle.Visible=key~=nil
            hide()
            elapsed=1
        end
        if not ready then return end
        if shade.Visible then
            local size=shade.AbsoluteSize
            scale.Scale=math.max(.1,math.min(1,(size.X-12)/820,(size.Y-12)/462))
        end
        elapsed+=dt
        if elapsed>=1 then elapsed=0;refresh() end
    end)
end
