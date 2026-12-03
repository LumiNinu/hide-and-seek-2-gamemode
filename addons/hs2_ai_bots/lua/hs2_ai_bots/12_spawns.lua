-- HS2 AI Bots V13 | private module environment
pendingSpawns=setmetatable({}, {__mode="k"})
function repairSpawn(p)
    if not fixSpawns:GetBool() then return end
    local pill=HS2.GetPillEnt and HS2.GetPillEnt(p)
    if IsValid(pill) and pill.formTable and pill.formTable.type=="phys" then return end
    local mins,maxs=p:GetHull()
    local function room(pos)
        return not blocked(util.TraceHull({start=pos+Vector(0,0,1),endpos=pos+Vector(0,0,1),mins=mins,maxs=maxs,mask=MASK_PLAYERSOLID,filter=filter(p)}))
    end
    local pos=p:GetPos()
    if room(pos) then return end
    local role=p:Team()==TEAM_HS_KILLER and "killer" or "survivor"
    local list=HS2.Spawns and HS2.Spawns[role] or {}
    local best,dist,ang
    for _,sp in ipairs(list) do
        local point=sp.pos+Vector(0,0,5)
        local floor=util.TraceLine({start=point+Vector(0,0,6),endpos=point-Vector(0,0,32),mask=MASK_PLAYERSOLID,filter=filter(p)})
        local free=room(point) and floor.Hit and not floor.StartSolid and floor.HitNormal.z>0.6
        if free then
            for _,other in ipairs(player.GetAll()) do
                if other~=p and other:Alive() and other:GetPos():DistToSqr(point)<64*64 then free=false; break end
            end
        end
        local d=point:DistToSqr(pos)
        if free and (not dist or d<dist) then best,dist,ang=point,d,sp.ang end
    end
    if best then
        p:SetPos(best)
        if ang then p:SetEyeAngles(Angle(0,ang.y,0)) end
        print("[HS2 AI] repaired blocked custom spawn: "..p:Nick())
    else
        print("[HS2 AI] no clear custom "..role.." spawn for "..p:Nick().."; check spawn editor")
    end
end
