-- One plain sentence or two on how a player gets an item, read from the live catalog and crate odds.
local Season=require(script.Parent.SeasonOne)
local Mystic=require(script.Parent.Mystic)
local Christmas=require(script.Parent.Christmas)
local PrestigePacks=require(script.Parent.PrestigePacks)
local Progression=require(script.Parent.ProgressionInfo)
local Unlock={}
local seasonSources="duels, Daily check-in, quests or the Shop"

local function chance(crate,id)
    local total,weight=0,nil
    for _,reward in crate and crate.rewards or {} do
        total+=reward.weight
        if reward.id==id then weight=(weight or 0)+reward.weight end
    end
    if not weight or weight<=0 then return nil end
    local percent=100*weight/total
    if percent<.01 then return "<0.01%" end
    return (("%.2f"):format(percent):gsub("0+$",""):gsub("%.$","")).."%"
end

function Unlock.hint(catalog,item)
    if item.default then return "Every player starts with this item." end
    if item.dailyExclusive then return "Log in on 30 days in Season One, then claim Event Horizon in Daily check-in." end
    if item.prestigePack then
        local pack=PrestigePacks.byKey[item.prestigePack]
        if pack.index==1 then return ("Redeem the %s pack in Progression. It is available from the start."):format(pack.name) end
        return ("Reach %s, then redeem the %s pack in Progression."):format(Progression.title(pack.index),pack.name)
    end
    if item.tokenKind then return "Earn this token through Daily check-in, crates or quests, or buy boosts in the Shop." end
    if item.category=="crates" then
        if item.id=="crate_stream" then return "Redeem a Stream Crate code in the lobby." end
        if item.unreleased then return "This crate is not available yet." end
        if item.id==Mystic.id or item.id==Christmas.id then return "Buy this crate in the Shop." end
        return ("Get this crate from %s."):format(seasonSources)
    end
    if item.limited then
        for _,event in require(script.Parent.LimitedEvents) do
            local crate=event.id==item.limited and catalog.byId[event.crateId]
            local odds=chance(crate,item.id)
            if odds then
                return ("%s limited item. Drops from %ss (%s chance).%s"):format(event.name,crate.name,odds,
                    crate.unreleased and " They are not available yet." or "")
            end
        end
    end
    local season,mystic=chance(catalog.byId[Season.id],item.id),chance(catalog.byId[Mystic.id],item.id)
    if season and mystic then
        return ("Drops from %ss (%s) and %ss (%s, Shop only). %ss come from %s."):format(Season.name,season,Mystic.name,mystic,Season.name,seasonSources)
    elseif season then
        return ("Drops from %ss (%s chance). Get them from %s."):format(Season.name,season,seasonSources)
    elseif mystic then
        return ("Drops from %ss (%s chance), sold in the Shop."):format(Mystic.name,mystic)
    end
    return "This item cannot be unlocked right now."
end
return Unlock
