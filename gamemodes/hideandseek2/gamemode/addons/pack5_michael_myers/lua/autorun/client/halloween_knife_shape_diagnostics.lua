concommand.Add("halloween_knife_shape_check",function()
    print("[Halloween Knife] Shape dependency check (client)")
    local missing=0
    for _,ext in ipairs({"mdl","vvd","dx90.vtx"})do
        local path="models/player/halloween_shape/shape_ghost."..ext
        local ok=file.Exists(path,"GAME")
        print((ok and "OK: " or "MISSING: ")..path);if not ok then missing=missing+1 end
    end
    for _,name in ipairs({"MI_Myers_1978_Suit","MI_Myers_1978_Mask","MI_Myers_1978_Hair","MI_Myers_1978_Boots","eye_glow"})do
        local path="models/halloween_shape/"..name;local mat=Material(path)
        local texture=mat:GetTexture("$basetexture")
        local ok=not mat:IsError() and texture and not texture:IsError()
        print((ok and "OK: " or "MISSING/ERROR: ")..path);if not ok then missing=missing+1 end
    end
    local p=LocalPlayer()
    if IsValid(p)then
        print("Current model: "..p:GetModel().." / Shape: "..tostring(p:GetNW2Bool("HK.Shape",false)))
        print("Material override: "..p:GetMaterial())
        for i=0,#p:GetMaterials()-1 do
            local override=p:GetSubMaterial(i)
            if override~=""then print("Submaterial "..i..": "..override)end
        end
    end
    print(missing==0 and "Core assets present. If blue artifacts persist, check duplicate SWEP/Shape addons and share client/server Lua errors."
        or "Install/update the Shape Ghost dependency on the server and every client, then reconnect. Do not keep old and test copies enabled together.")
end)
