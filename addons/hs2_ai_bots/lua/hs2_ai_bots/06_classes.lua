-- HS2 AI Bots V13 | private module environment
function classAvailable(id,char)
    if not char or (HS2.IsCharBanned and HS2.IsCharBanned(id)) then return false end
    if char.role=="killer" and char.pill and not char.noPill then
        return pk_pills and isfunction(pk_pills.getPillTable) and pk_pills.getPillTable(char.pill)~=nil
    end
    return true
end
function classChoices(role)
    local list={}
    for id,char in pairs(HS2_CHARACTERS or {}) do
        if char.role==role and classAvailable(id,char) then
            list[#list+1]=id
        end
    end
    table.sort(list)
    return list
end
function equipBot(p,role,id)
    if not owned(p) or not HS2.GetProfile then return false end
    local char=HS2_CHARACTERS and HS2_CHARACTERS[id]
    if not char or char.role~=role or not classAvailable(id,char) then return false end
    local profile=HS2.GetProfile(p)
    if not profile or not profile.equipped or not profile.owned then return false end
    profile.owned[id]=true -- AI-only loadout, no player economy changes
    profile.equipped[role]=id
    return true
end
function prepareClasses(p)
    if not owned(p) then return end
    p.HS2_AIClassFixed=p.HS2_AIClassFixed or {}
    for _,role in ipairs({"survivor","killer"}) do
        local fixed=p.HS2_AIClassFixed[role]
        if not fixed or not equipBot(p,role,fixed) then
            if rotate:GetBool() then
                local list=classChoices(role)
                local profile=HS2.GetProfile(p)
                if #list>1 then
                    for i=#list,1,-1 do if list[i]==profile.equipped[role] then table.remove(list,i) end end
                end
                if #list>0 then equipBot(p,role,list[math.random(#list)]) end
            end
        end
    end
    if HS2.SaveProfile then HS2.SaveProfile(p) end
    if HS2.SyncNW then HS2.SyncNW(p) end
    p.HS2_AIClassPrepared=true
end
