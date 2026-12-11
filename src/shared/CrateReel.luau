local Catalog=require(script.Parent.InventoryCatalog)
local Reel={RollTime=5.8,Stagger=.24}

function Reel.timing(count,index)
    if count==1 then return 0,Reel.RollTime end
    return (index-1)*Reel.Stagger,Reel.RollTime+index*.13
end

-- Both views sample the same decorative cards. The inventory receipt fixes the winner.
function Reel.cards(receipt,index,count,userId)
    local seed=userId%2147483647
    for byte=1,#receipt.requestId do
        seed=(seed*31+string.byte(receipt.requestId,byte))%2147483647
    end
    local random=Random.new(seed)
    local winner=count==1 and 36 or 32+index
    local crate=Catalog.byId[receipt.crateId]
    local cards={}
    for slot=1,count==1 and 43 or 40 do
        cards[slot]=Catalog.byId[slot==winner and receipt.itemId or Catalog.roll(crate,random:NextNumber())]
    end
    return cards,winner
end

return Reel
