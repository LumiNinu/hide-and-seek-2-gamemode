-- V16: opt-in, administrator-only snapshots. No traffic without subscribers.
local channel="HS2_AI_VisualV25"
util.AddNetworkString(channel)
AddCSLuaFile("autorun/client/cl_hs2_ai_visual.lua")
local subscribers=setmetatable({}, {__mode="k"})
local function label(p,s,now)
    if not enabled:GetBool() then return "AI disabled" end
    if not active() then return "waiting for round" end
    if not p:Alive() then return "dead" end
    if not allowed(p) then
        if p:IsFrozen() then return "frozen" end
        if GetGlobalFloat("HS2_LockUntil",0)>now or (HS2.RoundLockUntil or 0)>now then return "round lock" end
        for _,k in ipairs({"HS2_RootUntil","HS2_StunUntil","HS2_SpinUntil","HS2_BlindUntil","HS2_InvertUntil","HS2_IntroStunAbilityUntil"}) do
            if p:GetNWFloat(k,0)>now then return k end
        end
        if p.HS2_TaskChannel then return "task channel" end
        if HS2_IsEmoting and HS2_IsEmoting(p) then return "emote lock" end
        return "HS2 movement lock"
    end
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
    if IsValid(pill) and (pill.plyFrozen or pill.animFreeze) then return "pill animation lock" end
    if s.ambush then return "ambush: "..s.ambush.phase end
    if s.juke then return s.juke.index==1 and "juke feint" or "juke exit" end
    if s.unstuck then return s.lastUnstuck or "unstuck" end
    if s.doorPlan then return "door: "..tostring(s.doorPhase or s.doorPlan.phase) end
    if s.hop then return "jump" end
    if s.drop then return "drop" end
    if s.taskAt then return "task" end
    if (s.hideUntil or 0)>now then return "hiding" end
    if (s.pauseUntil or 0)>now then return "ability pause" end
    if s.resting then return "stamina rest" end
    if s.stop then return "blocked" end
    if IsValid(s.enemy) then return p:Team()==TEAM_HS_KILLER and "chase" or "flee" end
    if chaseMomentum(s,now) then return p:Team()==TEAM_HS_KILLER and "chase memory" or "escape memory" end
    if (s.seenUntil or 0)>now then return "enemy memory" end
    if s.ritualGoal then return "ritual search" end
    if not s.way then return "no waypoint" end
    if forcedExplore(s,now) then return "explore (reset)" end
    return s.sprint and "roam sprint" or "roam"
end
concommand.Add("hs2_ai_visual",function(p,_,args)
    if not IsValid(p) or not p:IsPlayer() or not p:IsAdmin() then return end
    local mode=math.Clamp(math.floor(tonumber(args[1]) or 1),0,2)
    subscribers[p]=mode>0 and mode or nil
    if mode==0 then net.Start(channel); net.WriteUInt(0,4); net.Send(p) end
    local message=mode==0 and "Visual debug OFF" or (mode==1 and "Visual debug: watched/nearest bot" or "Visual debug: all bots")
    tell(p,message)
end)
hook.Add("PlayerDisconnected","HS2_AI_VisualDisconnect",function(p) subscribers[p]=nil end)
local function writePoint(q)
    net.WriteBool(isvector(q))
    if isvector(q) then net.WriteVector(q) end
end
local function sendSnapshot(bots,recipients,now)
    net.Start(channel)
    net.WriteUInt(#bots,4)
    for _,p in ipairs(bots) do
        local s=states[p] or {}; local pos=p:GetPos()
        net.WriteEntity(p); net.WriteVector(pos); net.WriteString(string.sub(p:Nick(),1,64))
        net.WriteString(label(p,s,now)); net.WriteString(personality(p))
        net.WriteUInt(math.Clamp(math.floor(staminaFraction(p)*100),0,100),7)
        net.WriteUInt(math.Clamp(math.floor(p:GetVelocity():Length2D()),0,4095),12)
        net.WriteString(navValid(s.currentArea) and tostring(s.currentArea:GetID()) or "none")
        local mn,mx=hullFor(p,p:Crouching())
        local size=mx-mn
        local killer=p:Team()==TEAM_HS_KILLER
        local proximity=cvnum(killer and "hs2_stamina_proximity" or "hs2_stamina_proximity_surv",killer and 1 or 0)~=0
        local free=proximity and isfunction(HS2_StaminaEnemyNear) and not HS2_StaminaEnemyNear(p,killer and TEAM_HS_SURVIVOR or TEAM_HS_KILLER)
        net.WriteString(tostring(s.perception or "none")..(s.lmsNavInfo and " | "..s.lmsNavInfo or "")..(s.directorInfo and " | "..s.directorInfo or "").." | music "..tostring(s.musicPhase or 0).." | heat "..string.format("%.1f",heatValue(p,s,s.currentArea,now))
            ..string.format(" | hull %.0fx%.0fx%.0f",size.x,size.y,size.z)
            .." | Shift "..(p:KeyDown(IN_SPEED) and "on" or "off").." | "..(s.recover and "regen" or "ready")
            ..(free and " | proximity free" or ""))
        local d=s.doorPlan
        net.WriteString(d and IsValid(d.ent) and (d.ent:GetClass().." #"..d.ent:MapCreationID()) or "-")
        net.WriteString(tostring((d and s.doorDetail) or ((s.hop or s.climb) and s.jumpDetail) or ((s.waypointDetailUntil or 0)>now and s.waypointDetail) or ((s.jumpProbeUntil or 0)>now and s.jumpDetail) or s.escapeInfo or s.revealStatus or s.lastExploreReset or s.lastUnstuck or s.jumpDetail or "-"))
        net.WriteUInt(math.Clamp(math.floor(now-(s.idleSince or now)),0,255),8)
        net.WriteUInt(math.Clamp(math.floor(now-(s.sectorSince or now)),0,255),8)
        local radius=0
        local path,i=s.path,s.pathIndex
        local strict=path and i and path.tight and path.tight[i]
        local landing=path and i and path.mustLand and path.mustLand[i]
        local portal=s.portalSteer
        local activePortal=portal and path and i and path.portalPairs and path.portalPairs[i]==portal.pair and now<portal.untilTime
        local visualWay=activePortal and portal.goal or s.way
        if visualWay and not s.doorPlan and not (s.hop and s.hop.started) and not s.drop and not s.unstuck then
            radius=landing and waypointBodyRadius(p) or (path and i and s.way==path[i] and pointRadius(path,i) or normalWaypointRadius())
        end
        net.WriteFloat(radius)
        net.WriteFloat(heatEnabled:GetBool() and not heatCombat(p,s,now) and heatRadius:GetFloat() or 0)
        -- Small circles keep a small registration cylinder.
        net.WriteFloat(radius)
        net.WriteFloat(heatHeight:GetFloat())
        local bodyBottom,bodyTop=waypointBodyHeight(p)
        if strict then
            local tolerance=math.Clamp(p:GetStepSize()+3,12,24)
            bodyBottom=math.max(bodyBottom,-tolerance); bodyTop=math.min(bodyTop,tolerance)
        elseif landing then bodyBottom,bodyTop=-8,8 end
        net.WriteFloat(bodyBottom); net.WriteFloat(bodyTop)
        writePoint(s.goal); writePoint((radius>0 and visualWay) or (s.hop and (s.hop.prep=="back" and s.hop.back or s.hop.goal)) or s.steer or s.way); writePoint(s.lastSeen and (s.seenUntil or 0)>now and s.lastSeen or nil)
        local path={}; local first=s.pathIndex or 1
        if s.path then for i=first,math.min(#s.path,first+7) do path[#path+1]=s.path[i] end end
        net.WriteUInt(#path,4); for _,q in ipairs(path) do net.WriteVector(q) end
        local bypass={}
        if d and d.openPlan then
            for i=d.openPlan.index,#d.openPlan.points do bypass[#bypass+1]=d.openPlan.points[i] end
        elseif d and IsValid(d.button) then bypass[1]=d.buttonGoal or d.button:WorldSpaceCenter(); if d.cross then bypass[2]=d.cross end
        elseif d and d.cross then bypass[1]=d.cross end
        net.WriteUInt(math.min(#bypass,3),2); for i=1,math.min(#bypass,3) do net.WriteVector(bypass[i]) end
        local scan=s.radialScan
        local show=scan and scan.untilTime>now
        net.WriteBool(show==true)
        if show then
            net.WriteVector(scan.origin); net.WriteUInt(math.floor(scan.radius),8)
            for i=1,12 do net.WriteUInt(math.Clamp(math.floor(scan.fractions[i]*15+0.5),0,15),4) end
        end
    end
    net.Send(recipients)
end

timer.Create("HS2_AI_VisualV19",0.18,0,function()
    if not next(subscribers) or not ready() then return end
    local bots={}
    for _,p in ipairs(player.GetBots()) do if owned(p) and p:Alive() and #bots<12 then bots[#bots+1]=p end end
    local all,byBot={},{}
    local now=CurTime()
    for p,mode in pairs(subscribers) do
        if not IsValid(p) or not p:IsAdmin() then
            subscribers[p]=nil
        elseif mode==2 then
            all[#all+1]=p
        else
            local watched=p:GetObserverTarget()
            if IsValid(watched) and not watched:IsPlayer() and watched.GetPillUser then watched=watched:GetPillUser() end
            local best,dist
            local eye=p:EyePos()
            for _,bot in ipairs(bots) do
                if bot==watched then best=bot; break end
                local distance=eye:DistToSqr(bot:GetPos())
                if not dist or distance<dist then best,dist=bot,distance end
            end
            -- Group spectators watching the same bot into a single packet.
            local key=best or false
            local recipients=byBot[key]
            if not recipients then recipients={}; byBot[key]=recipients end
            recipients[#recipients+1]=p
        end
    end
    if #all>0 then sendSnapshot(bots,all,now) end
    for bot,recipients in pairs(byBot) do
        sendSnapshot(bot and {bot} or {},recipients,now)
    end
end)
