-- Engine NPC visibility and damage protection, scoped to an active Shape session.
local protected=setmetatable({}, {__mode="k"})
local npcs=setmetatable({}, {__mode="k"})
local function register(e)
    if IsValid(e) and e:IsNPC() then npcs[e]=true end
end
for _,e in ipairs(ents.GetAll())do register(e)end
hook.Add("OnEntityCreated","HalloweenKnife.ShapeNPCRegister",function(e)
    timer.Simple(0,function()register(e)end)
end)
local function forget(npc,p)
    if not IsValid(npc) or not IsValid(p)then return end
    npc:ClearEnemyMemory(p)
    if npc:GetEnemy()==p then npc:SetEnemy(NULL);npc:ClearSchedule()end
    if npc:GetTarget()==p then npc:SetTarget(npc)end
end
function HalloweenKnifeShapeProtect(p)
    if not IsValid(p) or protected[p]~=nil then return end
    protected[p]=p:IsFlagSet(FL_NOTARGET)
    p:SetNoTarget(true)
    if HalloweenKnifeShapeSetPrivate then HalloweenKnifeShapeSetPrivate(p,true)end
    for npc in pairs(npcs)do if IsValid(npc)then forget(npc,p)end end
end
function HalloweenKnifeShapeUnprotect(p)
    if HalloweenKnifeShapeSetPrivate then HalloweenKnifeShapeSetPrivate(p,false)end
    local prior=protected[p]
    if prior==nil then return end
    protected[p]=nil
    if IsValid(p)then p:SetNoTarget(prior)end
end
local downed=setmetatable({}, {__mode="k"})
local function isDown(p)
    local reaction=p:GetNW2Int("HK.MyersReaction",0)
    return reaction>=2 and reaction<=4
end
local function downProtect(p)
    if downed[p]~=nil then return end
    downed[p]=p:IsFlagSet(FL_NOTARGET);p:SetNoTarget(true)
    for npc in pairs(npcs)do if IsValid(npc)then forget(npc,p)end end
end
local function downRestore(p)
    local prior=downed[p];if prior==nil then return end
    downed[p]=nil
    if IsValid(p) and protected[p]==nil then p:SetNoTarget(prior)end
end
hook.Add("Think","HalloweenKnife.DownedNPCProtection",function()
    for _,p in ipairs(player.GetAll())do
        if p:Alive() and isDown(p)then downProtect(p)else downRestore(p)end
    end
end)
for _,event in ipairs({"PlayerDeath","PlayerSpawn","PlayerDisconnected","HalloweenKnifeStopped"})do
    hook.Add(event,"HalloweenKnife.DownedProtectionCleanup",downRestore)
end
local nextCheck=0
hook.Add("Think","HalloweenKnife.ShapeNPCForget",function()
    if (next(protected)==nil and next(downed)==nil) or CurTime()<nextCheck then return end
    nextCheck=CurTime()+.25
    for p in pairs(protected)do
        if not IsValid(p) or not p:GetNW2Bool("HK.Shape",false)then HalloweenKnifeShapeUnprotect(p)end
    end
    for npc in pairs(npcs)do
        if not IsValid(npc)then npcs[npc]=nil
        else
            local enemy=npc:GetEnemy()
            if protected[enemy]~=nil or downed[enemy]~=nil then forget(npc,enemy)end
            local target=npc:GetTarget()
            if protected[target]~=nil or downed[target]~=nil then forget(npc,target)end
        end
    end
end)
hook.Add("EntityTakeDamage","HalloweenKnife.ShapeInvulnerable",function(p,damage)
    if IsValid(p) and p:IsPlayer() and p:GetNW2Bool("HK.Shape",false)then
        damage:SetDamage(0);damage:SetDamageForce(vector_origin)
        return true
    end
end)
hook.Add("PlayerShouldTakeDamage","HalloweenKnife.ShapePlayerDamage",function(p)
    if p:GetNW2Bool("HK.Shape",false)then return false end
end)
for _,event in ipairs({"PlayerDeath","PlayerSpawn","PlayerDisconnected","HalloweenKnifeStopped"})do
    hook.Add(event,"HalloweenKnife.ShapeProtectionCleanup",HalloweenKnifeShapeUnprotect)
end
