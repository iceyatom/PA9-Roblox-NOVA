-- Only the server chooses a rule. Both reels resolve from the same round snapshot.
local PartyModes={}
PartyModes.list={
    {title="One Shot, One Kill",tag="1 HP",color="ff6588",health=1},
    {title="Ricochet",tag="3 BOUNCES",color="ffbc53",bounces=3},
    {title="Big Bullets",tag="3x SIZE",color="50e4cc",size=3,bullets=.7},
    {title="Triple Shot",tag="3 PER SHOT",color="63baff",spread=math.rad(12)},
    {title="Double Bullet & Player Speed",tag="2x BOTH",color="d68aff",bullets=2,players=2},
}

function PartyModes.choose(previous)
    local n=#PartyModes.list
    if previous then return (previous-1+math.random(1,n-1))%n+1 end
    return math.random(1,n)
end

function PartyModes.config(base,index)
    local cfg=table.clone(base)
    local rule=PartyModes.list[index]
    cfg.Health=rule.health or base.Health
    cfg.Speed=base.Speed*(rule.players or 1)
    cfg.BulletSpeed=base.BulletSpeed*(rule.bullets or 1)
    cfg.BulletRadius=base.BulletRadius*(rule.size or 1)
    cfg.Bounces=rule.bounces
    cfg.TripleSpread=rule.spread
    return cfg
end

return PartyModes
