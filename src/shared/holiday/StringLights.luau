-- String Lights: a strand pulled off the spool. Bulbs take turns, five colors, one at a time.
local hues={"ff3b4e","ffb21f","39d46a","2f8cff","e04bff"}
local dim={"5a1720","5c4313","18502b","153761","521d5c"}
-- Bulb positions in the card art, with their color index.
local spots={{59,149,1},{147,162,2},{231,172,3},{325,180,4},{422,186,5},{515,187,1},{600,185,2},{704,180,3},{785,172,4},{876,162,5},{979,149,1},{47,372,3},{95,385,4},{158,385,5},{209,372,1},{267,349,2},{763,348,3},{811,372,4},{867,385,5},{926,385,1},{977,372,2}}
return {key="string_lights",name="String Lights",rarity="Uncommon",color="ffb21f",length=3,fps=8,
    sheets={art="rbxassetid://110408698275228",card="rbxassetid://130930322779553"},
    cells={skin={"art",0,0,256,4,8},bullet={"art",0,512,192,4,8},glass={"art",768,512,256,1,1}},
    pieces={
        skin={"Tangled Strand","Nine glass bulbs on a hopelessly tangled wire, blinking in a five-color chase."},
        bullet={"Bulb Wreath","Five bulbs wired into a ring, taking turns to light up."},
        tracer={"Pulled Plug","A sagging strand of bulbs that blink one color at a time behind the shot."},
        card={"Midnight Porch","Strings of lights hung across midnight felt, each bulb blinking in its turn."},
    },
    tracer=function(k)
        local n=k:count(8,4);local seg=3;local cord,glass={},{}
        for i=1,n*seg do cord[i]=k:box("1d4a2c",true) end
        for i=1,n do glass[i]=k:sprite("glass") end
        return function(t,w,h)
            local function y(u) return h/2-math.abs(math.sin(u*n*math.pi))*-h*.22-h*.12 end
            for i,f in cord do k.line(f,w*(1-(i-1)/(n*seg)),y((i-1)/(n*seg)),w*(1-i/(n*seg)),y(i/(n*seg)),math.max(1,h*.07),1) end
            local lit=math.floor(t*4)%5
            for i,f in glass do
                local u=(i-.5)/n;local on=i%5==lit
                k.tint(f,(on and hues or dim)[i%5+1])
                k.put(f,w*(1-u),y(u)+h*.26,h*.95,nil,math.sin(t*1.5+i)*10,1)
            end
        end
    end,
    card=function(k)
        local glows,hot={},{}
        for i,s in spots do glows[i]=k:glow(hues[s[3]]);hot[i]=k:box(hues[s[3]],true) end
        return function(t,w,h)
            for i,s in spots do
                local on=math.max(0,math.cos((t*.35-s[3]/5)*6.283))^2
                local x,y,z=k.art(s[1],s[2],w,h)
                k.put(glows[i],x,y,150*z,nil,0,on*.75);k.put(hot[i],x,y,24*z,36*z,0,on*.8)
            end
        end
    end,
}
