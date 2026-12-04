-- V19: bounded per-bot and weak shared team exploration heat. No combat cost.
heatEnabled=CreateConVar("hs2_ai_nav_heat","1",FCVAR_ARCHIVE,"Exploration heat",0,1)
heatRadius=CreateConVar("hs2_ai_heat_radius","180",FCVAR_ARCHIVE,"Heat footprint radius",64,320)
heatHeight=CreateConVar("hs2_ai_heat_height","64",FCVAR_ARCHIVE,"Vertical exploration heat tolerance on connected visible NAV",24,96)
heatHalfLife=CreateConVar("hs2_ai_heat_halflife","100",FCVAR_ARCHIVE,"Heat half-life seconds",20,300)
local shared={}; local roundToken
local function cooled(entry,now)
    if not entry then return 0 end
    return entry.value*2^(-math.max(0,now-entry.at)/heatHalfLife:GetFloat())
end
local function warm(t,id,amount,now)
    t[id]={value=math.min(8,cooled(t[id],now)+amount),at=now}
end
function heatCombat(p,s,now)
    return IsValid(s.enemy) or (s.seenUntil or 0)>now or (s.alertUntil or 0)>now or chaseMomentum(s,now)
end
function heatValue(p,s,a,now)
    if not heatEnabled:GetBool() or not navValid(a) then return 0 end
    local id=a:GetID()
    return cooled(s.navHeat and s.navHeat[id],now)+0.30*cooled(shared[p:Team()] and shared[p:Team()][id],now)
end
function heatCost(p,s,a,now)
    if heatCombat(p,s,now) then return 0 end
    return heatValue(p,s,a,now)
end
function recordNavHeat(p,s,now)
    if roundToken~=HS2.RoundStartTime then roundToken=HS2.RoundStartTime; shared={} end
    if not heatEnabled:GetBool() or heatCombat(p,s,now) or not p:OnGround() or now<(s.heatAt or 0) then return end
    local pos=p:GetPos(); local radius=heatRadius:GetFloat(); local height=heatHeight:GetFloat()
    local a=s.currentArea
    if not navValid(a) then return end
    local closest=a:GetClosestPointOnArea(pos)
    if math.abs(closest.z-pos.z)>height or (closest-pos):Length2D()>64 then return end
    local start=pos+Vector(0,0,24)
    local traceFilter=filter(p)
    local function visible(q)
        if (q-pos):Length2D()<1 and math.abs(q.z-pos.z)<4 then return true end
        return not blocked(util.TraceLine({start=start,endpos=q+Vector(0,0,24),mask=MASK_PLAYERSOLID,collisiongroup=COLLISION_GROUP_PLAYER_MOVEMENT,filter=traceFilter}))
    end
    if not visible(closest) then return end
    s.heatAt=now+1.0
    s.heatSampleArea=a:GetID()
    s.navHeat=s.navHeat or {}; shared[p:Team()]=shared[p:Team()] or {}
    local teamHeat=shared[p:Team()]; local queue={a}; local seen={[a:GetID()]=true}; local i=1
    while i<=#queue and i<=24 do
        local n=queue[i]; i=i+1
        local q=n:GetClosestPointOnArea(pos); local dist=(q-pos):Length2D()
        -- The bot can occupy a zone marked blocked by a door on its edge.
        -- Connected slopes, steps and low props can warm at different heights.
        -- The line-of-sight test and actual NAV edges prevent heating through floors.
        if n==a or (math.abs(q.z-pos.z)<=height and dist<=radius and not n:IsBlocked() and visible(q)) then
            local falloff=math.Clamp(1-dist/radius,0,1)*math.Clamp(1-math.abs(q.z-pos.z)/(height*1.5),0,1)
            local amount=0.65+0.65*falloff
            warm(s.navHeat,n:GetID(),amount,now); warm(teamHeat,n:GetID(),amount*0.5,now)
            for _,b in ipairs(n:GetAdjacentAreas()) do
                if #queue<24 and navValid(b) and not seen[b:GetID()] and math.abs(navHeight(n,b))<=height then seen[b:GetID()]=true; queue[#queue+1]=b end
            end
        end
    end
    if now>=(s.heatCleanAt or 0) then
        s.heatCleanAt=now+30
        for _,t in ipairs({s.navHeat,teamHeat}) do for id,e in pairs(t) do if cooled(e,now)<0.08 then t[id]=nil end end end
    end
end
