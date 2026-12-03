hook.Add("PlayerTick", "FootstepSoundForMiss_CirclesModOnly", function(ply, mv)
    if not ply:Alive() then return end
    if not ply:IsOnGround() then return end
    if CLIENT then return end

    local pillEnt = pk_pills and pk_pills.getMappedEnt and pk_pills.getMappedEnt(ply)
    if not IsValid(pillEnt) then return end

    local pillForm = pillEnt.formTable
    if not pillForm or pillForm.name ~= "pill_MissCircleMod" then return end

    local speed = mv:GetVelocity():Length2D()
    local curTime = CurTime()

    if speed > 50 and speed <= 500 and not pillEnt:GetNWBool("Enraged") then
        if not ply.NextWalkFootstep or curTime >= ply.NextWalkFootstep then
            ply:EmitSound("circleStep", 75, 100)
            ply.NextWalkFootstep = curTime + 0.6500
        end
    elseif speed > 500 and speed < 600 and not pillEnt:GetNWBool("Enraged") then
        if not ply.NextRunFootstep or curTime >= ply.NextRunFootstep then
            ply:EmitSound("circleStep", 75, 100)
            ply.NextRunFootstep = curTime + 0.3100
        end
    elseif speed > 500 and speed < 800 and pillEnt:GetNWBool("Enraged") then
        if not ply.NextRunFootstep or curTime >= ply.NextRunFootstep then
            ply:EmitSound("circleStepEnraged", 75, 100)
            ply.NextRunFootstep = curTime + 0.1700
        end
    elseif speed > 50 and speed <= 500 and pillEnt:GetNWBool("Enraged") then
        if not ply.NextRunFootstep or curTime >= ply.NextRunFootstep then
            ply:EmitSound("circleStepEnraged", 75, 100)
            ply.NextRunFootstep = curTime + 0.4700
        end
    end
end)

