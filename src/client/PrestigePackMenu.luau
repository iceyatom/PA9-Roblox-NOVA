local shared=game.ReplicatedStorage.NOVA
local player=game:GetService("Players").LocalPlayer
local Info=require(shared.ProgressionInfo)
local Packs=require(shared.PrestigePacks)
local Catalog=require(shared.InventoryCatalog)
local Batch=require(script.Parent.BatchOneVisuals)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local C=W.colors
local rarityColor=W.rgb(Packs.rarityColor)
local PackMenu={}
PackMenu.__index=PackMenu
local labels={"Skin","Bullet Skin","Tracer","Background"}

function PackMenu.new(page,redeem)
    local self=setmetatable({page=page,cards={},previews={}},PackMenu)
    self.title=W.text(page,"PackTitle",0,0,500,30,"",19,rarityColor,Enum.Font.GothamBold)
    for i,label in labels do
        local card=W.box(page,"PackPiece"..i,0,0,0,0,C.ink)
        Style.surface(card,8)
        local title=W.text(card,"Type",0,0,0,23,label,13,C.white,Enum.Font.GothamBold)
        title.Size=UDim2.new(1,0,0,23)
        title.TextXAlignment=Enum.TextXAlignment.Center
        local artwork=W.box(card,"Artwork",0,0,0,0,nil,2)
        artwork.AnchorPoint=Vector2.new(.5,.5)
        artwork.Position=UDim2.fromScale(.5,.62)
        self.cards[i]={root=card,art=artwork}
    end
    self.status=W.text(page,"PackStatus",0,143,360,44,"",14,C.muted,Enum.Font.GothamBold)
    self.status.TextWrapped=true
    self.status.TextTruncate=Enum.TextTruncate.None
    self.redeem=Style.button(page,"RedeemPack",374,143,154,42,"",true)
    self.redeem.TextSize=16
    self.redeem.Activated:Connect(redeem)
    return self
end

function PackMenu:layout(width)
    local cardWidth=(width-24)/4
    self.title.Size=UDim2.fromOffset(width,30)
    for i,card in self.cards do
        card.root.Position=UDim2.fromOffset((i-1)*(cardWidth+8),34)
        card.root.Size=UDim2.fromOffset(cardWidth,95)
        card.art.Size=UDim2.fromOffset(i==1 and 60 or i==2 and 51 or cardWidth-12,i==1 and 60 or i==2 and 51 or i==3 and 34 or 58)
    end
    self.status.Size=UDim2.fromOffset(width-166,44)
    self.redeem.Position=UDim2.fromOffset(width-154,143)
end

function PackMenu:preload(index)
    -- All four pieces use the same atlas. Request the closest packs first.
    for _,step in {0,1,-1,2,-2} do
        local target=index+step
        local pack=Packs.list[target]
        if not pack then continue end
        Batch.preload(pack.items[1])
        if self.previews[target] then continue end
        local previews={}
        for i,card in self.cards do
            local image=Instance.new("ImageLabel")
            image.Name=pack.key
            image.Size=UDim2.fromScale(1,1)
            image.BackgroundTransparency=1
            image.Visible=false
            Batch.apply(image,Catalog.byId[pack.items[i].id])
            image.Parent=card.art
            previews[i]=image
        end
        self.previews[target]=previews
    end
end

function PackMenu:update(index,data,busy,message)
    local pack=Packs.list[index]
    if self.index~=index then
        self:preload(index)
        if self.index then
            for _,image in self.previews[self.index] do image.Visible=false end
        end
        for _,image in self.previews[index] do image.Visible=true end
        self.index=index
        self.title.Text=pack.name.." pack"
    end
    local owned=bit32.btest(player:GetAttribute("RedeemedPrestigePacks") or 0,2^(index-1))
    local reached=Packs.reached(data,pack)
    local ready=player:GetAttribute("InventoryReady")==true and player:GetAttribute("ProgressionReady")==true
    local active=reached and not owned and ready and not busy
    self.redeem.Active=active; self.redeem.Selectable=active; self.redeem.AutoButtonColor=active
    self.redeem.BackgroundColor3=active and C.purple or C.line
    self.redeem.Text=busy and "Redeeming…" or owned and "Redeemed" or not ready and "Loading…" or reached and "Redeem pack" or "Locked"
    self.status.Text=message or (owned and "All four items are in your inventory."
        or not ready and "Waiting for your profile…" or reached and "Adds all four items to your inventory."
        or "Reach "..Info.title(index).." to redeem this pack.")
end
return PackMenu
