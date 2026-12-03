local hide=CreateClientConVar("halloween_knife_hide_execution_hud","1",true,false,"Automatically hide HUD only during executions",0,1)
CreateClientConVar("halloween_knife_hud","1",true,false,"Legacy option: 0 hides HUD during executions only",0,1)
cvars.AddChangeCallback("halloween_knife_hud",function(_,_,value)
    RunConsoleCommand("halloween_knife_hide_execution_hud",tonumber(value)==0 and "1" or "0")
end,"HalloweenKnife.LegacyHUD")
function HalloweenKnifeExecutionCinematic(p)
    if not IsValid(p) or not p:Alive()then return false end
    local phase=p:GetNW2Int("HK.Phase",0);local w=p:GetNW2Entity("HK.ActionWeapon")
    return (phase==2 or phase==3) and IsValid(w) and w:GetClass()=="weapon_halloween_knife"
end
function HalloweenKnifeHUDVisible(part)
    local engineHUD=GetConVar("cl_drawhud")
    return not (part=="health" and HalloweenKnifeOptions.HideHealth:GetBool()) and not (hide:GetBool() and HalloweenKnifeExecutionCinematic(LocalPlayer()))
        and (not engineHUD or engineHUD:GetBool())
end
hook.Add("HUDShouldDraw","HalloweenKnife.CinematicHUD",function()
    if hide:GetBool() and HalloweenKnifeExecutionCinematic(LocalPlayer())then return false end
end)
