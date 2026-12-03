if CLIENT then
    hook.Add("Think", "GlobalPillEnrageLight", function()
        for _, ent in ipairs(ents.FindByClass("pill_ent_costume")) do
            if not IsValid(ent) then continue end
            if not ent:GetNWBool("Enraged") or not ent:GetNWBool("EnragedLight") then continue end

            local dlight = DynamicLight(ent:EntIndex())
            if dlight then
                dlight.pos = ent:GetPos() + Vector(0,0,50)
                dlight.r = 255
                dlight.g = 0
                dlight.b = 0
                dlight.brightness = 6.5
                dlight.Size = 700
                dlight.Decay = 2500
                dlight.DieTime = CurTime() + 0.1
            end
        end
    end)
end