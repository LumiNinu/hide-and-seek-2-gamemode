-- V19: directional vision and event-based hearing, never tracking a hidden entity.
visionFOV=CreateConVar("hs2_ai_fov","120",FCVAR_ARCHIVE,"Horizontal vision cone",60,170)
hearingEnabled=CreateConVar("hs2_ai_hearing","1",FCVAR_ARCHIVE,"Hear actual server sound events",0,1)
function inVisionCone(p,other)
    local dir=other:GetPos()-p:GetPos(); dir.z=0
    if dir:Length2D()<1 then return true end
    local forward=p:EyeAngles():Forward(); forward.z=0
    if forward:Length2D()<0.01 then return false end
    return forward:GetNormalized():Dot(dir:GetNormalized())>=math.cos(math.rad(visionFOV:GetFloat()*0.5))
end
local patterns={"footstep","player/footsteps/","bon_walkstep","bon_runstep","circlestep","ds.oni","redrawn_step","locust_body_step","ignitedones/step_","redimated/herobrine/step","nexus/indoraptor/step","gentoi/witheredbon/step"}
local recent=setmetatable({}, {__mode="k"})
local function footSound(data)
    local name=string.lower(tostring(data.SoundName or "").." "..tostring(data.OriginalSoundName or ""))
    for _,pattern in ipairs(patterns) do if name:find(pattern,1,true) then return true end end
    return false
end
hook.Add("EntityEmitSound","HS2_AI_HearingV19",function(data)
    if not hearingEnabled:GetBool() or not enabled:GetBool() or not ready() or not active() or not footSound(data) then return end
    if (tonumber(data.Volume) or 1)<=0.04 or bit.band(data.Flags or 0,SND_STOP or 4)~=0 then return end
    local e=data.Entity
    if not IsValid(e) then return end
    local source=e:IsPlayer() and e or HS2_KitKillerOf and HS2_KitKillerOf(e)
    if not IsValid(source) and isfunction(e.GetPillUser) then source=e:GetPillUser() end
    if not IsValid(source) or not source:IsPlayer() or not source:Alive() or source:Crouching() then return end
    if source:Team()==TEAM_HS_KILLER and HS2.IsKillerConcealed and HS2.IsKillerConcealed(source) then return end
    local now=CurTime()
    if (recent[source] or 0)>now then return end
    recent[source]=now+0.30
    local q=isvector(data.Pos) and data.Pos or e:GetPos()
    local range=math.Clamp((tonumber(data.SoundLevel) or 75)-40,10,75)*12*math.Clamp(tonumber(data.Volume) or 1,0.15,1)
    for p,s in pairs(states) do
        if owned(p) and p:Alive() and p~=source and ((p:Team()==TEAM_HS_SURVIVOR and source:Team()==TEAM_HS_KILLER) or (p:Team()==TEAM_HS_KILLER and source:Team()==TEAM_HS_SURVIVOR)) then
            local dist=p:GetPos():Distance(q)
            if dist<=range and math.abs(p:GetPos().z-q.z)<130 and (s.hearingAt or 0)<=now then
                s.hearingAt=now+0.45
                local tr=util.TraceLine({start=p:EyePos(),endpos=q+Vector(0,0,20),mask=MASK_SOLID_BRUSHONLY,filter=p})
                if not tr.Hit or dist<=range*0.42 then
                    -- Snapshot with error, not an entity reference or continuously updated coordinates.
                    local error=tr.Hit and 85 or 35
                    s.heardPos=q+Vector(math.Rand(-error,error),math.Rand(-error,error),0)
                    s.heardUntil=now+2.6; s.heardAt=now
                end
            end
        end
    end
end)
local chaseGrace=CreateConVar("hs2_ai_chase_grace","10",FCVAR_ARCHIVE,"Keep pursuit or escape after the last chase cue",4,20)
function extendPursuit(s,now)
    s.chaseHoldUntil=math.max(s.chaseHoldUntil or 0,now+chaseGrace:GetFloat())
end
function chaseMomentum(s,now)
    return (s.musicPhase or 0)>=4 or (s.chaseHoldUntil or 0)>now
end
function pursuitPressure(p,s,now)
    return chaseMomentum(s,now) or GetGlobalBool("HS2_LMS",false) or IsValid(s.enemy) or (s.seenUntil or 0)>now
end
function rememberThreat(p,s,point,now,source)
    if not point then return end
    s.lastSeen=point; s.seenUntil=now+12; s.threatAt=now; s.threatSource=source
    extendPursuit(s,now)
end
local survivorLookInterval=CreateConVar("hs2_ai_survivor_look_interval","5",FCVAR_ARCHIVE,"Seconds between survivor rear checks in chase",3,12)
function updateSenses(p,s,enemy,now)
    local lms=GetGlobalBool("HS2_LMS",false)
    local killer=p:Team()==TEAM_HS_KILLER
    local phase=cvnum("hs2_chase_enabled",1)~=0 and not lms and (tonumber(p.HS2_LastChaseLvl) or 0) or 0
    local was=s.musicPhase or 0
    s.musicPhase=phase
    if phase>=4 then extendPursuit(s,now) end
    if lms and not s.lmsAlert then
        s.lmsAlert=true; s.lmsBurstUntil=now+3; s.scanLookAt=now+(killer and 0 or 3)
        s.patrol=nil; s.patrolAt=0; s.task=nil; s.taskAt=nil; s.hideUntil=nil; s.pauseUntil=nil
        s.lmsGoal=nil; s.lmsTry=0; s.lmsNavInfo=nil; s.lmsOrigin=p:GetPos()
        if not killer and not s.doorPlan and not s.fleeGoal then
            s.path=nil; s.pathIndex=nil; s.pathGoal=nil; s.portalSteer=nil; s.localPathPatch=nil
            s.localGoal=nil; s.localAt=0
        end
    elseif not lms then s.lmsAlert=nil; s.lmsBurstUntil=nil; s.lmsNavInfo=nil end
    if phase>=4 and was<4 then
        s.musicLost=nil
        s.scanLookAt=now+(killer and 0 or survivorLookInterval:GetFloat())
    end
    if phase<4 then s.musicLost=nil end
    local heard=hearingEnabled:GetBool() and (s.heardUntil or 0)>now and s.heardPos
    local fresh=heard and (s.heardAt or 0)>(s.usedHearingAt or 0)
    if IsValid(enemy) then
        s.musicLost=nil; s.alertUntil=now+1.2
        extendPursuit(s,now)
        if killer then s.lookYaw=nil; s.lookReached=nil; return end
        -- A revealed killer is genuine knowledge even outside the camera cone.
        rememberThreat(p,s,enemy:GetPos(),now,s.perception or "LOS")
        s.lookYaw=nil; s.lookReached=nil
        if fresh then s.usedHearingAt=s.heardAt end
        return
    end
    if fresh then
        s.usedHearingAt=s.heardAt; s.musicLost=nil
        if chaseMomentum(s,now) or not killer then extendPursuit(s,now) end
        if not killer then
            -- Footsteps refresh an approximate threat snapshot without turning
            -- the camera on each sound. Prefer very recent vision/WH.
            if (s.threatAt or 0)<now-0.8 or not s.lastSeen then
                s.lastSeen=heard; s.seenUntil=math.max(s.seenUntil or 0,now+8); s.threatAt=now; s.threatSource="sound"
                s.perception="heard killer / fleeing"
            else
                s.seenUntil=math.max(s.seenUntil or 0,now+3)
            end
        elseif (s.memoryAt or 0)<now-0.8 and ((s.seenUntil or 0)<=now or not s.lastSeen or heard:DistToSqr(s.lastSeen)>90^2) then
            s.lastSeen=heard; s.seenUntil=math.max(s.seenUntil or 0,now+(chaseMomentum(s,now) and 10 or 3)); s.searchGoal=nil; s.searchVisited=nil; s.searchCount=nil; s.searchTry=nil; s.searchAnchor=nil; s.memoryLead=nil; s.memoryEnemy=nil
            s.perception="heard step (estimated)"
        end
        if killer then
            s.lookYaw=(heard-p:GetPos()):Angle().y; s.lookUntil=now+0.9; s.lookReached=nil; s.lookKind="sound"
        end
    end
    if s.lookReached and now-s.lookReached>=0.18 and math.abs(math.AngleDifference(p:EyeAngles().y,s.lookYaw or p:EyeAngles().y))<24 then
        -- A failed rear check does not cancel an active chase soundtrack.
        s.lookYaw=nil; s.lookReached=nil; s.lookKind=nil
    elseif not s.lookYaw or now>(s.lookUntil or 0) then
        s.lookYaw=nil; s.lookReached=nil
        if (phase>=3 or lms or chaseMomentum(s,now) or (not killer and (s.seenUntil or 0)>now)) and now>=(s.scanLookAt or 0) then
            local moving=s.lookRoute or s.goal
            local dir=moving and moving-p:GetPos() or p:GetVelocity()
            local yaw=dir:Length2D()>12 and dir:Angle().y or p:EyeAngles().y
            local interval=killer and ((phase>=4 or lms) and math.Rand(0.95,1.55) or math.Rand(2,3))
                or ((chaseMomentum(s,now) or lms or (s.seenUntil or 0)>now) and survivorLookInterval:GetFloat() or math.Rand(7,10))
            s.scanLookAt=now+interval
            s.lookYaw=yaw+(s.lookSide or 1)*(killer and 125 or 165)
            s.lookSide=-(s.lookSide or 1); s.lookUntil=now+(killer and 1.35 or 0.85)
            s.lookKind=killer and "search" or "rear"
        end
    end
    if chaseMomentum(s,now) or lms or (not killer and (s.seenUntil or 0)>now) then s.alertUntil=now+1.2
    elseif not heard then s.alertUntil=0 end
    if (phase>=3 or lms) and not s.perception then
        s.perception=lms and "LMS alert" or "chase music "..phase
    end
end
