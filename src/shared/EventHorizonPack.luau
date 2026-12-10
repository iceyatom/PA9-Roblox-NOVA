local Pack={
    name="Event Horizon",
    frames=64,
    fps=12,
    items={
        {id="skin_umbra_flux",category="skins",name="Umbra Flux",color="8a30ed",
            description="Violet plasma and electric-blue currents fold through an indigo void."},
        {id="bullet_rift_pearl",category="bullets",name="Rift Pearl",color="ad4cfa",
            description="A circular pearl with a luminous rim and turbulent energy beneath its surface."},
        {id="tracer_void_current",category="tracers",name="Void Current",color="b04dff",length=3.8,lifetime=.38,
            description="A soft ribbon of magenta plasma that breaks into violet and blue currents along its wake."},
        {id="card_gravity_well",category="backgrounds",name="Gravity Well",color="30115e",
            description="Nebula currents drift along the edges of a dark player card."},
    },
    atlases={
        skins={image="rbxassetid://109256424720410",width=124,height=124,columns=8},
        bullets={image="rbxassetid://101268459022694",width=124,height=124,columns=8},
        tracers={image="rbxassetid://101764339472531",width=156,height=36,columns=6},
        backgrounds={image="rbxassetid://94729753601586",width=196,height=72,columns=5},
    },
}
Pack.ids={}
for _,item in Pack.items do
    item.visual="event_horizon"
    item.setName=Pack.name
    item.rarity="Cosmic"
    item.dailyExclusive=true
    table.insert(Pack.ids,item.id)
end
return Pack
