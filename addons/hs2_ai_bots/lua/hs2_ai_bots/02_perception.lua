-- HS2 AI Bots V13 | private module environment
function lineOfSight(p, other)
    if not IsValid(p) or not IsValid(other) then return false end
    local f=filter(p,other)
    -- Use actual player hull/eyes, not the potentially huge pill render bounds.
    for _,point in ipairs({other:WorldSpaceCenter(),other:EyePos()}) do
        local tr=util.TraceLine({start=p:EyePos(), endpos=point,mask=bit.bor(MASK_VISIBLE,MASK_SOLID),filter=f})
        if not tr.Hit and not tr.StartSolid and not tr.AllSolid then return true end
    end
    return false
end
function sight(p,other)
    return IsValid(p) and IsValid(other) and inVisionCone(p,other) and lineOfSight(p,other)
end
-- Only effects actually rendered by the installed HS2 code grant wall vision.
-- Never use a cooldown alone unless its activation window is verified in the source.
function updateScan(p,now)
    if p:GetNWString("HS2_CharID","")~="Nosey" then return end
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
    if not IsValid(pill) then return end
    local ending=pill:GetNWInt("lasttimeusedNOSEYSCAN",0)
    local st=state(p)
    if ending~=st.scanEnd then
        st.scanEnd=ending; st.scanOrigin=nil
        if ending-now>5.8 then st.scanOrigin=p:GetPos() end
    end
end
-- Match the server's HS2_LMS_WHPulse timer and initial StartLMS reveal.
-- No net detours or changes to the gamemode. A missing/paused timer never grants vision.
local lmsClock={}
local exactLMS=setmetatable({}, {__mode="k"})
hook.Add("HS2_AI_LMSReveal","HS2_StandaloneAI_ExactLMSReveal",function(listener,target,duration)
    if not owned(listener) or not IsValid(target) or not isnumber(duration) then return end
    exactLMS[listener]={target=target,untilTime=CurTime()+duration,round=HS2.RoundStartTime}
    local s=states[listener]
    if s then s.nextThink=0 end
end)
function updateLMSClock(now)
    if not GetGlobalBool("HS2_LMS",false) then lmsClock={}; if next(exactLMS) then exactLMS=setmetatable({}, {__mode="k"}) end; return end
    local left=timer.TimeLeft("HS2_LMS_WHPulse")
    if type(left)~="number" or left<0 then lmsClock={}; return end
    local interval=math.Clamp(cvnum("hs2_lms_wh_interval",10),2,120)
    local due=now+left
    if not lmsClock.due then
        lmsClock.start=due-interval
    elseif due>lmsClock.due+0.10 then
        -- Timer was restarted or fired; the previous deadline is the pulse time.
        -- If the server was stalled, use the actual observed reset instead.
        lmsClock.start=math.max(lmsClock.due,now-0.15)
    elseif due<lmsClock.due-0.25 then
        lmsClock.start=due-interval
    end
    lmsClock.due=due
end
function lmsAura(p,v,now)
    if not GetGlobalBool("HS2_LMS",false) then return nil end
    local killer=p:Team()==TEAM_HS_KILLER
    if killer and v~=HS2.LMS_Survivor then return nil end
    local count=0
    for _,k in ipairs(team.GetPlayers(TEAM_HS_KILLER)) do
        if playing(k,TEAM_HS_KILLER) then count=count+1 end
    end
    if count>=2 then return "LMS double trouble" end
    local actual=exactLMS[p]
    if actual and actual.round==HS2.RoundStartTime then
        if actual.target==v and now<actual.untilTime then return "LMS pulse" end
        return nil
    end
    -- Compatibility for installations still using the older gamemode.
    local duration=math.Clamp(cvnum(killer and "hs2_lms_wh_pulse_killer" or "hs2_lms_wh_pulse_surv",killer and 5 or 3),1,30)
    if lmsClock.start and now>=lmsClock.start-0.05 and now-lmsClock.start<duration then return "LMS pulse" end
end
function auraReason(p,v,now)
    if not auraEnabled:GetBool() then return nil end
    local killer=p:Team()==TEAM_HS_KILLER
    if not playing(v,killer and TEAM_HS_SURVIVOR or TEAM_HS_KILLER) then return nil end
    if not killer and (v:GetNWFloat("HS2_NGExposedUntil",0)>now or v:GetNWFloat("HS2_TrapRevealUntil",0)>now) then return "exposed killer" end
    local lms=lmsAura(p,v,now)
    if lms then return lms end
    if not killer then return nil end
    local id=p:GetNWString("HS2_CharID","")
    if id=="Michael_Myers" and HalloweenKnifeHunt and HalloweenKnifeHunt.Weapon(p) and not p:GetNW2Bool("HK.Shape",false) then
        if not v:GetNW2Bool("HK.Shape",false) and not (v:GetNW2Bool("HK.Victim",false) and v:GetNW2Int("HK.Phase",0)>=2) then
            if p:GetNW2Float("HK.PulseUntil",0)>now then return "Myers pulse" end
            local r=p.HKHuntTargets and p.HKHuntTargets[v]
            if r and p:GetNW2Entity("HK.StalkTarget")~=v and (r.markUntil or 0)>now and HalloweenKnifeHunt.StalkTier(p,v)>0 then return "Myers mark" end
        end
    end
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
    if not IsValid(pill) or not pill.formTable then return nil end
    local ft=pill.formTable
    if id=="Pumpkin_Rabbit" and pill:GetPillForm()=="pill_pumpkinrabbitmod"
        and ft.pr_initialize and v:GetNWBool("PRwallhaksmod",false) then return "Pumpkin aura" end
    if ft.exe_initialize and (v:GetNWFloat("HS2_WH_EXE",0)>now or v:GetNWBool("EXETrap",false)) then return "EXE aura" end
    if ft.HandleAnimEvent_g_aooni and v:GetNWFloat("HS2_WH_ONI",0)>now then return "Oni vision" end
    if (id=="killer_default" or id=="The_Withered_Bon") and v:GetNWFloat("HS2_WH_BON",0)>now then return "Bon scent" end
    if id=="The_Withered_Bon" and (v:GetNW2Float("outline_witheredbon_gentoi",0)>now
        or v:GetNW2Float("outline_witheredbon_gentoi_distance",0)>now) then return "Withered mark" end
    if id=="The_Witch_Sheep" and pill:GetNWInt("Rwallhaks",0)>now and v:GetColor().a>30 then return "Sheep sense" end
    if id=="The_Aka_Manto" and p:GetNWBool("AkaManto_SilentMode",false) and p:GetPos():DistToSqr(v:GetPos())<=500^2 then return "Aka sense" end
    if id=="The_Locust" and ft._locust_pill_ds and v:GetNWInt("OutlineEntity_locust_gen",0)>now and v:GetColor().a>30 then return "Locust outline" end
    if id=="Herobrine" and (pill:GetNWFloat("_rpp_SpectralSightcd",0)>now or v:GetNWFloat("_rpp_hallucinationhighlight",0)>now) then return "Herobrine vision" end
    if id=="Indoraptor" then
        -- The server sets a 30s cooldown and sends a 5s aura to the owner together.
        local remain=pill:GetNWFloat("IndoraptorRoarCooldown",0)-now
        if remain>25 and remain<=30 and pill:GetPos():DistToSqr(v:GetPos())<=3500^2 then return "Indoraptor roar" end
        if pill:GetNWInt("Swallhaks",0)>now and v:GetColor().a>30 then return "Indoraptor outline" end
    end
    if id=="Nosey" then
        local ending=pill:GetNWInt("lasttimeusedNOSEYSCAN",0)
        local st=state(p)
        if st.scanOrigin and st.scanEnd==ending and ending>now and ending-now<=7 then
            local radius=8000*math.Clamp((7-(ending-now))/7,0,1)
            if st.scanOrigin:DistToSqr(v:GetPos())<=radius^2 then return "Nosey echo" end
        end
    end
end
