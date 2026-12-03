local setting=CreateClientConVar("halloween_knife_shape_key",tostring(KEY_Q),true,false,"Shape enter/exit binding")
function HalloweenKnifeShapeKeyCode()return math.Clamp(setting:GetInt(),1,255)end
function HalloweenKnifeShapeKeyName()return string.upper(input.GetKeyName(HalloweenKnifeShapeKeyCode()) or "?")end
function HalloweenKnifeShapeKeyDown()
    local key=HalloweenKnifeShapeKeyCode()
    if key>=MOUSE_FIRST and key<=MOUSE_LAST then return input.IsMouseDown(key)end
    return input.IsKeyDown(key)
end

hook.Add("AdjustMouseSensitivity","HalloweenKnife.StalkSensitivity",function()
    local p=LocalPlayer();local w=IsValid(p) and p:GetActiveWeapon()
    if IsValid(w) and w:GetClass()=="weapon_halloween_knife" and p:GetNW2Bool("HK.Sense",false)then return .70 end
end)
