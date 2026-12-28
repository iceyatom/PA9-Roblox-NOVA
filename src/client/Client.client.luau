local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local core=game:GetService("StarterGui")
local UIS=game:GetService("UserInputService")
local mobile=UIS.TouchEnabled
local collection=game:GetService("CollectionService")
local Portrait=require(script.Parent.Portrait)
local portraitTag="NOVASideDuelPortrait"
local portraitConnections={}
local function bindSidePortrait(image)
    if portraitConnections[image] then return end
    local function update()
        Portrait.set(image,image:GetAttribute("OccupantUserId"))
    end
    portraitConnections[image]=image:GetAttributeChangedSignal("OccupantUserId"):Connect(update)
    update()
end
collection:GetInstanceAddedSignal(portraitTag):Connect(bindSidePortrait)
collection:GetInstanceRemovedSignal(portraitTag):Connect(function(image)
    local connection=portraitConnections[image]
    if connection then connection:Disconnect();portraitConnections[image]=nil end
end)
for _,image in collection:GetTagged(portraitTag) do bindSidePortrait(image) end
-- Cursor opt-in is exposed on some engine channels; otherwise CoreScripts own the default.
pcall(function() core.VirtualCursorMode=Enum.VirtualCursorMode.Enabled end)
local player=Players.LocalPlayer
local shared=game.ReplicatedStorage:WaitForChild("NOVA")
local input=shared:WaitForChild("Input")
local state=shared:WaitForChild("State")
local settings=require(script.Parent.ControlSettings).new()
local W=require(script.Parent.Widgets)
local loading=Instance.new("ScreenGui")
loading.Name="NOVAJoining";loading.ResetOnSpawn=false;loading.DisplayOrder=100
loading.IgnoreGuiInset=true;loading.Parent=player:WaitForChild("PlayerGui")
local backdrop=W.box(loading,"Backdrop",0,0,0,0,W.colors.ink)
backdrop.Size=UDim2.fromScale(1,1);backdrop.InputSink=Enum.InputSink.All
local joining=W.text(backdrop,"Status",0,0,0,0,"Loading NOVA…",24,W.colors.white,Enum.Font.GothamBold)
joining.Size=UDim2.fromScale(1,1);joining.TextXAlignment=Enum.TextXAlignment.Center
task.delay(12,function()
    if loading.Parent then joining.Text="Still loading your profile…" end
end)
local hud=require(script.Parent.Hud).new(player:WaitForChild("PlayerGui"),settings)
local arena=require(script.Parent.Arena).new(hud.stage)
hud.resizeArena=function(width,height) arena:fit(width,height) end
hud:resize()
local roller=require(script.Parent.MapRoller).new(hud.stage,mobile)
hud.mapCode.Text=("MAP %s"):format(arena.map.code)
hud.mapTitle.Text=arena.map.title
local lobbyMusic=require(script.Parent.LobbyMusic).new()
local duelMusic=require(script.Parent.DuelMusic).new()
local setSideInviteAvailable=require(script.Parent.SideDuelInvite).new(player,shared:WaitForChild("SideDuelInvite"))
local inDuel
local snapshot,seat,sequence
local function fire(kind,a,b)
    if not snapshot or not seat then return end
    if kind=="fire" then sequence+=1; a=sequence end
    input:FireServer(kind,snapshot.lobby,snapshot.round,a,b)
end
hud.resultBanner.getBindings=function() return settings.bindings end
local clear,showTouch=require(script.Parent.Input).connect(fire,function()
    return not settings.opened and seat and snapshot.phase=="Playing"
end,settings,player.PlayerGui)
local settingsMenu=require(script.Parent.SettingsMenu).new(player.PlayerGui,settings,clear)
local progressionHud,progressionMenu=require(script.Parent.ProgressionHud).new(player.PlayerGui,clear)
local inventory=require(script.Parent.InventoryMenu).new(player.PlayerGui,clear)
require(script.Parent.ResultTokens)(hud,inventory)
local setLobbyCrates=require(script.Parent.LobbyCrates).listen(shared:WaitForChild("LobbyCrates"))
local shop
shop=require(script.Parent.ShopMenu).new(player.PlayerGui,clear,nil,{
    profile=function() return inventory.profile end,
    crates=function(id) shop:setOpen(false); inventory:showCrates(id) end,
    contents=function(id) shop:setOpen(false); inventory:showCrateContents(id) end,
})
local function inventoryProfile() return inventory.profile end
local daily=require(script.Parent.DailyRewardsMenu).new(player.PlayerGui,clear,nil,inventoryProfile)
local stats=require(script.Parent.StatsMenu).new(player.PlayerGui,clear,nil,inventoryProfile)
local quests=require(script.Parent.QuestsMenu).new(player.PlayerGui,clear,nil,inventoryProfile)
local collections=require(script.Parent.CollectionsMenu).new(player.PlayerGui,clear,nil,inventoryProfile)
local codes=require(script.Parent.PromoMenu).new(player.PlayerGui,clear,settingsMenu.launcher,inventory)
local playMenu=require(script.Parent.PlayMenu).new(player,shared:WaitForChild("LobbyPlay"))
local battlePass=require(script.Parent.BattlePassMenu).new(player.PlayerGui,clear,settingsMenu.launcher,inventory)
local menus={progressionMenu,inventory,shop,daily,battlePass,stats,quests,collections,codes,settingsMenu,playMenu}
local mobileLobby
local tutorial
if mobile then
    mobileLobby=require(script.Parent.MobileLobby).new(player.PlayerGui,
        {progressionMenu,inventory,shop,daily,battlePass},{settingsMenu,codes,quests,collections,stats},shop.chipRow,
        function(toggle) return not tutorial or tutorial:allowsDrawer(toggle) end)
else
    -- Short windows move some launchers into the right column. Follow the
    -- last button still on the left, leaving the same gap as the other rows.
    local row=shop.chipRow
    local buttons={shop.launcher,daily.launcher,stats.launcher,quests.launcher,collections.launcher}
    local function placeBoosts()
        local anchor=shop.launcher
        local x=anchor.Position.X.Offset
        local bottom=0
        for _,button in buttons do
            if button.Position.X==anchor.Position.X then
                bottom=math.max(bottom,button.Position.Y.Offset+button.Size.Y.Offset)
            end
        end
        local y=bottom+8
        local viewport=shop.gui.AbsoluteSize
        local dock=playMenu.dock
        local bottomLimit=viewport.Y-12
        if (viewport.X-dock.Size.X.Offset)/2<x+row.Size.X.Offset+8 then
            bottomLimit=viewport.Y+dock.Position.Y.Offset-dock.Size.Y.Offset-8
        end
        shop.stackBoosts=false
        if y+row.Size.Y.Offset>bottomLimit then
            x+=anchor.Size.X.Offset+8
            -- Keep both timers inside the gap between columns on narrow desktops.
            shop.stackBoosts=viewport.X<2*x+row.Size.X.Offset
            local height=shop.stackBoosts and 64 or row.Size.Y.Offset
            y=anchor.Position.Y.Offset+(anchor.Size.Y.Offset-height)/2
        end
        row.Position=UDim2.fromOffset(x,y)
    end
    for _,button in buttons do button:GetPropertyChangedSignal("Position"):Connect(placeBoosts) end
    shop.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeBoosts)
    placeBoosts()
end
local function openMenu()
    for _,menu in menus do
        if menu.gui:GetAttribute("MenuOpen") then return menu end
    end
end
local function canOpenMenu(menu)
    return openMenu()==nil and (not tutorial or tutorial:allowsMenu(menu))
end
daily.afterDaily=function()
    if shop.restricted==false and canOpenMenu(shop) and not shop.pending and not shop.delivery then
        return shop:showChristmas()
    end
end
daily.canAutoOpen=function() return canOpenMenu(daily) end
local Style=require(script.Parent.InventoryStyle)
local launchers={}
for _,menu in menus do
    menu.beforeOpen=function() return canOpenMenu(menu) end
    local gui,launcher=menu.gui,menu.launcher
    local shade=W.box(launcher,"MenuLocked",0,0,0,0,W.colors.ink,50)
    shade.Size=UDim2.fromScale(1,1);shade.BackgroundTransparency=.30
    Style.round(shade,10)
    launchers[menu]={shade=shade,closedOrder=gui.DisplayOrder}
end
local function syncMenus()
    local current=openMenu()
    setSideInviteAvailable(not inDuel and current==nil)
    for menu,appearance in launchers do
        local launcher=menu.launcher
        local blocked=current~=nil and current~=menu
        launcher.Interactable=not blocked
        launcher.Active=not blocked
        launcher.Selectable=not blocked
        launcher.AutoButtonColor=not blocked and menu~=playMenu
        appearance.shade.Visible=blocked
        menu.gui.DisplayOrder=menu==current and 20 or appearance.closedOrder
    end
    if not current then settingsMenu:layout() end
end
for _,menu in menus do menu.gui:GetAttributeChangedSignal("MenuOpen"):Connect(syncMenus) end
syncMenus()
tutorial=require(script.Parent.FirstTimeTutorial).new(player.PlayerGui,daily,inventory,progressionMenu,mobileLobby,openMenu)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt,triggeredPlayer)
    if triggeredPlayer==player and prompt:GetAttribute("NOVASeasonCrateShop")==true then
        shop:openCrateOffers(prompt:GetAttribute("CrateSection"))
    end
end)
settingsMenu.selectionOnClose=function()
    if not snapshot then return nil end
    if snapshot.bracket then return not snapshot.bracket.started and hud.bracket.leave or nil end
    return snapshot.phase=="Results" and hud:resultsReady() and (snapshot.session and snapshot.session.complete and hud.leave or hud.rematch) or snapshot.phase=="Waiting" and not hud.resultBanner.blocked and hud.leave or nil
end
task.spawn(function() settings:load() end)
hud.onBot=function(level) if snapshot and seat and not hud.resultBanner.blocked and (snapshot.phase~="Results" or hud:resultsReady()) then fire("bot",level) end end
hud.rematch.Activated:Connect(function() if hud:resultsReady() and hud.rematch.Active then fire("rematch") end end)
hud.bracket.leave.Activated:Connect(function()
    if snapshot and snapshot.bracket and not snapshot.bracket.started then fire("leave") end
end)
hud.leave.Activated:Connect(function() if snapshot and not hud.resultBanner.blocked and (snapshot.phase~="Results" or hud:resultsReady()) then fire("leave") end end)
local openAfterLobby=false
hud.openChest.Activated:Connect(function()
    if snapshot and not snapshot.tutorial and hud:resultsReady() and snapshot.winner==seat and snapshot.chest and snapshot.chest.status=="Chest earned" and snapshot.chest.receipt and snapshot.chest.receipt.awarded and hud.chestRoll.settled then
        hud.chestRoll:dismiss();openAfterLobby=true; fire("leave")
    end
end)
local record
if Run:IsStudio() then record=require(script.Parent.Diagnostics).attach(hud,arena,shared:WaitForChild("StudioControls")) end
-- The lobby uses the normal Roblox character, camera and core UI. The duel uses the 2D stage.
local function setMode(duel)
    if inDuel==duel then return end
    inDuel=duel
    setSideInviteAvailable(not duel and openMenu()==nil)
    tutorial:setLobby(not duel)
    setLobbyCrates(not duel)
    lobbyMusic:setActive(not duel)
    settingsMenu:setAvailable(not duel)
    hud.gui.Enabled=duel
    if mobileLobby then mobileLobby.Enabled=not duel end
    progressionHud.Enabled=not duel
    if duel then progressionMenu:setOpen(false) end
    inventory:setAvailable(not duel)
    shop:setAvailable(not duel)
    daily:setAvailable(not duel)
    battlePass:setAvailable(not duel)
    stats:setAvailable(not duel)
    quests:setAvailable(not duel)
    collections:setAvailable(not duel)
    codes:setAvailable(not duel)
    playMenu:setAvailable(not duel)
    local camera=workspace.CurrentCamera
    if camera then
        camera.CameraType=duel and Enum.CameraType.Scriptable or Enum.CameraType.Custom
        local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if not duel and humanoid then camera.CameraSubject=humanoid end
    end
    pcall(function() core:SetCoreGuiEnabled(Enum.CoreGuiType.All,not duel) end)
    if not duel then pcall(function() core:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false) end) end
end
player.CharacterAdded:Connect(function(character)
    local camera=workspace.CurrentCamera
    if camera and not inDuel then
        camera.CameraType=Enum.CameraType.Custom
        camera.CameraSubject=character:WaitForChild("Humanoid")
    end
end)
state.OnClientEvent:Connect(function(nextState)
    if loading.Parent then loading:Destroy() end
    if nextState.phase=="Lobby" then
        snapshot,seat=nil,nil
        clear()
        roller:hide()
        duelMusic:transition(nextState)
        setMode(false)
        if showTouch then showTouch(false) end
        arena:clearShots()
        if openAfterLobby then openAfterLobby=false; inventory:openVictoryChest() end
        return
    end
    local previous=snapshot
    if previous and previous.lobby==nextState.lobby and not nextState.bracket then
        nextState.bracket=previous.bracket
    end
    snapshot=nextState
    seat=nil
    for i,p in snapshot.players do if p.uid==player.UserId then seat=i end end
    if not seat then return end
    setMode(true)
    arena:setMap(snapshot.mapId)
    arena.field.Visible=snapshot.phase~="Selecting"
    hud.mapCode.Text=snapshot.phase=="Selecting" and "MAP --" or ("MAP %s"):format(arena.map.code)
    hud.mapTitle.Text=snapshot.phase=="Selecting" and "Selecting arena" or arena.map.title
    roller:update(snapshot)
    local newDuel=not previous or previous.lobby~=snapshot.lobby or previous.round~=snapshot.round
    if newDuel then sequence=0 end
    if newDuel or previous.phase~=snapshot.phase then
        duelMusic:transition(snapshot)
        clear()
        if record then record(("Round %d: %s"):format(snapshot.round,snapshot.phase)) end
    end
    if record and previous and not newDuel then
        for i,p in snapshot.players do
            if p.hp<previous.players[i].hp then record(("P%d hit with %d HP remaining"):format(i,p.hp)) end
        end
    end
    hud:update(snapshot,seat)
    if showTouch then showTouch(snapshot.phase=="Playing") end
    if not settings.opened and (newDuel or previous.phase~=snapshot.phase)
        and game:GetService("UserInputService"):GetLastInputType().Name:sub(1,7)=="Gamepad" then
        game:GetService("GuiService").SelectedObject=settingsMenu.selectionOnClose()
    end
    arena:update(snapshot,os.clock())
end)
Run.RenderStepped:Connect(function(dt) if snapshot then arena:draw(os.clock(),dt) end; hud:tick(); roller:tick() end)
-- Keep check-in, shop prompts and lobby music off until the server routes this profile.
setMode(true)
input:FireServer("ready")
