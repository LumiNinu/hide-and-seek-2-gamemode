-- HS2 AI Bots V13 | private module environment
function reached(pos,point)
    return math.abs(pos.z-point.z)<22 and pos:DistToSqr(point)<19*19
end
function canDuck(p)
    return p:GetMoveType()==MOVETYPE_WALK and p:GetNW2Bool("HS2_MyersAllowCrouch",true)
end
function isDoor(e)
    if not IsValid(e) then return false end
    local c=e:GetClass()
    return c=="prop_door_rotating" or c=="func_door" or c=="func_door_rotating" or c=="func_movelinear"
end
doorLinks={}
function isButton(e)
    if not IsValid(e) then return false end
    local c=e:GetClass()
    return c=="func_button" or c=="func_rot_button" or c=="momentary_rot_button" or c=="gmod_button"
end
function hullFor(p,duck)
    duck=duck==true
    -- HS2 sets the player hull from the pill model height, independently of
    -- its visual mesh. GetHull/GetHullDuck are the authoritative stance
    -- sizes; collision bounds can still be interpolating during a transition.
    local mn,mx
    if duck then mn,mx=p:GetHullDuck() else mn,mx=p:GetHull() end
    if duck==p:Crouching() then
        local a,b=p:GetCollisionBounds()
        -- A standing probe must never silently use the short duck hull.
        -- While ducking, use the configured eventual crouch volume so input
        -- can actually initiate a duck under a lintel.
        if not duck then
            return Vector(math.min(mn.x,a.x),math.min(mn.y,a.y),math.min(mn.z,a.z)),
                Vector(math.max(mx.x,b.x),math.max(mx.y,b.y),math.max(mx.z,b.z))
        end
    end
    return mn,mx
end
-- V20: shrink (units per side) is only used by the movement look-ahead; the
-- engine slides along frames, so a hull touching a door jamb is not a dead end.
function passage(p,a,b,duck,target,shrink)
    local mins,maxs=hullFor(p,duck)
    local lift=math.min(p:GetStepSize(),18)
    local sh=shrink or 0
    return util.TraceHull({start=a+Vector(0,0,lift),endpos=b+Vector(0,0,lift),
        mins=Vector(mins.x+sh,mins.y+sh,0),maxs=Vector(maxs.x-sh,maxs.y-sh,math.max(8,maxs.z-lift)),
        mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=filter(p,target)})
end
function blocked(tr) return tr.Hit or tr.StartSolid or tr.AllSolid end
-- Full-height local movement probe. A clear raised step trace alone is not
-- enough for a tall pill: its feet and head must fit at the proposed point.
function fullHullRoom(p,q,duck,target)
    local mn,mx=hullFor(p,duck)
    local at=q+Vector(0,0,1)
    return not blocked(util.TraceHull({start=at,endpos=at,mins=mn,maxs=mx,
        mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=filter(p,target)}))
end
-- Probe stairs as a sequence of engine-sized steps, not a diagonal hull through
-- the risers. Use the actual standing/crouch hull and preserve overhead clearance.
function stepWay(p, dest, duck, target)
    local pos=p:GetPos()
    local delta=dest-pos; delta.z=0
    local len=delta:Length2D()
    if len<4 or len>150 then return false end
    local step=math.Clamp(p:GetStepSize(),0,48)
    if step<2 then return false end
    local mins,maxs=hullFor(p,duck)
    local f=filter(p,target)
    local function trace(a,b)
        return util.TraceHull({start=a,endpos=b,mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    end
    local descending=dest.z<pos.z-5
    local n=math.Clamp(math.ceil(len/(descending and 12 or 18)),1,descending and 13 or 9)
    local at=pos+Vector(0,0,1)
    for i=1,n do
        local q=pos+delta*(i/n); q.z=at.z
        local across=trace(at,q)
        local top=q
        if blocked(across) then
            if isDoor(across.Entity) then return false end
            local up=trace(at,at+Vector(0,0,step))
            if blocked(up) then return false end
            top=q+Vector(0,0,step)
            if blocked(trace(at+Vector(0,0,step),top)) then return false end
        end
        local down=trace(top,Vector(top.x,top.y,at.z-step-3))
        if down.StartSolid or down.AllSolid or not down.Hit or down.HitNormal.z<0.6 then return false end
        local nextPos=down.HitPos+Vector(0,0,1)
        if nextPos.z-at.z>step+1 or at.z-nextPos.z>step+3 or blocked(trace(nextPos,nextPos)) then return false end
        at=nextPos
    end
    if math.abs(at.z-dest.z)<=step+5 then return true end
    -- A wide player hull straddles the previous tread on descent. Its bottom
    -- can remain above the NAV height until the trailing edge clears the riser.
    -- Confirm the centre floor separately, but never accept an unsupported gap.
    if dest.z<pos.z and at.z>=dest.z and at.z-dest.z<=2*step+4 then
        local floor=util.TraceLine({start=at+Vector(0,0,2),endpos=at-Vector(0,0,2*step+6),
            mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        return floor.Hit and not floor.StartSolid and floor.HitNormal.z>=0.65
            and not isDoor(floor.Entity) and math.abs(floor.HitPos.z-dest.z)<=step
    end
    return false
end

-- Follow a supported stair corridor in either direction. A NAV ramp is
-- an approximation of the individual treads, so project each short target
-- onto the actual floor rather than tracing a diagonal through the risers.
function stairWalkTarget(p,dest,duck,target,marked)
    if not p:OnGround() or not dest then return nil end
    local pos=p:GetPos(); local delta=dest-pos; delta.z=0
    local len=delta:Length2D()
    if len<6 or (not marked and math.abs(dest.z-pos.z)<=5) then return nil end
    local step=math.Clamp(p:GetStepSize(),0,48)
    if step<4 then return nil end
    local dir=delta:GetNormalized()
    local f=filter(p,target)
    local rising=dest.z>pos.z+5
    local descending=dest.z<pos.z-5
    -- Prefer a longer checked lead so a running bot does not brake every
    -- tread. Fall back to a short segment only if geometry requires it.
    local reach=math.Clamp(p:GetVelocity():Length2D()*0.22+48,64,100)
    for _,distance in ipairs({math.min(len,reach),math.min(len,48),math.min(len,24)}) do
        local q=pos+dir*distance
        local expected=pos.z+(dest.z-pos.z)*(distance/len)
        local span=math.min(96,step*4+4)
        local top=math.min(math.max(pos.z,expected)+step+4,pos.z+span)
        local bottom=math.max(math.min(pos.z,expected)-step-8,pos.z-span)
        local floor=util.TraceLine({start=Vector(q.x,q.y,top),endpos=Vector(q.x,q.y,bottom),
            mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        if floor.Hit and not floor.StartSolid and not floor.AllSolid and floor.HitNormal.z>=0.65 and not isDoor(floor.Entity)
            and math.abs(floor.HitPos.z-expected)<=step+8
            and (not rising or floor.HitPos.z>=pos.z-step)
            and (not descending or floor.HitPos.z<=pos.z+step)
            and stepWay(p,floor.HitPos,duck,target) then
            return floor.HitPos
        end
    end
end
-- Check intentional short descent: horizontal head/body clearance at takeoff,
-- then a swept landing with the real hull. Never leap into an unknown void.
function dropWay(p,dest,duck,target)
    local start=p:GetPos(); local delta=dest-start; local len=delta:Length2D()
    local drop=start.z-dest.z
    if maxDrop:GetFloat()<=0 or drop<=p:GetStepSize()+2 or drop>maxDrop:GetFloat() or len<8 or len>150 then return false end
    local mins,maxs=hullFor(p,duck); local f=filter(p,target)
    local a=start+Vector(0,0,2); local b=Vector(dest.x,dest.y,a.z)
    local across=util.TraceHull({start=a,endpos=b,mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    if blocked(across) then return false end
    local down=util.TraceHull({start=b,endpos=dest-Vector(0,0,6),mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    if down.StartSolid or down.AllSolid or not down.Hit or down.HitNormal.z<0.65 or math.abs(down.HitPos.z-dest.z)>12 then return false end
    local landing=down.HitPos+Vector(0,0,2)
    return not blocked(util.TraceHull({start=landing,endpos=landing,mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f}))
end
-- NAV may be below a table but not contain an actual connection off its edge.
-- Look for a nearby lower floor in the desired direction before giving up.
function localDrop(p,s,dest,now)
    if maxDrop:GetFloat()<=0 or not p:OnGround() or now<(s.dropProbeAt or 0) or now<(s.dropFailedUntil or 0) then return nil end
    s.dropProbeAt=now+1.25
    local pos=p:GetPos(); local delta=dest-pos; delta.z=0
    local yaw=delta:Length2D()>8 and delta:Angle().y or p:EyeAngles().y
    local f=filter(p)
    for _,off in ipairs({0,45,-45,90,-90,180}) do
        local dir=Angle(0,yaw+off,0):Forward()
        for _,len in ipairs({64,112}) do
            local q=pos+dir*len
            local floor=util.TraceLine({start=q+Vector(0,0,8),endpos=q-Vector(0,0,maxDrop:GetFloat()+4),mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
            if floor.Hit and not floor.StartSolid and floor.HitNormal.z>=0.65 and (dropWay(p,floor.HitPos,false) or (canDuck(p) and dropWay(p,floor.HitPos,true))) then return floor.HitPos end
        end
    end
end
function clearWay(p, dest, target, duck)
    local start = p:GetPos()
    if start:DistToSqr(dest)>320*320 then return false end
    if math.abs(dest.z-start.z)>40 then return stepWay(p,dest,duck,target) or dropWay(p,dest,duck,target) end
    local tr=passage(p,start,dest,duck,target)
    if blocked(tr) then return not isDoor(tr.Entity) and (stepWay(p,dest,duck,target) or dropWay(p,dest,duck,target)) end
    local delta=dest-start
    local n=math.Clamp(math.ceil(delta:Length2D()/80),1,4)
    for i=1,n do
        local point=start+delta*(i/n)
        local ground=util.TraceLine({start=point+Vector(0,0,24),endpos=point-Vector(0,0,64),
            mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=filter(p,target)})
        if not ground.Hit or ground.HitNormal.z<0.6 then return dropWay(p,dest,duck,target) end
    end
    return true
end
-- Jump input is allowed only under the same rules as ordinary HS2 players.
function jumpAllowed(p,now)
    if p:GetMoveType()~=MOVETYPE_WALK or (p.HS2_JumpNext or 0)>now or not canDuck(p) then return false end
    if not p:GetNW2Bool("HS2_MyersAllowJump",true) or p:GetJumpPower()<=0 then return false end
    local force=cvnum("hns_fdj_server_force",-1)
    return force~=1 and (force==0 or not p:GetNWBool("hns_fdj",false))
end
function jumpRise(p)
    local gravity=p:GetGravity()
    if gravity<=0 then gravity=1 end
    gravity=math.max(1,cvnum("sv_gravity",600)*gravity)
    local power=p:GetJumpPower()
    local _,stand=p:GetHull()
    local _,duck=p:GetHullDuck()
    return math.Clamp(power*power/(2*gravity)+math.max(0,stand.z-duck.z)*0.7-5,0,85)
end
function navRise(p)
    if not canDuck(p) or p:GetJumpPower()<=0 then return p:GetStepSize() end
    if not jumpAllowed(p,CurTime()) then
        -- A transient cooldown must not invalidate an otherwise good route.
        local force=cvnum("hns_fdj_server_force",-1)
        if force==1 or (force~=0 and p:GetNWBool("hns_fdj",false)) or not p:GetNW2Bool("HS2_MyersAllowJump",true) then return p:GetStepSize() end
    end
    return math.max(p:GetStepSize(),jumpRise(p))
end
-- Trace a low obstacle, overhead space and a walkable landing using the duck hull.
-- A solid wall is not a jump target. No SetPos, SetVelocity or artificial stamina.
function probeHop(p,dest)
    if not dest or not p:OnGround() or not jumpAllowed(p,CurTime()) then return nil end
    local pos=p:GetPos()
    local dir=dest-pos; dir.z=0
    local length=dir:Length2D()
    local step=p:GetStepSize()
    local rise=jumpRise(p)
    if rise<=step+3 then return nil,"low jump power" end
    if length<8 then
        if dest.z-pos.z<=step+3 then return nil,"no jump direction" end
        dir=p:GetForward(); dir.z=0; length=24
    end
    dir:Normalize()
    local mins,maxs=p:GetHullDuck()
    local f=filter(p)
    local function hull(a,b)
        return util.TraceHull({start=a,endpos=b,mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
    end
    local base=pos+Vector(0,0,step+2)
    local front=hull(base,base+dir*math.min(64,length+18))
    if isDoor(front.Entity) then return nil,"door" end
    if front.StartSolid or front.AllSolid or not front.Hit or front.HitNormal.z>0.6 then
        -- A low lip may be below step height, or the swept hull may already
        -- touch its side. A narrow horizontal ray can identify the obstacle
        -- without pretending the player's full hull fits through it.
        local low=pos+Vector(0,0,math.max(6,step*0.55))
        front=util.TraceLine({start=low,endpos=low+dir*math.min(64,length+18),
            mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        if front.StartSolid or front.AllSolid or not front.Hit or front.HitNormal.z>0.6 or isDoor(front.Entity) then return nil,"no low obstacle" end
        front.HS2_PointTrace=true
    end
    local high=pos+Vector(0,0,rise+2)
    local up=hull(pos+Vector(0,0,2),high)
    if blocked(up) then return nil,"overhead blocked" end
    if not p:Crouching() then
        local standMin,standMax=p:GetHull()
        local first=util.TraceHull({start=pos+Vector(0,0,2),endpos=pos+Vector(0,0,math.min(12,rise)),mins=standMin,maxs=standMax,mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
        if blocked(first) then return nil,"standing headroom" end
    end
    local radius=math.max(math.abs(mins.x),math.abs(mins.y),math.abs(maxs.x),math.abs(maxs.y))
    local near=math.Clamp((front.HitPos-pos):Dot(dir)+(front.HS2_PointTrace and 4 or radius*0.5),12,88)
    local distances={math.floor(near),math.floor(near+12),32,48,64,80,96,112}
    local seen={}
    for _,dist in ipairs(distances) do
        if not seen[dist] and dist<=112 then
            seen[dist]=true
        local ahead=high+dir*dist
        local across=hull(high,ahead)
        if not across.Hit and not across.StartSolid then
            local land=hull(ahead,pos+dir*dist-Vector(0,0,math.min(24,maxDrop:GetFloat())))
            if land.Hit and not land.StartSolid and land.HitNormal.z>=0.65 and not isDoor(land.Entity) then
                local z=land.HitPos.z-pos.z
                local onTop=z>step+2
                local support=true
                if onTop then
                    -- Full-hull traces can catch the far edge of a narrow prop.
                    -- Confirm actual support under the centre at landing height.
                    local q=land.HitPos
                    local foot=util.TraceLine({start=q+Vector(0,0,5),endpos=q-Vector(0,0,5),
                        mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=f})
                    support=foot.Hit and not foot.StartSolid and foot.HitNormal.z>=0.65 and not isDoor(foot.Entity)
                end
                if support and z>=-math.min(24,maxDrop:GetFloat()) and z<=rise+1 and hopLandingReachable(p,pos,land.HitPos,front,dir,rise,onTop) then
                    local at=land.HitPos+Vector(0,0,2)
                    local room=hull(at,at)
                    if not blocked(room) then return land.HitPos,front.HitPos,onTop end
                end
            end
        end
        end
    end
    return nil,"no safe landing"
end
