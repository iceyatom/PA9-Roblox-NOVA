-- A purchase stocks one token. Only Inventory.unlockPass can spend one.
local Players=game:GetService("Players")
local Market=game:GetService("MarketplaceService")
local shared=game.ReplicatedStorage.NOVA
local Pass=require(shared.BattlePass)

return function(inventory,shop)
    local cooldown=setmetatable({},{__mode="k"})
    local buy=Instance.new("RemoteFunction")
    buy.Name="BuyPassToken"
    buy.OnServerInvoke=function(player,...)
        if select("#",...)~=0 then return false,"Invalid purchase." end
        if (cooldown[player] or 0)>os.clock() then return false,"Please wait before buying again." end
        cooldown[player]=os.clock()+2
        if not shop:canBuyRandomItems(player) then return false,"Premium rewards unavailable." end
        if player.Parent~=Players or not inventory:ready(player) or not inventory.canUse(player) then
            return false,"Return to the lobby and wait for your inventory to load."
        end
        -- Studio uses Roblox's test prompt. Only ProcessReceipt credits the token.
        local ok=pcall(Market.PromptProductPurchase,Market,player,Pass.TokenProductId)
        if not ok then return false,"Roblox could not open this purchase." end
        return true
    end
    buy.Parent=shared
end
