local SoundService = game:GetService("SoundService")
local Content = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local Mix = require(script.Parent.AudioMix)
local Faceoff = require(script.Parent.Faceoff)
local Config = require(game.ReplicatedStorage.NOVA.Config)
local songVolume = .16
local tracks = {
    {"Grid Rush", "138323745663156"},
    {"Phase Shift", "125585739800022"},
    {"Redline", "101304535186415"},
}
local Music = {}
Music.__index = Music

function Music.new()
    local self = setmetatable({songs={}, generation=0}, Music)
    local folder = Instance.new("Folder")
    folder.Name = "NOVADuelMusic"
    local function sound(name,id,loop)
        local s = Instance.new("Sound")
        s.Name = name
        s.SoundId = "rbxassetid://"..id
        s.Looped = loop
        s.SoundGroup = loop and Mix.music or Mix.effects
        s.Volume = loop and songVolume*Mix.music.Volume or .24
        s.Parent = folder
        return s
    end
    self.signal = sound("Final Signal","112654192125907",false)
    for i,track in tracks do
        self.songs[i] = sound(track[1],track[2],true)
    end
    Mix.music:GetPropertyChangedSignal("Volume"):Connect(function()
        if self.active then self.active.Volume = songVolume*Mix.music.Volume end
        if self.fade and Mix.music.Volume==0 then self.fade:Cancel(); self.fade=nil end
    end)
    folder.Parent = SoundService
    task.spawn(function() pcall(function() Content:PreloadAsync(folder:GetChildren()) end) end)
    return self
end

-- Schedule from the server deadline. Never replay a missed swell after a cancellation.
function Music:transition(snap)
    self.generation += 1
    local generation = self.generation
    local phase = snap.phase
    if self.fade then self.fade:Cancel(); self.fade=nil end
    if self.active then
        local song = self.active
        self.active = nil
        if phase=="Results" then
            self.fade = TweenService:Create(song,TweenInfo.new(.38),{Volume=0})
            self.fade.Completed:Once(function() song:Stop() end)
            self.fade:Play()
        else
            song:Stop()
        end
    end
    local cue = self.signal
    if phase=="Selecting" or phase=="Countdown" then
        local start = snap.ends - Faceoff.Duration
        if phase=="Selecting" then
            cue:Stop()
        else
            start -= Config.Countdown
        end
        local function align()
            if generation~=self.generation then return end
            local elapsed = workspace:GetServerTimeNow()-start
            if elapsed<0 then task.delay(-elapsed,align); return end
            if elapsed>=Faceoff.Duration+Config.Countdown then return end
            if not cue.IsLoaded then task.delay(.1,align); return end
            if not cue.IsPlaying or math.abs(cue.TimePosition-elapsed)>.09 then
                cue.TimePosition = elapsed
            end
            if not cue.IsPlaying then cue:Play() end
        end
        align()
        return
    end
    cue:Stop()
    if phase~="Playing" then return end
    -- Both seats hear the same song. Each rematch advances by one.
    local index = (snap.lobby+snap.round-2)%#tracks+1
    local song = self.songs[index]
    for offset=1,#tracks-1 do
        if song.IsLoaded then break end
        song = self.songs[(index-1+offset)%#tracks+1]
    end
    self.active = song
    song.TimePosition = 0
    song.Volume = songVolume*Mix.music.Volume
    song:Play()
end

return Music
