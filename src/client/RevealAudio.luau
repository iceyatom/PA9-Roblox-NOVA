local Content=game:GetService("ContentProvider")
local Players=game:GetService("Players")
local Mix=require(script.Parent.AudioMix)

local riseId="rbxassetid://96820933477701"
local impactId="rbxassetid://125539321398091"
local Audio={RiseTime=1.24}
Audio.__index=Audio

local function sound(parent,name,id,volume,spatial)
    local cue=Instance.new("Sound")
    cue.Name=name;cue.SoundId=id;cue.Volume=volume;cue.SoundGroup=Mix.effects
    if spatial then
        cue.RollOffMinDistance=5
        cue.RollOffMaxDistance=38
    end
    cue.Parent=parent
    return cue
end

-- Use typed Sound instances so the preloader requests audio data for these IDs.
task.spawn(function()
    local rise=sound(nil,"PreloadRevealRise",riseId,0)
    local impact=sound(nil,"PreloadRevealImpact",impactId,0)
    pcall(function() Content:PreloadAsync({rise,impact}) end)
    rise:Destroy();impact:Destroy()
end)

local function reduced()
    return Players.LocalPlayer:GetAttribute("ReducedEffects")==true
end

function Audio.new(parent,spatial)
    return setmetatable({
        rising=sound(parent,"RevealRise",riseId,spatial and .13 or .28,spatial),
        impact=sound(parent,"RevealImpact",impactId,.55,spatial),
        spatial=spatial,
    },Audio)
end

function Audio:rise()
    if not reduced() then self.rising:Play() end
end

function Audio:land(soft)
    self.rising:Stop()
    self.impact:Stop()
    self.impact.Volume=reduced() and .18 or soft and .30 or .55
    if self.spatial then self.impact.Volume*=.52 end
    self.impact:Play()
end

function Audio:stop()
    self.rising:Stop()
    self.impact:Stop()
end

return Audio
