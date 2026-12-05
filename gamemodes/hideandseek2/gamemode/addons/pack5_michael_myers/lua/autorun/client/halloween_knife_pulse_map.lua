hook.Remove("HUDPaint", "HalloweenKnife.MapPulse")
local targets = {}
local pulseColor = Color(235, 30, 35)

net.Receive("HK.PulseTargets", function()
    targets = HS2_WH_ReadSnapshot()
end)

hook.Add("HS2_WH_CollectClient", "HalloweenKnife.PulseSilhouettes", function(p, add)
    local hunt = HalloweenKnifeHunt
    if not hunt or not hunt.WHViewer(p) or p:GetNW2Float("HK.PulseUntil", 0) <= CurTime()
        or (HalloweenKnifeHUDVisible and not HalloweenKnifeHUDVisible()) then return end
    for _, v in ipairs(player.GetAll()) do
        if hunt.WHTarget(p, v) and HS2_WH_SnapshotMatches(targets, v) then
            add(v, pulseColor)
        end
    end
end)
