local Players=game:GetService("Players")
local SoundService=game:GetService("SoundService")
local player=Players.LocalPlayer
local Mix={}
local sessionMute={}

local function group(name,attribute)
    local channel=SoundService:FindFirstChild(name)
    if not channel or not channel:IsA("SoundGroup") then
        channel=Instance.new("SoundGroup")
        channel.Name=name
        channel.Parent=SoundService
    end
    local function refresh()
        if sessionMute[channel]==nil then
            channel.Volume=player:GetAttribute(attribute)==true and 0 or 1
        end
    end
    player:GetAttributeChangedSignal(attribute):Connect(refresh)
    refresh()
    return channel
end

Mix.music=group("NOVAMusicMix","MusicMuted")
Mix.effects=group("NOVASoundEffectsMix","SoundEffectsMuted")

function Mix.setMuted(channel,muted)
    -- Keep the player's current choice while the inventory save replicates.
    sessionMute[channel]=muted
    channel.Volume=muted and 0 or 1
end

return Mix
