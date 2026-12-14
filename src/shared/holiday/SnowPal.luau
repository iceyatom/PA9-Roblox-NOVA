-- Snow Pal: clumps of packed snow breaking off behind the shot.
return {key="snow_pal",name="Snow Pal",rarity="Common",color="dbe8ff",length=2,
    sheets={art="rbxassetid://72215395184053",card="rbxassetid://74716903413171"},
    cells={skin={"art",0,0,512,1,1},bullet={"art",512,0,512,1,1},puff={"art",0,512,256,1,1}},
    pieces={
        skin={"Lopsided Smile","A block of packed snow with mismatched coal eyes, a crooked carrot nose and a very proud grin."},
        bullet={"Packed Snowball","A snowball with fingerprints still pressed into it."},
        tracer={"Snow Clumps","Loose clumps that tumble off the snowball, big ones first."},
        card={"Front Yard Family","Two snowmen on a hill in the last peach light of the day."},
    },
    tracer=function(k)
        local n=k:count(8,4);local clumps={}
        local drop={-.12,.30,-.38,.10,.42,-.22,.34,-.05}
        for i=n,1,-1 do clumps[i]=k:sprite("puff") end
        return function(_,w,h)
            for i,f in clumps do
                local u=(i-.6)/n;local size=h*(1.15-.95*u)*(i%2==0 and .72 or 1)
                k.put(f,w*(1-u),h/2+drop[i]*h*(.5+u),size,size,i*67,1-u*.25)
            end
        end
    end,
}
