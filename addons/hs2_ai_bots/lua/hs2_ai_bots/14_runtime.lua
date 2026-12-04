-- HS2 AI Bots V13 | private module environment
function reset(p) states[p]=nil end
hook.Add("HS2_RoundStart","HS2_StandaloneAI_SafeSpawn",function()
    for _,p in ipairs(player.GetBots()) do if owned(p) then pendingSpawns[p]=true end end
end)
hook.Add("HS2_RoundEnd","HS2_StandaloneAI_Classes",function()
    for _,p in ipairs(player.GetBots()) do if owned(p) then p.HS2_AIClassPrepared=nil; pendingSpawns[p]=nil; reset(p) end end
end)
hook.Add("PlayerSpawn","HS2_StandaloneAI_Reset",function(p) if owned(p) then reset(p) end end)
hook.Add("PlayerDeath","HS2_StandaloneAI_Death",function(p) if owned(p) then pendingSpawns[p]=nil; reset(p) end end)
hook.Add("PlayerDisconnected","HS2_StandaloneAI_Leave",function(p) reset(p) end)
hook.Add("EntityTakeDamage","HS2_StandaloneAI_TaskInterrupt",function(p,dmg)
    if owned(p) and dmg:GetDamage()>0 and states[p] then states[p].taskAt=nil end
end)
-- Myers grab is a server-side session. Bots cannot answer the client QTE,
-- but they can use the native held stab and normal release without bypassing it.
function myersHeld(p,now)
    if not owned(p) or p:GetNWString("HS2_CharID","")~="Michael_Myers" or not p:Alive()
        or p:GetNW2Bool("HK.Victim",false) or not IsValid(p:GetNW2Entity("HK.ActionWeapon")) then return false end
    local weapon=p:GetNW2Entity("HK.ActionWeapon")
    if weapon~=p:GetActiveWeapon() or weapon:GetClass()~="weapon_halloween_knife" then return false end
    local phase=p:GetNW2Int("HK.Phase",0)
    if phase==1 then
        local s=state(p)
        local target=weapon:GetNW2Entity("HK.Target")
        local start=p:GetNW2Float("HK.Start",now)
        local stop=not active() or not enabled:GetBool() or not abilities:GetBool()
            or not playing(target,TEAM_HS_SURVIVOR) or (HS2_KillerAbilityBlocked and HS2_KillerAbilityBlocked(p))
            or now-start>6
        if stop then
            if isfunction(HalloweenKnifeChoose) and now>=(s.heldRetry or 0) then
                s.heldRetry=now+0.5; skillCall(s,"Myers release",now,1,HalloweenKnifeChoose,p,0)
            end
        elseif now-start>=0.5 and now>=(s.heldRetry or 0) and isfunction(HalloweenKnifeStab) then
            s.heldRetry=now+1.5; skillCall(s,"Myers held stab",now,1.5,HalloweenKnifeStab,p)
        end
    end
    return phase~=0
end
-- Decisions are staggered and traces/pathfinding do not run on every user command.
local cursor=0
local lastError=setmetatable({}, {__mode="k"})
local function updateAbilityMove(p,s,now)
    local ok,result=xpcall(function() return abilityMoveTick(p,s,now) end,debug.traceback)
    if ok then return result end
    if s.abilityMove then s.abilityMove.move=false; s.abilityMove.exit=true end
    if (lastError[p] or 0)<=now then
        lastError[p]=now+10
        ErrorNoHalt("[HS2 AI] Special movement: "..tostring(result).."\n")
    end
    return true
end
timer.Create("HS2_StandaloneAI_Think",0.1,0,function()
    if not ready() then return end
    local now=CurTime()
    installRoundPolicy()
    updateLMSClock(now)
    directorUpdate(now)
    local bots=player.GetBots()
    local count=#bots
    if count==0 then return end
    local began=SysTime()
    local deadline=began+aiThinkBudget:GetFloat()/1000
    local decisions=0
    for _=1,count do
        cursor=cursor%count+1
        local p=bots[cursor]
        if owned(p) then
            if enabled:GetBool() and not active() and not p.HS2_AIClassPrepared and HS2.GetProfile and HS2_CHARACTERS then prepareClasses(p) end
            if states[p] and states[p].abilityMove and updateAbilityMove(p,states[p],now) then
                -- Special native movement must run before allowed() rejects FLY/NOCLIP.
            elseif myersHeld(p,now) then
                local s=state(p); s.way=nil; s.steer=nil; s.hop=nil; s.attack=false; s.sprint=false
            elseif owned(p) and (p:GetNWString("HS2_CharID","")=="The_Locust" or p:GetNWString("HS2_CharID","")=="Bendy_RedRawn")
                and IsValid(p.pk_pill_ent) and (p.pk_pill_ent:GetNWBool("locust_indomain_gen",false) or p.pk_pill_ent:GetNWBool("EnterPortal_redrawn",false)) then
                local s=state(p); s.way=nil; s.steer=nil; s.attack=false; s.sprint=false
            elseif allowed(p) then
                if pendingSpawns[p] then pendingSpawns[p]=nil; repairSpawn(p) end
                local s=state(p)
                if now >= (s.nextThink or 0) then
                    decisions=decisions+1
                    local ok,err=xpcall(function()
                        if not updateRecovery(p,s,now) then decide(p,s,now) end
                    end,debug.traceback)
                    local urgent=s.unstuck or s.stop or s.doorPlan or s.climb or s.lookYaw or pursuitPressure(p,s,now) or (s.blockedSince and now-s.blockedSince>0.25)
                    s.nextThink=now+(urgent and math.min(aiThinkInterval:GetFloat(),0.20) or aiThinkInterval:GetFloat())+math.Rand(0,urgent and 0.06 or 0.12)
                    if not ok then
                        clearDoorPlan(s); s.way=nil; s.steer=nil; s.attack=false; s.sprint=false; s.stop=true
                        s.nextThink=now+2
                        if (lastError[p] or 0)<=now then
                            lastError[p]=now+10
                            ErrorNoHalt("[HS2 AI] "..tostring(err).."\n")
                        end
                    end
                end
            elseif not active() or not p:Alive() then reset(p)
            elseif states[p] then states[p].unstuck=nil; states[p].stuckAt=nil; states[p].stuckPos=nil; states[p].walkWatch=nil; clearDoorPlan(states[p]) end
        end
        if SysTime()>=deadline then break end
    end
    local elapsed=(SysTime()-began)*1000
    aiPerf=aiPerf or {avg=0,peak=0}
    aiPerf.avg=aiPerf.avg*0.9+elapsed*0.1
    aiPerf.peak=math.max(aiPerf.peak,elapsed)
    aiPerf.decisions=decisions
end)
