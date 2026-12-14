-- Robux item shop. Prices shown here are display copies; Roblox charges the developer product's own price.
-- productId is the Roblox developer product for each offer (0 = not created yet; see README "Item shop").
local Season=require(script.Parent.SeasonOne)
local Mystic=require(script.Parent.Mystic)
local Christmas=require(script.Parent.Christmas)
local Shop={ChristmasCosts={christmas_1=2,christmas_5=10,christmas_10=20},CrateId=Season.id,LedgerLimit=64,MaxBoostSeconds=366*86400}
Shop.sections={
    {id="xp",name="Double XP",unit="Double XP",
        blurb="Every duel pays double XP while a token is active. Buying more adds time."},
    {id="crate",name="Double Crates",unit="Double Crates",
        blurb="Crates won from match wins are doubled while a token is active. Buying more adds time."},
    {id="crates",crateId=Season.id,icon=Season.icon,name=Season.name.."s",unit=Season.name,
        blurb="Each crate holds one collectible cosmetic. Duplicates pay Shards."},
    {id="mystic",crateId=Mystic.id,icon=Mystic.icon,name="Mystic Crates",unit=Mystic.name,
        blurb="One Legendary or Cosmic Season 1 item. Duplicates pay Shards."},
    {id="christmas",crateId=Christmas.id,icon=Christmas.icon,name="Christmas Crates",unit=Christmas.name,
        blurb="One Christmas cosmetic per crate. Duplicates pay Shards."},
}
Shop.products={
    {id="xp_15",section="xp",minutes=15,price=99,productId=3730608242},
    {id="xp_30",section="xp",minutes=30,price=159,listPrice=198,productId=3730608283},
    {id="xp_60",section="xp",minutes=60,price=316,listPrice=396,productId=3730608303},
    {id="crate2x_15",section="crate",minutes=15,price=149,productId=3730608412},
    {id="crate2x_30",section="crate",minutes=30,price=238,listPrice=298,productId=3730608516},
    {id="crate2x_60",section="crate",minutes=60,price=476,listPrice=596,productId=3730608550},
    {id="crates_1",section="crates",quantity=1,price=19,productId=3730605879},
    {id="crates_5",section="crates",quantity=5,price=76,listPrice=95,productId=3730607863},
    {id="crates_10",section="crates",quantity=10,price=152,listPrice=190,productId=3730607934},
    {id="crates_50",section="crates",quantity=50,price=760,listPrice=950,productId=3730607984},
    {id="crates_100",section="crates",quantity=100,price=1241,listPrice=1900,productId=3730608105},
    {id="mystic_1",section="mystic",quantity=1,price=119,productId=3743853901},
    {id="mystic_5",section="mystic",quantity=5,price=476,listPrice=595,productId=3743853960},
    {id="mystic_10",section="mystic",quantity=10,price=952,listPrice=1190,productId=3743854005},
    {id="christmas_1",section="christmas",quantity=1,price=29,productId=3745671904},
    {id="christmas_5",section="christmas",quantity=5,price=116,listPrice=145,productId=3745671932},
    {id="christmas_10",section="christmas",quantity=10,price=232,listPrice=290,productId=3745671958},
}
Shop.byId,Shop.byProductId,Shop.sectionById={},{},{}
for _,section in Shop.sections do Shop.sectionById[section.id]=section; section.products={} end
for _,product in Shop.products do
    assert(not Shop.byId[product.id],"Duplicate shop product "..product.id)
    Shop.byId[product.id]=product
    if product.productId~=0 then
        assert(not Shop.byProductId[product.productId],"Duplicate developer product for "..product.id)
        Shop.byProductId[product.productId]=product
    end
    table.insert(Shop.sectionById[product.section].products,product)
end
function Shop.title(product)
    if product.quantity then return ("%d CRATE%s"):format(product.quantity,product.quantity==1 and "" or "S") end
    return ("%d MINUTES"):format(product.minutes)
end
-- Whole percent saved against the struck-through list price.
function Shop.savings(product)
    if not product.listPrice or product.listPrice<=product.price then return 0 end
    return math.floor(100*(1-product.price/product.listPrice)+.5)
end
function Shop.commas(n)
    local text=tostring(n)
    while true do
        local replaced,count=text:gsub("^(%d+)(%d%d%d)","%1,%2")
        text=replaced
        if count==0 then return text end
    end
end
-- mm:ss under an hour, otherwise h:mm:ss.
function Shop.clock(seconds)
    seconds=math.max(0,math.ceil(seconds))
    local h,m,s=math.floor(seconds/3600),math.floor(seconds%3600/60),seconds%60
    return h>0 and ("%d:%02d:%02d"):format(h,m,s) or ("%d:%02d"):format(m,s)
end
return Shop
