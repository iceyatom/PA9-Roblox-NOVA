-- The server's Selecting deadline drives every cue, including late joins and rematches.
local W = require(script.Parent.Widgets)
local TextService = game:GetService("TextService")
local Batch = require(script.Parent.BatchOneVisuals)
local Catalog = require(game.ReplicatedStorage.NOVA.InventoryCatalog)
local Bots = require(game.ReplicatedStorage.NOVA.Bots)
local RevealAudio = require(script.Parent.RevealAudio)
local ReelAudio = require(script.Parent.ReelAudio)
local Mix = require(script.Parent.AudioMix)

local Faceoff = {Duration = 4.7}
Faceoff.__index = Faceoff
local impact = .62
local rgb, offset = W.rgb, UDim2.fromOffset
local center = Vector2.new(.5,.5)
local white, ink, gold = rgb("ffffff"), rgb("090928"), rgb("ffdf47")
local palettes = {
    {dark=rgb("10105a"), mid=rgb("1446fa"), bright=rgb("00cfff"), light=rgb("8ffaff")},
    {dark=rgb("54033f"), mid=rgb("fc0033"), bright=rgb("ff5518"), light=rgb("ffcd86")},
}

local function box(parent,name,x,y,w,h,color,z,alpha)
    local f = W.box(parent,name,x,y,w,h,color,z)
    f.AnchorPoint = center
    if alpha then f.BackgroundTransparency = alpha end
    return f
end

local function gradient(f,angle,colors,fade)
    local g = Instance.new("UIGradient")
    g.Rotation = angle
    local keys = {}
    for i,color in colors do
        keys[i] = ColorSequenceKeypoint.new((i-1)/(#colors-1),color)
    end
    g.Color = ColorSequence.new(keys)
    if fade then
        g.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(1,1),
        })
    end
    g.Parent = f
    return g
end

local function image(parent,name,x,y,w,h,id,color,z,alpha)
    local f = Instance.new("ImageLabel")
    f.Name, f.AnchorPoint = name, center
    f.BackgroundTransparency = 1
    f.Image, f.ImageColor3, f.ImageTransparency = id, color, alpha or 0
    f.Position, f.Size, f.ZIndex = offset(x,y), offset(w,h), z
    f.Parent = parent
    return f
end

local function glow(parent,x,y,w,h,color,z,alpha)
    return image(parent,"Bloom",x,y,w,h,"rbxasset://textures/ui/InGameMenu/BackgroundGlow.png",color,z,alpha)
end

-- Crossed streaks with a white core. Standard GUI compositing also works on low graphics.
local function star(parent,x,y,size)
    local pivot = box(parent,"Star",x,y,0,0,nil,9)
    for j=1,4 do
        local length = j<=2 and size or size*.45
        local ray = box(pivot,"Ray",0,0,length,j<=2 and 6 or 3,white,2)
        ray.Rotation = j*45
        gradient(ray,0,{white,white},true)
    end
    for j=1,4 do
        local d = size*.13*j
        local disc = box(pivot,"Halo",0,0,d,d,white,1,1-.86/j^2)
        W.round(disc)
    end
    return pivot
end

local function label(parent,name,x,y,w,h,value,color,z)
    local f = W.text(parent,name,x,y,w,h,value,h,color,Enum.Font.GothamBlack)
    f.AnchorPoint, f.ZIndex = center, z
    f.TextXAlignment = Enum.TextXAlignment.Center
    -- TextScaled with wrapping disabled can overflow on phones. Fit once in stage units.
    local width = TextService:GetTextSize(value,h,f.Font,Vector2.new(10000,10000)).X
    f.TextSize = math.floor(h*math.min(1,w*.95/math.max(width,1)))
    return f
end

local function background(scene)
    local split = box(scene,"Split",0,0,0,0,nil,1)
    split.Rotation = 12
    local rng = Random.new(42)
    for i,p in palettes do
        local side = i==1 and -1 or 1
        local field = box(split,"Field",side*1300,0,2600,5200,white,1)
        gradient(field,i==1 and 180 or 0,{p.bright,p.mid,p.dark,ink,ink,ink,ink,ink,ink})
        local burst = box(scene,"Burst",0,-45,0,0,nil,2)
        for j=1,41 do
            local angle = math.rad((j-21)*3.9 + rng:NextNumber(-1,1))
            local d = rng:NextNumber(515,740)
            local streak = box(burst,"SpeedLine",side*d*math.cos(angle),d*math.sin(angle),
                rng:NextNumber(550,1230),j%4==0 and 24 or rng:NextNumber(2,9),
                j%3==0 and p.dark or p.light,1,rng:NextNumber(.3,.82))
            streak.Rotation = side*math.deg(angle)
            gradient(streak,0,{white,white},true)
        end
        glow(scene,side*330,-85,860,800,p.bright,3,.22)
    end
end

-- The rim sits outside the skin, leaving the same square artwork used by Arena visible.
local function fighter(scene,i,player)
    local p = palettes[i]
    local side = i==1 and -1 or 1
    local body = box(scene,"Player"..i,0,0,0,0,nil,5)
    local zoom = Instance.new("UIScale",body)
    for j=4,1,-1 do
        local size = 368+j*13
        local halo = box(body,"RimGlow",0,0,size,size,p.bright,1,.83)
        Instance.new("UICorner",halo).CornerRadius = UDim.new(0,16+j*6)
    end
    local function layer(name,size,depth,colors,z)
        local f = box(body,name,0,depth,size,size,white,z)
        Instance.new("UICorner",f).CornerRadius = UDim.new(0,16)
        gradient(f,60,colors)
    end
    layer("Light",378,6,{white,p.light,white},2)
    layer("Depth",366,6,{p.mid,p.dark,p.mid,p.dark},3)
    layer("Bezel",366,-3,{white,p.bright,p.mid,p.light,white},4)
    layer("Inset",350,-3,{p.dark,ink,p.mid},5)
    local item = Catalog.get(player.cosmetics,"skins")
    local skin = image(body,"Skin",0,-3,330,330,"",white,6)
    Batch.apply(skin,item,"body")
    if item.default then skin.BackgroundColor3 = i==1 and W.colors.blue or W.colors.red end
    if skin:GetAttribute("SolidSkin") then
        -- Gloss on plain color swatches only. Never tint a texture or animated skin.
        gradient(skin,65,{white,white,rgb("bec6ed")})
        local shine = box(body,"Reflection",0,-3,330,330,white,7,.52)
        local g = gradient(shine,57,{white,white})
        g.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0,.08),NumberSequenceKeypoint.new(.37,.82),
            NumberSequenceKeypoint.new(.372,1),NumberSequenceKeypoint.new(1,1),
        })
    end
    for _,sx in {-1,1} do
        for _,sy in {-1,1} do
            local corner = box(body,"Corner",sx*167,sy*167-3,0,0,nil,8)
            corner.Rotation = (sx==1 and 90 or 0) + (sy==1 and (sx==1 and 90 or 270) or 0)
            for _,angle in {0,90} do
                local edge = box(corner,"Facet",angle==0 and 24 or 0,angle==90 and 24 or 0,80,32,white,1)
                edge.Rotation = angle
                gradient(edge,90,{p.light,p.bright,p.mid,p.dark})
                box(edge,"Glint",40,2,80,4,white,2)
            end
            local jewel = box(corner,"Cap",0,0,33,33,white,3)
            gradient(jewel,45,{white,p.bright,p.mid})
        end
    end
    local glint = star(body,-side*165,-173,114)
    return {body=body,zoom=zoom,glint=glint}
end

local function nameplate(scene,i,player)
    local p = palettes[i]
    local side = i==1 and -1 or 1
    local plate = box(scene,"Identity"..i,0,0,0,0,nil,7)
    plate.Rotation = side*2
    local bar = box(plate,"Band",side*224,0,1040,154,white,1)
    gradient(bar,i==1 and 180 or 0,{p.dark,ink,ink,p.mid})
    box(plate,"Edge",side*224,-78,1040,6,p.light,2)
    box(plate,"Trim",side*224,78,1040,4,p.bright,2)
    for k=0,2 do
        local slash = box(plate,"Slash",-side*(292+k*16),0,10,160,k==0 and white or p.bright,3,k*.25)
        slash.Rotation = 12
    end
    local tag = box(plate,"Seat",side*228,-21,78,61,white,3)
    gradient(tag,90,{white,p.light})
    label(tag,"Number",39,30,67,42,"P"..i,ink,2)
    label(plate,"DisplayName",-side*44,-23,430,64,player.name or player.username or "Player "..i,white,4)
    local stats = player.record
    if player.bot then
        label(plate,"Difficulty",0,42,480,34,string.upper(Bots.levels[player.bot].name).."  BOT",p.light,4)
    elseif stats then
        label(plate,"Record",-126,42,237,34,("%d W   %d L"):format(stats.wins,stats.losses),p.light,4)
        box(plate,"Divider",6,42,3,28,p.bright,3)
        label(plate,"Streak",139,42,234,34,("%d WIN STREAK"):format(stats.streak),gold,4)
    else
        label(plate,"Handle",0,42,500,32,"@"..(player.username or player.name),p.light,4)
    end
    return plate
end

local function emblem(scene)
    local mark = box(scene,"Versus",0,-45,0,0,nil,11)
    mark.Rotation = -10
    local scale = Instance.new("UIScale",mark)
    local function typeLayer(y,color,outline,width,z)
        local text = label(mark,"VS",0,y,206,116,"VS",color,z)
        text.TextScaled = true
        text.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json",Enum.FontWeight.Heavy,Enum.FontStyle.Italic)
        local stroke = Instance.new("UIStroke",text)
        stroke.Color, stroke.Thickness = outline, width
        return text
    end
    typeLayer(11,ink,ink,12,1)
    typeLayer(6,rgb("ff5300"),ink,7,2)
    local top = typeLayer(0,white,rgb("fff4ad"),2,3)
    gradient(top,90,{white,rgb("ffff94"),gold,rgb("ff8400"),rgb("ff3812")})
    star(mark,51,-39,70)
    return mark,scale
end

-- Pool the core, corona and branches. Each redraw joins the exact same endpoints.
local function lightning(scene)
    local bolt = box(scene,"Lightning",0,0,0,0,nil,6)
    local segments = {}
    for i=1,32 do
        local branch = i>20
        local glowLine = box(bolt,"Corona",0,0,0,0,white,1,branch and .52 or .17)
        gradient(glowLine,90,{rgb("ff762d"),rgb("fffab0"),white,rgb("85ffff"),rgb("236aff")},true)
        W.round(glowLine)
        local core = box(bolt,"Arc",0,0,0,0,white,2)
        segments[i] = {glowLine,core}
    end
    local function draw(i,a,b,width)
        local d = b-a
        local pos = (a+b)*.5
        for j,line in segments[i] do
            line.Position = offset(pos.X,pos.Y)
            line.Size = offset(d.Magnitude+width*(j==1 and 4 or .75),j==1 and width*6 or width)
            line.Rotation = math.deg(math.atan2(d.Y,d.X))
        end
    end
    local function strike(seed,power)
        local rng = Random.new(seed)
        local prev = Vector2.new(220,-1040)
        local branch = 20
        for i=1,20 do
            local y = i==20 and 1040 or (i-10)*54 + rng:NextNumber(-12,12)
            local x = -y*.2126 + (i%2==0 and 1 or -1)*rng:NextNumber(5,34)
            local point = Vector2.new(x,y)
            draw(i,prev,point,rng:NextNumber(6,13)*power)
            if i==5 or i==8 or i==12 or i==15 then
                local start = point
                local dir = (i==5 or i==12) and -1 or 1
                for j=1,3 do
                    local tip = start + Vector2.new(dir*rng:NextNumber(16,57),rng:NextNumber(-56,52))
                    branch += 1
                    draw(branch,start,tip,(5-j)*power)
                    start = tip
                end
            end
            prev = point
        end
    end
    return bolt,strike
end

local function particles(scene)
    local sparks = box(scene,"Sparks",0,-45,0,0,nil,9)
    local rng = Random.new(117)
    local pool = {}
    for i=1,44 do
        local angle = rng:NextNumber(0,2*math.pi)
        local color = i%3==0 and gold or i%2==0 and white or rgb("8dffff")
        local ray = box(sparks,"Spark",0,0,0,0,color,1)
        ray.Rotation = math.deg(angle)
        gradient(ray,0,{white,white},true)
        pool[i] = {ray=ray,dir=Vector2.new(math.cos(angle),math.sin(angle)),
            delay=rng:NextNumber(0,.12),range=rng:NextNumber(360,990),life=rng:NextNumber(.35,.86)}
    end
    return function(t)
        for i,s in pool do
            local age = t-s.delay
            if age>0 and i<=16 then age %= .92 end
            local u = math.clamp(age/s.life,0,1)
            s.ray.Visible = u>0 and u<1
            if s.ray.Visible then
                local pos = s.dir*(90+s.range*(1-(1-u)^2))
                s.ray.Position = offset(pos.X,pos.Y+90*u*u)
                s.ray.Size = offset(12+104*(1-u),i%4==0 and 7 or 4)
                s.ray.BackgroundTransparency = u*u
            end
        end
    end
end

-- Short detuned transients share the game's preloaded reel sample and SFX bus.
local jolts = {0,.055,.13,.18,.34,.39,.72,.81,1.18,1.23,1.29,1.78,1.84}
local function sparkVoice(parent)
    local sound = Instance.new("Sound")
    sound.Name, sound.SoundId, sound.SoundGroup = "Discharge", ReelAudio.SoundId, Mix.effects
    local distortion = Instance.new("DistortionSoundEffect",sound)
    distortion.Level = .54
    local eq = Instance.new("EqualizerSoundEffect",sound)
    eq.LowGain, eq.MidGain, eq.HighGain = -28,-8,4
    sound.Parent = parent
    return sound
end

function Faceoff.new(stage)
    local self = setmetatable({},Faceoff)
    local gui = stage:FindFirstAncestorOfClass("ScreenGui")
    local window = box(gui,"Faceoff",0,0,0,0,ink,40)
    window.Position = UDim2.fromScale(.5,.5)
    window.ClipsDescendants, window.Visible, window.Active = true,false,true
    self.window = window
    local scene = box(window,"Scene",0,0,0,0,nil,1)
    self.scene = scene
    self.fit = Instance.new("UIScale",scene)
    background(scene)
    self.flare = glow(scene,0,-45,730,730,white,8,0)
    self.streak = box(scene,"Impact",0,-45,1640,10,white,8)
    gradient(self.streak,0,{white,white},true)
    for j=1,7 do
        local ring = box(self.streak,"Light",820,5,64*j,64*j,white,1,.76+j*.032)
        W.round(ring)
    end
    self.flash = box(scene,"Flash",0,0,5200,5200,white,10,1)
    self.bolt,self.strike = lightning(scene)
    self.mark,self.zoom = emblem(scene)
    self.sparks = particles(scene)
    self.audio = RevealAudio.new(window)
    self.audio.rising.PlaybackSpeed = RevealAudio.RiseTime/impact
    self.audio.impact.PlaybackSpeed = .81
    self.voices = {sparkVoice(window),sparkVoice(window),sparkVoice(window)}
    return self
end

function Faceoff:prepare(players)
    self:hide()
    self.sides = {}
    for i=1,2 do
        local f = fighter(self.scene,i,players[i])
        f.plate = nameplate(self.scene,i,players[i])
        self.sides[i] = f
    end
    self.jolt, self.lastTime, self.seed = 0,-1,nil
end

function Faceoff:hide()
    if not self.sides then return end
    self.window.Visible = false
    self.audio:stop()
    for _,voice in self.voices do voice:Stop() end
    for _,f in self.sides do
        f.body:Destroy()
        f.plate:Destroy()
    end
    self.sides = nil
end

local function phase(t,start,duration)
    return math.clamp((t-start)/duration,0,1)
end

function Faceoff:tick(t)
    if not self.sides or t<0 then return end
    local reduced = Batch.reduced()
    local age = t-impact
    local hit = age>=0
    local exit = phase(t,Faceoff.Duration-.32,.32)
    local kick = hit and not reduced and (1-phase(age,0,.32))^2 or 0
    local viewport = self.window.Parent.AbsoluteSize
    self.fit.Scale = math.max(.01,math.min(viewport.X/1440,viewport.Y/810))
    self.window.Size = UDim2.fromScale(1,math.min(reduced and 1 or phase(t,0,.17)^.6,1-exit^3))
    self.window.Visible = true
    self.scene.Position = UDim2.new(.5,math.sin(t*134)*kick*12,.5,math.cos(t*91)*kick*9)

    if self.lastTime<0 and t<impact-.07 and not reduced then
        self.audio:rise()
        self.audio.rising.TimePosition = t*self.audio.rising.PlaybackSpeed
    end
    if self.lastTime<impact and hit and age<.18 then self.audio:land() end
    local prev = self.jolt
    while jolts[self.jolt+1] and jolts[self.jolt+1]<=age do self.jolt+=1 end
    local discharge = self.jolt>prev and age-jolts[self.jolt]<.08 and not reduced
    if discharge then
        local voice = self.voices[1+self.jolt%#self.voices]
        voice.PlaybackSpeed = 1.45+(self.jolt*7%11)*.18
        voice.Volume = age<.4 and .32 or .18
        voice:Stop()
        voice:Play()
    end
    self.lastTime = t

    for i,f in self.sides do
        local side = i==1 and -1 or 1
        -- 30 degrees off horizontal. Both inside corners meet before the recoil.
        local travel = phase(t,.035,impact-.035)
        local d = reduced and 346 or 195+940*(1-travel^1.55)+151*(1-(1-phase(age,0,.32))^3)
        local drift = reduced and 0 or 5*math.sin(age*4)
        local flyOut = reduced and 0 or 850*exit^3
        f.body.Position = offset(side*(d+flyOut),-90-side*((d-346+flyOut)*.577+drift))
        f.body.Rotation = -side*(reduced and 9 or 10+27*(1-travel)-kick*5+drift*.34)
        f.zoom.Scale = 1+kick*.09
        f.glint.Rotation = reduced and 0 or t*88
        local reveal = reduced and 1 or phase(age,.04,.38)
        f.plate.Position = offset(side*(364+1120*(1-reveal)^3+flyOut),238+42*(1-reveal))
    end
    self.flash.BackgroundTransparency = 1-.63*kick^3
    self.mark.Visible, self.bolt.Visible = hit,hit
    self.flare.Visible, self.streak.Visible = hit and not reduced,hit and not reduced
    if hit then
        local seed = reduced and 1 or math.floor(age*13)+self.jolt*50
        if self.seed~=seed then
            self.strike(seed,discharge and 1.55 or 1)
            self.seed = seed
        end
        self.zoom.Scale = reduced and 1.48 or (1.48+kick*.95+.04*math.sin(age*9))*(1-.65*exit)
        self.flare.ImageTransparency = .52-.52*kick
        self.streak.BackgroundTransparency = .86-.86*kick
        self.flare.Size = offset(500+890*kick,500+890*kick)
    end
    self.sparks(hit and not reduced and age or -1)
end

return Faceoff
