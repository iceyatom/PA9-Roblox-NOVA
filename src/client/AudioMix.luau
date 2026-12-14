local Players=game:GetService("Players")
local SoundService=game:GetService("SoundService")
local player=Players.LocalPlayer

local function group(name,attribute)
    local existing=SoundService:FindFirstChild(name)
    if existing and existing:IsA("SoundGroup") then return existing end
    local channel=Instance.new("SoundGroup")
    channel.Name=name
    local function refresh()
        channel.Volume=player:GetAttribute(attribute)==true and 0 or 1
    end
    player:GetAttributeChangedSignal(attribute):Connect(refresh)
    refresh()
    channel.Parent=SoundService
    return channel
end

return {
    music=group("NOVAMusicMix","MusicMuted"),
    effects=group("NOVASoundEffectsMix","SoundEffectsMuted"),
}
