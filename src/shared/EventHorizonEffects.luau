local Halo=require(script.Parent.SupernovaAssets).halo

local Effects={}
local tau=2*math.pi
local period=16/3
local colors={Color3.fromHex("ad37ff"),Color3.fromHex("69a8ff"),Color3.fromHex("f251d8")}
local white=Color3.fromHex("f6e7ff")

local function light(parent,name,color)
    local node=Instance.new("ImageLabel")
    node.Name=name
    node.AnchorPoint=Vector2.new(.5,.5)
    node.BackgroundTransparency=1
    node.Image=Halo
    node.ImageColor3=color
    node.ZIndex=parent.ZIndex
    node.Parent=parent
    return node
end

local function put(node,x,y,w,h,alpha,rotation)
    node.Position=UDim2.fromScale(x,y)
    node.Size=UDim2.fromScale(w,h)
    node.ImageTransparency=1-math.clamp(alpha,0,1)
    node.Rotation=rotation or 0
end

local function sample(kind,t,i)
    local phase=t/period*tau
    local a=phase+i*2.41
    if kind=="tracers" then
        local life=(t/period*2+i*.41)%1
        local x=.94-.86*life
        return x,.5+.13*math.sin(x*9+phase+i*.65),math.sin(life*math.pi)^1.4
    elseif kind=="backgrounds" then
        return (i==1 and .17 or .83)+.14*math.cos(a),.50+.44*math.sin(a+math.sin(phase)*.18),.75
    end
    local x,y=math.cos(a),math.sin(a)
    local radius=kind=="skins" and .47/(x^8+y^8)^.125 or .48
    return .5+x*radius,.5+y*radius,.78+.22*math.sin(phase*2+i*.7)
end

function Effects.new(root,kind)
    local layer=Instance.new("Frame")
    layer.Name="EventHorizonLight"
    layer.Size=UDim2.fromScale(1,1)
    layer.BackgroundTransparency=1
    layer.ZIndex=root.ZIndex
    layer.Parent=root
    local result={layer=layer,kind=kind,auras={},sparks={}}
    for i=1,2 do result.auras[i]=light(layer,"Bloom",colors[i]) end
    return result
end

local function addSpark(effect,i)
    local layer=effect.layer
    local color=colors[(i-1)%3+1]
    local spark={
        head=light(layer,"TravellingSpark",white),
        streak=light(layer,"LightStreak",color),
        ghosts={light(layer,"Afterimage",color),light(layer,"Afterimage",colors[3])},
        glint={light(layer,"Glint",white),light(layer,"Glint",white)},
    }
    effect.sparks[i]=spark
    return spark
end

function Effects.update(effect,t,reduced,compact)
    if reduced and effect.reduced then return end
    effect.reduced=reduced
    if reduced then t=0 end
    local kind=effect.kind
    local tracer=kind=="tracers"
    local bg=kind=="backgrounds"
    local aspect=effect.layer.AbsoluteSize
    local ratio=aspect.X/math.max(aspect.Y,1)
    local phase=t/period*tau
    for i,aura in effect.auras do
        local x,y,strength=sample(kind,t,i)
        local pulse=.66+.22*math.sin(phase*(i+1)+i)+.12*math.sin(phase*(i+3)-i)
        local w=tracer and .19 or bg and .38 or .89
        local h=tracer and 2.8 or bg and 1.18 or .89
        local intensity=(tracer and .27 or bg and .29 or .46)*strength
        put(aura,x,y,w*(.9+.24*pulse),h*(.9+.24*pulse),intensity*pulse*(reduced and .38 or 1))
    end

    local count=reduced and 0 or compact and 1 or 2
    for i=1,math.max(count,#effect.sparks) do
        local spark=effect.sparks[i] or addSpark(effect,i)
        local active=i<=count
        local x,y,energy=sample(kind,t,i)
        local w=tracer and .035 or bg and .09 or .17
        local h=tracer and .19 or w*ratio
        spark.head.Visible=active
        spark.streak.Visible=active
        if active then
            local tx,ty=sample(kind,t-.12,i)
            local dx,dy=(x-tx)*ratio,y-ty
            local angle=math.deg(math.atan2(dy,dx))
            -- The tracer wraps at the tip only after it has faded away.
            local length=math.min(.24,math.sqrt(dx*dx+dy*dy)/math.max(ratio,.1))
            put(spark.streak,x,y,math.max(w,length*2.3),h*.55,.53*energy,angle)
            put(spark.head,x,y,w*.52,h*.52,.82*energy)
        end
        for j,f in spark.ghosts do
            f.Visible=active and (not compact or j==1)
            if f.Visible then
                local gx,gy,trailEnergy=sample(kind,t-.11*j,i)
                put(f,gx,gy,w*(1.25-.19*j),h*(1.25-.19*j),trailEnergy*(.33-.08*j))
            end
        end
        local flash=active and not compact and math.max(0,math.cos(phase*2+i*2.89))^26*energy or 0
        for j,f in spark.glint do
            f.Visible=flash>.025
            if f.Visible then
                local length=w*(1.28+flash*.75)
                put(f,x,y,j==1 and length or w*.13,j==1 and h*.13 or length*ratio,flash*.96)
            end
        end
    end
end

return Effects
