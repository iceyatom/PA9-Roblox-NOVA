-- Peppermint: flat spearmint ink. The trail is a row of plain printed dots.
return {key="peppermint",name="Peppermint",rarity="Common",color="7fd8b4",length=2.2,
    sheets={art="rbxassetid://80503245825157",card="rbxassetid://102968997347838"},
    cells={skin={"art",0,0,512,1,1},bullet={"art",512,0,512,1,1}},
    pieces={
        skin={"Spearmint Swirl","A nine-armed spearmint pinwheel, screen-printed edge to edge with a slightly off-register shadow ink."},
        bullet={"After-Dinner Mint","A round printed mint with a pink center."},
        tracer={"Mint Dots","Flat mint and white dots that shrink in pairs behind the shot."},
        card={"Mint Wrapper","A half-drop wrapper print of tiny mints on deep teal."},
    },
    tracer=function(k)
        local n=k:count(9,4);local dots={}
        for i=1,n do dots[i]=k:box(i%3==0 and "f7a9b8" or i%3==1 and "7fd8b4" or "f3f7ee",true) end
        return function(_,w,h)
            for i,f in dots do
                local u=(i-.4)/n;local size=h*.62*(1-u*.75)
                k.put(f,w*(1-u),h/2+(i%2*2-1)*h*.3*(1-u*.6),size,size,0,1-u*.4)
            end
        end
    end,
}
