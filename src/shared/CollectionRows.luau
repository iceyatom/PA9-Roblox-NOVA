-- Groups every collectible cosmetic into browsable rows: one row per set, or one per loose item.
local Rows={}
Rows.categories={"skins","bullets","tracers","backgrounds","sounds"}

-- Sets can mix rarities. A set is listed once, under the rarity most of its pieces share;
-- a tie goes to the rarer one.
local function setRarity(catalog,counts)
    local best
    for _,rarity in catalog.rarities do
        if counts[rarity] and (not best or counts[rarity]>=counts[best]) then best=rarity end
    end
    return best
end

-- Crates and boost tokens are consumables, so they are not part of the collection.
local function collect(catalog,event)
    local groups,byCollection={},{}
    for _,item in catalog.items do
        if item.limited~=event or not table.find(Rows.categories,item.category) then continue end
        local group=item.collectionId and byCollection[item.collectionId]
        if not group then
            group={name=item.collectionName or item.name,set=item.collectionId~=nil,counts={},rows={}}
            table.insert(groups,group)
            if item.collectionId then byCollection[item.collectionId]=group end
        end
        group.counts[item.rarity]=(group.counts[item.rarity] or 0)+1
        -- A custom collection may hold two items of one type; the extra starts another row.
        local row
        for _,candidate in group.rows do
            if not candidate.items[item.category] then row=candidate;break end
        end
        if not row then
            row={name=group.name,set=group.set,total=0,items={}}
            table.insert(group.rows,row)
        end
        row.items[item.category]=item;row.total+=1
    end
    for _,group in groups do
        group.rarity=setRarity(catalog,group.counts)
        for _,row in group.rows do row.rarity=group.rarity end
    end
    return groups
end

-- Returns {{rarity=,total=,rows={{name=,set=,rarity=,total=,items={[category]=item}}}}} in rarity order.
-- Limited-time items are listed by Rows.events instead.
function Rows.build(catalog)
    local groups=collect(catalog,nil)
    local tabs,byRarity={},{}
    for _,rarity in catalog.rarities do byRarity[rarity]={rarity=rarity,total=0,rows={}} end
    for _,sets in {true,false} do
        for _,group in groups do
            if group.set==sets then
                local tab=byRarity[group.rarity]
                for _,row in group.rows do table.insert(tab.rows,row);tab.total+=row.total end
            end
        end
    end
    for _,rarity in catalog.rarities do
        if #byRarity[rarity].rows>0 then table.insert(tabs,byRarity[rarity]) end
    end
    return tabs
end

-- Returns {{id=,name=,total=,sets=,rows=}} for each event that has items, rarest sets first.
function Rows.events(catalog,definitions)
    local events={}
    for _,definition in definitions do
        local event=table.clone(definition);event.total=0;event.sets=0;event.rows={}
        local groups=collect(catalog,event.id)
        for index=#catalog.rarities,1,-1 do
            for _,group in groups do
                if group.rarity~=catalog.rarities[index] then continue end
                if group.set then event.sets+=1 end
                for _,row in group.rows do table.insert(event.rows,row);event.total+=row.total end
            end
        end
        if event.total>0 then table.insert(events,event) end
    end
    return events
end
return Rows
