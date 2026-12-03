-- The owner keeps receiving their model. Remote clients receive a visibility
-- notice before the server stops transmitting the player and attached entities.
if SERVER then
    if HalloweenKnifeShapePrivacyCleanup then HalloweenKnifeShapePrivacyCleanup()end
    AddCSLuaFile();util.AddNetworkString("HK.ShapePrivacy")
    local private={}
    local function restore(state)
        for ent,viewers in pairs(state.entities)do
            if IsValid(ent)then for viewer in pairs(viewers)do
                if IsValid(viewer)then ent:SetPreventTransmit(viewer,false)end
            end end
        end
    end
    local function notice(p,hidden,viewer)
        net.Start("HK.ShapePrivacy");net.WriteEntity(p);net.WriteBool(hidden)
        if viewer then net.Send(viewer)else net.Broadcast()end
    end
    local function sync(p,state)
        local entities={}
        local function collect(e)
            if not IsValid(e) or entities[e]then return end
            entities[e]=true
            for _,child in ipairs(e:GetChildren())do collect(child)end
        end
        collect(p)
        local w=p:GetActiveWeapon();if IsValid(w)then collect(w)end
        for viewer in pairs(state.viewers)do if not IsValid(viewer)then state.viewers[viewer]=nil end end
        for _,viewer in ipairs(player.GetAll())do
            if viewer~=p then
                if not state.viewers[viewer]then notice(p,true,viewer);state.viewers[viewer]=true end
                for ent in pairs(entities)do
                    state.entities[ent]=state.entities[ent] or {}
                    if not state.entities[ent][viewer]then
                        ent:SetPreventTransmit(viewer,true);state.entities[ent][viewer]=true
                    end
                end
            end
        end
        for ent,viewers in pairs(state.entities)do
            if not entities[ent]then
                if IsValid(ent)then for viewer in pairs(viewers)do if IsValid(viewer)then ent:SetPreventTransmit(viewer,false)end end end
                state.entities[ent]=nil
            end
        end
    end
    function HalloweenKnifeShapeSetPrivate(p,hidden)
        if not IsValid(p)then return end
        if hidden then
            private[p]=private[p] or {entities={},viewers={}}
            sync(p,private[p])
        elseif private[p]then
            restore(private[p]);private[p]=nil;notice(p,false)
        end
    end
    local nextUpdate=0
    hook.Add("Think","HalloweenKnife.ShapePrivacy",function()
        if CurTime()<nextUpdate then return end;nextUpdate=CurTime()+.25
        for _,p in ipairs(player.GetAll())do
            if p:Alive() and p:GetNW2Bool("HK.Shape",false) and not private[p]then HalloweenKnifeShapeSetPrivate(p,true)end
        end
        for p,state in pairs(private)do
            if not IsValid(p)then restore(state);private[p]=nil
            elseif not p:Alive() or not p:GetNW2Bool("HK.Shape",false)then HalloweenKnifeShapeSetPrivate(p,false)
            else sync(p,state)end
        end
    end)
    function HalloweenKnifeShapePrivacyCleanup()
        for p,state in pairs(private)do restore(state);if IsValid(p)then notice(p,false)end end
        private={}
    end
    hook.Add("ShutDown","HalloweenKnife.ShapePrivacyCleanup",HalloweenKnifeShapePrivacyCleanup)
    hook.Add("OnReloaded","HalloweenKnife.ShapePrivacyReload",HalloweenKnifeShapePrivacyCleanup)
else
    local hidden=setmetatable({}, {__mode="k"})
    net.Receive("HK.ShapePrivacy",function()
        local p=net.ReadEntity();local enabled=net.ReadBool()
        if IsValid(p) and p~=LocalPlayer()then hidden[p]=enabled or nil end
    end)
    hook.Add("PrePlayerDraw","HalloweenKnife.ShapePrivacy",function(p)
        if p~=LocalPlayer() and (hidden[p] or p:GetNW2Bool("HK.Shape",false))then return true end
    end)
end
