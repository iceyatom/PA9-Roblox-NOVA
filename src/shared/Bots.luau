-- AI opponent difficulties. Shared so the client can name them; only the server runs a bot.
local Bots={CrateChanceScale=0.5,Name="NOVA Bot",order={"beginner","intermediate","experienced","veteran"}}
-- fire: average seconds between shots.        spread: largest aim error in degrees.
-- patience: chance to hold fire with no clear shot outside Ricochet and Triple Shot.
-- range: close the gap beyond this many tiles to shorten the opponent's dodge window.
-- dodge: chance to notice each incoming shot. react: seconds before acting on it.
-- pause: share of movement choices spent standing still.
-- hop: unprompted jumps per second.           chase: seconds without a clear shot before closing in.
Bots.levels={
    beginner={name="Beginner",xpPercent=40,fire=0.95,spread=13,patience=0.3,dodge=0.15,react=0.4,pause=0.38,hop=0.15,chase=3,range=18},
    intermediate={name="Intermediate",xpPercent=60,fire=0.5,spread=7,patience=0.6,dodge=0.48,react=0.26,pause=0.2,hop=0.3,chase=1.8,range=13},
    experienced={name="Experienced",xpPercent=80,fire=0.26,spread=3,patience=0.85,dodge=0.78,react=0.14,pause=0.07,hop=0.5,chase=0.85,range=9},
    veteran={name="Veteran",xpPercent=100,fire=0.14,spread=0.7,patience=1,dodge=0.95,react=0.065,pause=0,hop=0.7,chase=0.35,range=6},
}
-- A bot fills a duel seat with this key instead of a Player.
function Bots.key(level)
    assert(Bots.levels[level],"Unknown bot level")
    return {bot=true,level=level,UserId=-table.find(Bots.order,level),DisplayName=Bots.Name}
end
function Bots.is(key) return type(key)=="table" and key.bot==true end
return Bots
