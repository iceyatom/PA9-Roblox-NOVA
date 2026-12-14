-- Brown Paper Parcel: one slack length of twine pulled off the spool, with a gift tag near the end.
return {key="brown_paper",name="Brown Paper Parcel",rarity="Common",color="b98a58",length=2.6,
    sheets={art="rbxassetid://110622239248694",card="rbxassetid://73061618385701"},
    cells={skin={"art",0,0,512,1,1},bullet={"art",512,0,512,1,1},tag={"art",0,512,256,1,1}},
    pieces={
        skin={"Parcel Post","A kraft paper parcel tied with jute twine, a fir sprig tucked under the knot and an ink-stamped tag."},
        bullet={"Twine Ball","A tightly wound ball of jute."},
        tracer={"Loose String","A slack piece of twine that unwinds behind the shot and drags its gift tag."},
        card={"Sent With Care","Dark kraft paper with postage stamps, an inked postmark and fir clippings."},
    },
    tracer=function(k)
        local n=k:count(12,6);local dark,pale={},{}
        for i=1,n do dark[i]=k:box("8d6630",true) end
        for i=1,n do pale[i]=k:box("d9b878",true) end
        local tag=k:sprite("tag")
        return function(_,w,h)
            -- The slack is fixed in place; a Common string does not wriggle.
            local function y(u) return h/2+math.sin(u*9.5)*h*.42*u end
            for i=1,n do
                local a,b=(i-1)/n,i/n
                k.line(dark[i],w*(1-a),y(a)+h*.05,w*(1-b),y(b)+h*.05,h*.17,1)
                k.line(pale[i],w*(1-a),y(a)-h*.02,w*(1-b),y(b)-h*.02,h*.08,1)
            end
            k.put(tag,w*.04,y(.96),h*1.15,h*1.15,168,1)
        end
    end,
}
