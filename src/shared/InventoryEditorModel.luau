-- Shared validation/application for the Studio editor and runtime catalog.
local Model={}
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
function Model.copy(value)
    if type(value)~="table" then return value end
    local result={}; for k,v in value do result[k]=Model.copy(v) end; return result
end
-- Reserve each available rarity's share, then divide it equally among its active items.
-- An empty rarity is omitted and the remaining rarity shares are normalized.
function Model.rarityRewards(rewards,byId,chances,edits)
    local result,counts,rarities={},{},{}
    for _,reward in rewards do
        local item=byId[reward.id]
        local edit=edits and edits.items[reward.id] or {}
        if item and not edit.deleted then
            local rarity=edit.rarity or item.rarity
            assert(finite(chances[rarity]) and chances[rarity]>0,"Missing rarity chance: "..rarity)
            counts[rarity]=(counts[rarity] or 0)+1;rarities[reward.id]=rarity
            table.insert(result,{id=reward.id})
        end
    end
    local total=0;for rarity in counts do total+=chances[rarity] end
    for _,reward in result do
        local rarity=rarities[reward.id]
        reward.weight=100*chances[rarity]/total/counts[rarity]
    end
    return result
end
local function validText(value,limit)
    return type(value)=="string" and #value<=limit and value:match("%S")~=nil and not value:find("%c")
end
local function inheritedCollection(item)
    return item.collectionId or (item.setName and "set:"..item.setName)
end
function Model.collectionDefinitions(base,edits)
    local definitions={}
    for _,item in base.items do
        local id=inheritedCollection(item)
        if id then definitions[id]={id=id,name=item.collectionName or item.setName or id,builtin=true} end
    end
    for id,edit in edits.collections or {} do
        if type(edit)=="table" then
            local original=definitions[id]
            definitions[id]={id=id,name=edit.name or (original and original.name),builtin=original~=nil,deleted=edit.deleted==true}
        end
    end
    return definitions
end
function Model.collectionFor(item,edits,definitions)
    local override=(edits.items[item.id] or {}).collectionId
    if override==false then return nil end
    local id=override or inheritedCollection(item)
    local group=id and definitions[id]
    return group and not group.deleted and id or nil
end
function Model.collectionGroups(base,edits,showDeleted)
    local definitions=Model.collectionDefinitions(base,edits)
    local groups,byId,unassigned={},{},{}
    for id,definition in definitions do if not definition.deleted then
        local group={id=id,name=definition.name,builtin=definition.builtin,items={}}
        table.insert(groups,group);byId[id]=group
    end end
    for _,item in base.items do if showDeleted or not (edits.items[item.id] or {}).deleted then
        local id=Model.collectionFor(item,edits,definitions)
        table.insert(id and byId[id].items or unassigned,item)
    end end
    table.sort(groups,function(a,b) if a.name:lower()==b.name:lower() then return a.id<b.id end;return a.name:lower()<b.name:lower() end)
    return groups,byId,unassigned
end
function Model.validate(edits,base)
    if type(edits)~="table" or edits.version~=1 or type(edits.items)~="table" or type(edits.crates)~="table" then
        return false,"Invalid inventory edits format."
    end
    if edits.collections~=nil and type(edits.collections)~="table" then return false,"Invalid collections table." end
    for id,edit in edits.collections or {} do
        if not validText(id,160) or type(edit)~="table" then return false,"Invalid collection definition." end
        for key in edit do if key~="name" and key~="deleted" then return false,"Unsupported collection field: "..tostring(key) end end
        if edit.name~=nil and not validText(edit.name,80) then return false,"Collection names need 1–80 characters, without control characters." end
        if edit.deleted~=nil and type(edit.deleted)~="boolean" then return false,"Invalid collection deletion flag." end
    end
    local definitions=Model.collectionDefinitions(base,edits);local names={}
    for id,group in definitions do if not group.deleted then
        if not validText(group.name,80) then return false,"Collection needs a display name: "..id end
        local key=group.name:lower()
        if names[key] and names[key]~=id then return false,"A collection named "..group.name.." already exists." end
        names[key]=id
    end end
    for id,edit in edits.items do
        local item=base.byId[id]
        if not item or type(edit)~="table" then return false,"Unknown item: "..tostring(id) end
        for key in edit do if key~="name" and key~="rarity" and key~="deleted" and key~="collectionId" then return false,"Unsupported item field: "..tostring(key) end end
        if edit.collectionId~=nil and edit.collectionId~=false then
            local group=type(edit.collectionId)=="string" and definitions[edit.collectionId]
            if not group or group.deleted then return false,"Unknown or removed collection for "..id end
        end
        if edit.name~=nil and (type(edit.name)~="string" or #edit.name>80 or not edit.name:match("%S") or edit.name:find("%c")) then return false,"Names need 1–80 characters, without control characters." end
        if edit.rarity~=nil and (item.prestigePack or edit.rarity=="Prestige") then return false,"Prestige rarity is reserved for rank rewards." end
        if edit.rarity~=nil and not table.find(base.rarities,edit.rarity) and not (item.category=="crates" and edit.rarity=="Chest") then return false,"Invalid rarity for "..id end
        if edit.deleted~=nil and type(edit.deleted)~="boolean" then return false,"Invalid deletion flag." end
        if edit.deleted and (item.default or item.dailyExclusive or item.prestigePack or id=="crate_season1") then return false,"Protected items cannot be deleted." end
    end
    for id,rewards in edits.crates do
        local crate=base.byId[id]
        if not crate or crate.category~="crates" or type(rewards)~="table" or #rewards==0 then return false,"Crates need at least one reward: "..tostring(id) end
        local total,seen=0,{}
        for index,reward in rewards do
            if type(index)~="number" or index%1~=0 or index<1 or index>#rewards or type(reward)~="table" then return false,"Invalid reward list." end
            local item=base.byId[reward.id]
            if not item or item.default or item.dailyExclusive or item.prestigePack or item.category=="crates" or (edits.items[reward.id] or {}).deleted or seen[reward.id] then return false,"Invalid or repeated reward: "..tostring(reward.id) end
            if not finite(reward.weight) or reward.weight<=0 or reward.weight>100 then return false,"Reward percentages must be above 0 and at most 100." end
            total+=reward.weight; seen[reward.id]=true
        end
        if math.abs(total-100)>.0001 then return false,("%s chances total %.6g%%; they must total 100%%."):format(id,total) end
    end
    -- A deletion must never leave an available crate empty.
    for _,crate in base.items do if crate.rewards and not (edits.items[crate.id] or {}).deleted then
        local count=0
        for _,reward in edits.crates[crate.id] or crate.rewards do
            if not (edits.items[reward.id] or {}).deleted then count+=1 end
        end
        if count==0 then return false,"Deletion would empty "..crate.name..". Add a replacement reward first." end
    end end
    return true
end
function Model.apply(base,edits)
    local ok,message=Model.validate(edits,base); assert(ok,message)
    local result={items={},byId={},retired={},defaults=Model.copy(base.defaults),rarities=base.rarities,categories=base.categories,collections={}}
    local definitions=Model.collectionDefinitions(base,edits)
    for id,group in definitions do if not group.deleted then result.collections[id]={id=id,name=group.name} end end
    for _,original in base.items do
        local edit=edits.items[original.id] or {}
        if edit.deleted then
            result.retired[original.id]={id=original.id,name=edit.name or original.name,
                rarity=edit.rarity or original.rarity,category=original.category}
        else
            local item=Model.copy(original)
            item.name=edit.name or item.name; item.rarity=edit.rarity or item.rarity
            item.collectionId=Model.collectionFor(original,edits,definitions)
            item.collectionName=item.collectionId and definitions[item.collectionId].name or nil
            if item.rewards then
                item.rewards={}
                local total=0
                for _,reward in edits.crates[item.id] or original.rewards do
                    if not (edits.items[reward.id] or {}).deleted then
                        table.insert(item.rewards,Model.copy(reward)); total+=reward.weight
                    end
                end
                for _,reward in item.rewards do reward.weight=reward.weight*100/total end
            end
            table.insert(result.items,item); result.byId[item.id]=item
        end
    end
    for _,item in result.items do if item.rewards and item.rarityChances then
        item.rarityWeighted=edits.crates[item.id]==nil
        if item.rarityWeighted then item.rewards=Model.rarityRewards(item.rewards,result.byId,item.rarityChances) end
    end end
    return result
end
return Model
