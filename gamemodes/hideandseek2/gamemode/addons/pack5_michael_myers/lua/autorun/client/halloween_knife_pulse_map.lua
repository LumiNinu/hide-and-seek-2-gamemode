-- Legacy packet consumed without adding an icon over the actor.
hook.Remove("HUDPaint","HalloweenKnife.MapPulse")
net.Receive("HK.PulsePositions",function()
    net.ReadFloat()
    for i=1,net.ReadUInt(11)do net.ReadVector()end
end)
local candidates={};local nextScan=0
hook.Add("PreDrawHalos","HalloweenKnife.PulseSilhouettes",function()
    local p=LocalPlayer();local H=HalloweenKnifeHunt
    if not H or not H.Weapon(p) or p:GetNW2Float("HK.PulseUntil",0)<=CurTime()
        or (HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible())then return end
    if CurTime()>=nextScan then
        nextScan=CurTime()+.2;candidates={}
        for _,e in ipairs(ents.GetAll())do
            if e~=p and H.Actor(e) and not e:GetNW2Bool("HK.Shape",false) and not (e:GetNW2Bool("HK.Victim",false) and e:GetNW2Int("HK.Phase",0)>=2)then candidates[#candidates+1]=e end
        end
    end
    local live={}
    for _,e in ipairs(candidates)do
        if H.Actor(e) and not e:GetNW2Bool("HK.Shape",false) and not (e:GetNW2Bool("HK.Victim",false) and e:GetNW2Int("HK.Phase",0)>=2)then live[#live+1]=e end
    end
    if #live>0 then halo.Add(live,Color(235,30,35),3,3,2,true,true)end
end)
