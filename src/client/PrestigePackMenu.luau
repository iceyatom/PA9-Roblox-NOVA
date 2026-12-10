local shared=game.ReplicatedStorage.NOVA
local player=game:GetService("Players").LocalPlayer
local Info=require(shared.ProgressionInfo)
local Packs=require(shared.PrestigePacks)
local Catalog=require(shared.InventoryCatalog)
local Batch=require(script.Parent.BatchOneVisuals)
local RankIcon=require(script.Parent.RankIcon)
local W=require(script.Parent.Widgets)
local Style=require(script.Parent.InventoryStyle)
local C=W.colors
local rarityColor=W.rgb(Packs.rarityColor)
local PackMenu={}
PackMenu.__index=PackMenu
local labels={"Skin","Bullet Skin","Tracer","Background"}

function PackMenu.new(page,selectRank,redeem)
    local self=setmetatable({page=page,cards={},previews={}},PackMenu)
    self.icon=RankIcon.new(page,"PackEmblem",0,0,72)
    self.title=W.text(page,"PackTitle",88,3,480,36,"",28,C.white,Enum.Font.GothamBlack)
    self.rank=W.text(page,"PackRank",89,40,475,24,"",17,rarityColor,Enum.Font.GothamBold)
    self.previous=Style.button(page,"PreviousPack",644,13,112,52,"‹ Previous",false)
    self.next=Style.button(page,"NextPack",768,13,124,52,"Next ›",false)
    self.previous.Activated:Connect(function() selectRank(-1) end)
    self.next.Activated:Connect(function() selectRank(1) end)
    for i,label in labels do
        local card=W.box(page,"PackPiece"..i,0,0,0,0,C.ink)
        W.stroke(card,C.line)
        local title=W.text(card,"Type",0,0,0,26,label,17,C.white,Enum.Font.GothamBold)
        title.Size=UDim2.new(1,0,0,26)
        title.TextXAlignment=Enum.TextXAlignment.Center
        local artwork=W.box(card,"Artwork",0,0,0,0,nil,2)
        artwork.AnchorPoint=Vector2.new(.5,.5)
        artwork.Position=UDim2.fromScale(.5,.57)
        self.cards[i]={root=card,art=artwork}
    end
    self.status=W.text(page,"PackStatus",0,278,500,66,"",17,C.muted,Enum.Font.GothamBold)
    self.status.TextWrapped=true
    self.status.TextTruncate=Enum.TextTruncate.None
    self.redeem=Style.button(page,"RedeemPack",624,280,268,60,"",true)
    self.redeem.Activated:Connect(redeem)
    self:layout(false)
    return self
end

function PackMenu:layout(portrait,compact)
    local badge=compact and 56 or portrait and 60 or 72
    self.icon.Size=UDim2.fromOffset(badge,badge)
    self.title.Position=UDim2.fromOffset(portrait and 70 or 88,compact and 0 or 3)
    self.title.Size=UDim2.fromOffset(portrait and 350 or 480,36)
    self.rank.Position=UDim2.fromOffset(portrait and 71 or 89,compact and 32 or 40)
    self.previous.Position=UDim2.fromOffset(portrait and 0 or 644,portrait and 73 or compact and 2 or 13)
    self.next.Position=UDim2.fromOffset(portrait and 308 or 768,portrait and 73 or compact and 2 or 13)
    for i,card in self.cards do
        local x=portrait and ((i-1)%2)*222 or (i-1)*225
        local y=portrait and 140+math.floor((i-1)/2)*142 or compact and 63 or 89
        card.root.Position=UDim2.fromOffset(x,y)
        card.root.Size=UDim2.fromOffset(portrait and 210 or 217,portrait and 130 or compact and 136 or 162)
        card.art.Size=UDim2.fromOffset(i==1 and 92 or i==2 and 72 or 184,i==1 and 92 or i==2 and 72 or i==3 and 52 or 86)
    end
    self.status.Position=UDim2.fromOffset(0,portrait and 414 or compact and 211 or 278)
    self.status.Size=UDim2.fromOffset(portrait and 434 or 595,portrait and 38 or 66)
    self.redeem.Position=UDim2.fromOffset(portrait and 0 or 624,portrait and 461 or compact and 213 or 280)
    self.redeem.Size=UDim2.fromOffset(portrait and 432 or 268,60)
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
        self.title.Text=pack.name
        self.rank.Text=Info.title(index).."  /  "..Packs.rarity
        RankIcon.set(self.icon,{prestige=math.min(index-1,10),master=index==12})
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
    self.previous.Active=index>1; self.previous.Selectable=self.previous.Active
    self.next.Active=index<#Packs.list; self.next.Selectable=self.next.Active
    self.previous.TextTransparency=self.previous.Active and 0 or .45
    self.next.TextTransparency=self.next.Active and 0 or .45
end
return PackMenu
