-- Candy Cane: pulled sugar. Plain sliding candy chips, no light.
return {key="candy_cane",name="Candy Cane",rarity="Common",color="d81e2c",length=2.4,
    sheets={art="rbxassetid://119473259647739",card="rbxassetid://128231913262066"},
    cells={skin={"art",0,0,512,1,1},bullet={"art",512,0,512,1,1},shard={"art",0,512,256,1,1}},
    pieces={
        skin={"Striped Sticks","Four fat candy sticks packed side by side, their red and cream bands meeting in a glossy chevron."},
        bullet={"Sugar Marble","A hand-rolled marble of twisted red and cream sugar."},
        tracer={"Broken Cane","Snapped pieces of candy cane left in a neat line behind the shot."},
        card={"Crossed Canes","Candy canes leaning in from both sides of a cranberry paper backdrop."},
    },
    tracer=function(k)
        local n=k:count(8,4);local chips={}
        for i=1,n do chips[i]=k:sprite("shard") end
        return function(_,w,h)
            for i,f in chips do
                local u=(i-.5)/n
                k.put(f,w*(1-u),h/2,h*(1.75-.9*u),nil,i%2==0 and 34 or 22,1-u*.5)
            end
        end
    end,
}
