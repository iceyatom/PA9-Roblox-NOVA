local Gui=game:GetService("GuiService")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local shared=game.ReplicatedStorage.NOVA
local Ranks=require(shared.RankIcons)
local Catalog=require(shared.InventoryCatalog)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local Batch=require(script.Parent.BatchOneVisuals)
local ItemUnlock=require(script.Parent.ItemUnlock)
local Audio=require(script.Parent.RevealAudio)
local C=W.colors
local Reveal={}; Reveal.__index=Reveal
local width,height=480,480
local names={"Skin","Bullet Skin","Tracer","Background"}
local artworkSizes={Vector2.new(80,80),Vector2.new(72,72),Vector2.new(160,48),Vector2.new(160,76)}

local function centered(parent,name,x,y,w,h,value,size,color,font)
    local label=W.text(parent,name,x,y,w,h,value,size,color,font or Enum.Font.GothamBold)
    label.TextXAlignment=Enum.TextXAlignment.Center
    return label
end

function Reveal.new(gui,onDone)
    return setmetatable({gui=gui,onDone=onDone},Reveal)
end

function Reveal:hide(notify)
    if not self.root then return end
    if self.unlock then self.unlock:destroy(); self.unlock=nil end
    if self.fade then self.fade:Cancel(); self.fade=nil end
    self.root:Destroy()
    self.root=nil
    if notify then self.onDone() end
end

function Reveal:show(pack)
    self:hide(false)
    local root=W.box(self.gui,"PrestigePackReveal",0,0,0,0,C.ink,41)
    self.root=root
    root.Size=UDim2.fromScale(1,1)
    root.Active=true
    root:SetAttribute("PackKey",pack.key)
    Gui.SelectedObject=nil

    local stage=W.box(root,"Stage",0,0,width,height)
    stage.AnchorPoint=Vector2.new(.5,.5)
    stage.Position=UDim2.fromScale(.5,.5)
    local fit=Instance.new("UIScale"); fit.Parent=stage
    local function resize()
        local screen=root.AbsoluteSize
        local margin=math.clamp(math.min(screen.X,screen.Y)*.035,12,24)
        fit.Scale=math.max(.01,math.min(1.6,(screen.X-margin)/width,(screen.Y-margin)/height))
    end
    root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()

    local summary=Instance.new("CanvasGroup")
    summary.Name="RewardSummary"
    summary.Size=UDim2.fromScale(1,1)
    summary.BackgroundColor3=C.panel
    summary.Visible=false
    summary.Parent=stage
    Style.round(summary,12)
    centered(summary,"Heading",16,18,448,22,"PRESTIGE PACK REDEEMED",15,C.mint)
    centered(summary,"PackName",16,42,448,42,pack.name,29,C.white,Enum.Font.GothamBlack)

    for i,item in pack.items do
        local card=W.box(summary,"Reward"..i,20+((i-1)%2)*226,98+math.floor((i-1)/2)*132,214,120,C.ink)
        Style.surface(card,8)
        local image=Instance.new("ImageLabel")
        image.Name="Artwork"
        image.AnchorPoint=Vector2.new(.5,.5)
        image.Position=UDim2.fromOffset(107,48)
        image.Size=UDim2.fromOffset(artworkSizes[i].X,artworkSizes[i].Y)
        image.BackgroundTransparency=1
        Batch.apply(image,Catalog.byId[item.id])
        image.Parent=card
        centered(card,"Type",8,91,198,23,names[i],15,C.white)
    end

    centered(summary,"Confirmation",16,366,448,35,"All four cosmetics were added to your inventory.",15,C.muted)
    local done=Style.button(summary,"Continue",128,412,224,44,"Continue",true)
    done.Activated:Connect(function() self:hide(true) end)
    done.NextSelectionUp=done; done.NextSelectionDown=done
    done.NextSelectionLeft=done; done.NextSelectionRight=done

    local reduced=Batch.reduced()
    local function showSummary()
        if self.unlock then self.unlock:destroy(); self.unlock=nil end
        summary.Visible=true
        if not reduced then
            summary.GroupTransparency=1
            self.fade=Tween:Create(summary,TweenInfo.new(.22,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{GroupTransparency=0})
            self.fade:Play()
        end
        if UIS:GetLastInputType().Name:sub(1,7)=="Gamepad" then Gui.SelectedObject=done end
    end

    if reduced then
        Audio.new(root):land()
        showSummary()
    else
        self.unlock=ItemUnlock.new(stage,{id=pack.key,category="shop",image=Ranks.entries[pack.index].image},showSummary,height)
        self.unlock:play()
    end
end

return Reveal
