-- V17: search abilities use native effects, never synthesize reveal flags.
function revealDecision(p,s,enemy,reason,now)
    if not abilities:GetBool() or now<(s.revealTry or 0)
        or s.doorPlan or s.hop or s.drop or s.unstuck or nearNarrowPortal(p,s) then return false end
    local id=p:GetNWString("HS2_CharID","")
    if IsValid(enemy) and reason and reason~="LOS" then return false end -- already has a legitimate reveal
    if IsValid(enemy) and reason=="LOS" and p:GetPos():DistToSqr(enemy:GetPos())<850^2 then return false end
    s.revealTry=now+3
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
    local function native(name,slot,kind,read,extra)
        if not skillReady(p,s,name,now,slot) then return false end
        if not IsValid(pill) or not pill.formTable or pill:GetPillForm()~=killerForms[id] then
            s.revealStatus=name..": missing/mismatched pill"; return false
        end
        if pill.animFreeze or pill.plyFrozen or pill.locked or (pill.GetChargeTime and pill:GetChargeTime()~=0) or p.OnHold or (extra and not extra()) then
            return false
        end
        local ft=pill.formTable
        local fn
        if kind=="reload" then fn=ft.reload elseif ft.attack2 and ft.attack2.mode=="trigger" then fn=ft.attack2.func end
        if not isfunction(fn) then s.revealStatus=name..": missing native handler"; return false end
        local before=read()
        local ok,err=pcall(function()
            local invoke=function() return fn(p,pill,ft.attack2) end
            if HS2_RunPillInput then return HS2_RunPillInput(p,pill,kind=="reload" and KEY_R or IN_ATTACK2,invoke,kind=="reload" and "PlayerButtonDown" or "KeyPress") end
            return invoke()
        end)
        local changed=ok and read()~=before
        s.revealStatus=name..": "..(changed and "native effect confirmed" or ok and "not activated" or "handler error")
        if not ok then ErrorNoHalt("[HS2 AI] "..name..": "..tostring(err).."\n") end
        markSkill(s,name,now,8,changed,s.revealStatus)
        if not ok then s.skillRetry[name]=now+15 end
        return changed
    end
    if id=="killer_default" then
        if skillReady(p,s,"Bon blood scent",now) and not GetGlobalBool("HS2_LMS",false)
            and p:GetNWInt("HS2_BonScentLeft",2)>0 and (p.HS2_BonEchoNext or 0)<=now then
            local before=p:GetNWInt("HS2_BonScentLeft",2)
            local used=useKit(p,2)
            local confirmed=used and p:GetNWInt("HS2_BonScentLeft",2)<before
            s.revealStatus=confirmed and "Bon scent: confirmed" or "Bon scent: no activation"
            return markSkill(s,"Bon blood scent",now,8,confirmed,s.revealStatus)
        end
    elseif id=="Nosey" then
        if not IsValid(pill) then return false end
        local before=pill:GetNWInt("lasttimeusedNOSEYSCAN",0)
        if pillInput(p,s,pill,id,"Nosey echo","PlayerButtonDown",KEY_1,now,8,1) then
            local changed=pill:GetNWInt("lasttimeusedNOSEYSCAN",0)~=before
            s.revealStatus=changed and "Nosey echo: confirmed" or "Nosey echo: input sent"
            return markSkill(s,"Nosey echo",now,8,changed,s.revealStatus)
        end
    elseif id=="Pumpkin_Rabbit" then
        -- HS2 characters.lua selects pill_pumpkinrabbitmod (tewg_collection),
        -- not pill_PRtoybox. That version sets m2CD and PRwallhaksmod on victims.
        return native("Pumpkin prey sense",1,"attack2",function() return pill:GetNWInt("m2CD",0) end,
            function() return not p.OnHold and pill:GetNWInt("m2CD",0)<=now end)
    elseif id=="The_Witch_Sheep" then
        return native("Sheep sense",1,"attack2",function() return pill:GetNWInt("Rwallhaks",0) end)
    elseif id=="Indoraptor" then
        return native("Indoraptor roar",2,"reload",function() return pill:GetNWFloat("IndoraptorRoarCooldown",0) end)
    elseif id=="Ao_Oni" then
        return native("Oni vision",1,"attack2",function() return pill:GetNWInt("OniVisionCooldown",0) end,function() return not pill:GetNWBool("OniShapeshifted",false) and pill:GetNWInt("OniVisionCooldown",0)+45<=now end)
    elseif id=="Herobrine" then
        return native("Herobrine spectral",nil,"attack2",function() return pill:GetNWFloat("_rpp_SpectralSightcd",0) end,function() return (pill._rpp_SpectralSightcd or 0)<=now and not pill:GetNWBool("HerobrineCloaked",false) end)
    elseif id=="The_Aka_Manto" then
        return native("Aka silent hunt",1,"attack2",function() return p:GetNWBool("AkaManto_SilentMode",false) end,function() return not p._isSilent and not p._postKillCooldown and not p:GetNWBool("AkaManto_SilentMode",false)
            and (not p._lastSilence or now-p._lastSilence>=30) end)
    elseif id=="Michael_Myers" then
        local H=HalloweenKnifeHunt
        if H and H.Weapon and H.Weapon(p) and H.Loadout and H.UseAbility and not p:GetNW2Bool("HK.Shape",false) and not IsValid(p:GetNW2Entity("HK.ActionWeapon")) and skillReady(p,s,"Myers pulse",now) then
            for slot=1,3 do
                local def=H.Loadout(p,slot)
                if def and def.id=="pulse" and p:GetNW2Float("HK.CD.pulse",0)<=now then
                    local before=p:GetNW2Float("HK.PulseUntil",0)
                    local ok=skillCall(s,"Myers pulse",now,5,H.UseAbility,p,slot)
                    s.revealStatus=p:GetNW2Float("HK.PulseUntil",0)>before and "Myers pulse: confirmed" or "Myers pulse: check activation"
                    return ok
                end
            end
        end
    end
    return false
end
