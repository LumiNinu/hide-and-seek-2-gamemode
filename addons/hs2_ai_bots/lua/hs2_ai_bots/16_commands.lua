-- HS2 AI Bots V13 | private module environment
function tell(p,msg)
    if IsValid(p) then p:PrintMessage(HUD_PRINTCONSOLE,"[HS2 AI] "..msg) else print("[HS2 AI] "..msg) end
end
function admin(p) return not IsValid(p) or p:IsAdmin() end
-- Explicit links for map I/O/relay doors which cannot be inferred. No map changes.
concommand.Add("hs2_ai_door_id",function(p)
    if not admin(p) or not IsValid(p) then return end
    local e=p:GetEyeTrace().Entity
    local use=p:GetUseEntity()
    if isButton(use) then e=use end
    if not IsValid(e) or not (isDoor(e) or isButton(e)) then tell(p,"Look at a map door or button from E range. Aim trace: "..(IsValid(e) and e:GetClass() or "none").." | use: "..(IsValid(use) and use:GetClass() or "none")); return end
    tell(p,e:GetClass().." | MapCreationID="..tostring(e:MapCreationID()).." | name="..e:GetName())
end)
concommand.Add("hs2_ai_door_link",function(p,_,args)
    if not admin(p) then return end
    local d,b=tonumber(args[1]),tonumber(args[2])
    if not d or not b or d<0 or b<0 or d%1~=0 or b%1~=0 then tell(p,"Usage: hs2_ai_door_link <door map ID> <button map ID>"); return end
    local door,button=ents.GetMapCreatedEntity(d),ents.GetMapCreatedEntity(b)
    if not isDoor(door) or not isButton(button) then tell(p,"Invalid map door/button IDs."); return end
    doorLinks[d]=doorLinks[d] or {}; doorLinks[d][b]=true
    saveDoorLinks(); tell(p,"Saved for this map: "..d.." -> "..b)
end)
concommand.Add("hs2_ai_door_unlink",function(p,_,args)
    if not admin(p) then return end
    local d,b=tonumber(args[1]),tonumber(args[2])
    if d and b and doorLinks[d] then doorLinks[d][b]=nil; saveDoorLinks(); tell(p,"Link removed.") end
end)
function lobby(p)
    if not ready() or HS2.GetState()~=HS2.State.WAITING then tell(p,"Available only in the HS2 lobby."); return false end
    return true
end
concommand.Add("hs2_ai_add",function(p,_,args)
    if not admin(p) or not lobby(p) then return end
    if not enabled:GetBool() then tell(p,"Set hs2_ai_enabled 1 first."); return end
    if game.SinglePlayer() then tell(p,"Start a multiplayer game; singleplayer has no bot slots."); return end
    local count=math.Clamp(math.floor(tonumber(args[1]) or 1),1,maxBots)
    local existing,names=0,{}
    for _,other in ipairs(player.GetAll()) do
        names[other:Nick()]=true
        if owned(other) then existing=existing+1 end
    end
    count=math.min(count,maxBots-existing,game.MaxPlayers()-player.GetCount())
    local added=0
    for i=1,maxBots do
        if added>=count then break end
        local name=string.format("HS2 AI %02d",i)
        if not names[name] then
            local bot=player.CreateNextBot(name)
            if not IsValid(bot) then break end
            bot.HS2_StandaloneAI=true; names[name]=true; added=added+1
            if HS2.GetProfile and HS2_CHARACTERS then prepareClasses(bot) end
        end
    end
    tell(p,"Added "..added.." bot(s). They join the normal round selection.")
    if #navmesh.GetAllNavAreas()==0 then tell(p,"No NAV mesh: only local movement. Generate NAV outside live rounds.") end
end)
concommand.Add("hs2_ai_remove",function(p,_,args)
    if not admin(p) or not lobby(p) then return end
    local count=math.Clamp(math.floor(tonumber(args[1]) or 1),1,maxBots)
    local removed=0
    for _,bot in ipairs(player.GetBots()) do
        if owned(bot) and removed<count then reset(bot); bot:Kick("HS2 AI removed"); removed=removed+1 end
    end
    tell(p,"Removed "..removed.." bot(s).")
end)
concommand.Add("hs2_ai_clear",function(p)
    if not admin(p) or not lobby(p) then return end
    for _,bot in ipairs(player.GetBots()) do if owned(bot) then reset(bot); bot:Kick("HS2 AI removed") end end
    tell(p,"Removed all standalone HS2 AI bots.")
end)
concommand.Add("hs2_ai_status",function(p)
    if not admin(p) then return end
    local n=0
    for _,bot in ipairs(player.GetBots()) do if owned(bot) then n=n+1 end end
    tell(p,string.format("enabled=%s bots=%d/%d nav_areas=%d tasks=%s", tostring(enabled:GetBool()),n,maxBots,#navmesh.GetAllNavAreas(),tostring(tasks:GetBool())))
end)

function findBot(arg)
    if not arg then return nil end
    local n=tonumber(arg)
    local name=n and string.format("HS2 AI %02d",math.floor(n)) or arg
    for _,bot in ipairs(player.GetBots()) do if owned(bot) and bot:Nick()==name then return bot end end
    for _,bot in ipairs(player.GetBots()) do if owned(bot) and tostring(bot:UserID())==arg then return bot end end
end
concommand.Add("hs2_ai_class",function(p,_,args)
    if not admin(p) or not lobby(p) then return end
    local bot=findBot(args[1]); local role=args[2]; local id=args[3]
    if not owned(bot) or (role~="killer" and role~="survivor") or not id then tell(p,"Usage: hs2_ai_class <bot number/name> <killer|survivor> <class ID|random>"); return end
    bot.HS2_AIClassFixed=bot.HS2_AIClassFixed or {}
    if id=="random" then bot.HS2_AIClassFixed[role]=nil; prepareClasses(bot); return end
    if not equipBot(bot,role,id) then tell(p,"Unknown, unavailable, banned or wrong-role class."); return end
    bot.HS2_AIClassFixed[role]=id
    if HS2.SaveProfile then HS2.SaveProfile(bot) end
    if HS2.SyncNW then HS2.SyncNW(bot) end
    tell(p,bot:Nick().." will use "..id.." as "..role)
end)
concommand.Add("hs2_ai_killer",function(p,_,args)
    if not admin(p) or not lobby(p) then return end
    local bot=findBot(args[1])
    if not owned(bot) then tell(p,"Usage: hs2_ai_killer <bot number/name>"); return end
    HS2.ForcedKiller=bot
    tell(p,bot:Nick().." is the forced killer for the next round.")
end)
concommand.Add("hs2_ai_classes",function(p)
    if not admin(p) then return end
    for _,role in ipairs({"survivor","killer"}) do tell(p,role..": "..table.concat(classChoices(role),", ")) end
    for _,bot in ipairs(player.GetBots()) do
        if owned(bot) and HS2.GetProfile then
            local prof=HS2.GetProfile(bot)
            tell(p,bot:Nick().." (UserID "..bot:UserID().."): "..tostring(prof.equipped.survivor).." / "..tostring(prof.equipped.killer))
        end
    end
end)

concommand.Add("hs2_ai_personality",function(p,_,args)
    if not admin(p) or not lobby(p) then return end
    local bot=findBot(args[1]); local style=args[2]
    if not owned(bot) or not style or (style~="auto" and not traits[style]) then
        tell(p,"Usage: hs2_ai_personality <bot number/name> <team|solo|support|sneaky|scout|auto>"); return
    end
    if style=="auto" then bot.HS2_AIPersonality=nil else bot.HS2_AIPersonality=style end
    reset(bot); tell(p,bot:Nick()..": "..personality(bot))
end)
concommand.Add("hs2_ai_personalities",function(p)
    if not admin(p) then return end
    for _,bot in ipairs(player.GetBots()) do
        if owned(bot) then
            local s=states[bot] or {}
            local action=s.attack and "attack" or (s.enemy and IsValid(s.enemy) and "chase/flee") or (s.ritualGoal and "ritual search") or ((s.hideUntil or 0)>CurTime() and "hide") or (s.task and "task") or (s.goal and "move") or "idle"
            tell(p,string.format("%s: %s / %s / stamina %.0f%%",bot:Nick(),personality(bot),action,staminaFraction(bot)*100))
        end
    end
end)

concommand.Add("hs2_ai_debug",function(p)
    if not admin(p) then return end
    for _,bot in ipairs(player.GetBots()) do
        if owned(bot) then
            local s=states[bot] or {}
            local a=standingNavArea(bot:GetPos()) or nearest(bot:GetPos())
            local v=bot:GetVelocity():Length2D()
            local pill=HS2.GetPillEnt and HS2.GetPillEnt(bot)
            if IsValid(pill) then v=pill:GetVelocity():Length2D() end
            local action=s.unstuck and "unstuck walk" or s.drop and "drop" or s.hop and "jump" or (s.doorAim and "door") or (s.resting and "rest") or (s.stop and "blocked") or (s.duck and "duck") or (s.recover and "recover") or (s.sprint and "sprint") or "walk/idle"
            tell(p,string.format("%s: %s | stamina %.1f%% | speed %.1f u/s | ground %s | Shift %s | Ctrl %s | NAV %s | waypoint %s",bot:Nick(),action,staminaFraction(bot)*100,v,tostring(bot:OnGround()),tostring(bot:KeyDown(IN_SPEED)),tostring(bot:KeyDown(IN_DUCK)),navValid(a) and tostring(a:GetID()) or "none",tostring(s.way)))
            local mn,mx=bot:GetHull(); local dm,dx=bot:GetHullDuck()
            tell(p,"  perception: "..tostring(s.perception or "memory/none").." | hull: "..tostring(mn).." / "..tostring(mx).." | duck: "..tostring(dm).." / "..tostring(dx).." | door: "..(IsValid(s.door) and s.door:GetClass() or "none"))
            tell(p,"  enemy: "..(IsValid(s.enemy) and s.enemy:Nick() or "none").." | goal: "..tostring(s.goal).." | memory until: "..string.format("%.1fs",math.max(0,(s.seenUntil or 0)-CurTime())).." | path: "..tostring(s.pathIndex or 0).."/"..tostring(s.path and #s.path or 0))
            local now=CurTime()
            local goalArea=s.goal and (standingNavArea(s.goal) or nearest(s.goal))
            local heatStatus=not heatEnabled:GetBool() and "disabled" or heatCombat(bot,s,now) and "paused (combat)" or "exploration"
            tell(p,string.format("  NAV heat: %s | here %.2f | goal %.2f | last sample NAV %s",
                heatStatus,heatValue(bot,s,a,now),heatValue(bot,s,goalArea,now),tostring(s.heatSampleArea or "none")))
            if s.doorPlan then tell(p,"  door phase: "..tostring(s.doorPhase).." | target: "..(IsValid(s.useTarget) and s.useTarget:GetClass() or "none").." | ram: "..tostring(s.doorRam).." | elapsed: "..string.format("%.1f",CurTime()-s.doorPlan.started)) end
            if s.doorDetail or s.jumpDetail then tell(p,"  door detail: "..tostring(s.doorDetail).." | jump detail: "..tostring(s.jumpDetail)) end
            if s.doorPlan and s.doorPlan.openPlan then local o=s.doorPlan.openPlan; tell(p,"  open bypass: "..o.index.."/"..#o.points.." | exit: "..tostring(o.goal)) end
            tell(p,"  waypoint radius: "..waypointRadius:GetFloat().." | roam run: "..string.format("%.1fs",math.max(0,(s.roamRunUntil or 0)-CurTime())))
            if s.lastUnstuck then tell(p,"  unstuck: "..s.lastUnstuck.." | cooldown: "..string.format("%.1fs",math.max(0,(s.nextUnstuckTeleport or 0)-CurTime()))) end
            if s.revealStatus then tell(p,"  reveal: "..s.revealStatus) end
            if s.escapeInfo then tell(p,"  "..s.escapeInfo) end
            if s.lastSkill then tell(p,string.format("  ability: %s | %s | %.1fs ago",s.lastSkill,s.lastSkillStatus or "?",CurTime()-(s.lastSkillAt or 0))) end
        end
    end
end)

concommand.Add("hs2_ai_perf",function(p)
    if IsValid(p) and not p:IsAdmin() then return end
    local perf=aiPerf or {avg=0,peak=0,decisions=0}
    tell(p,string.format("AI timer avg %.2f ms | peak %.2f ms | last decisions %d | interval %.2f s | soft budget %.1f ms",perf.avg,perf.peak,perf.decisions or 0,aiThinkInterval:GetFloat(),aiThinkBudget:GetFloat()))
    local since=perf.inputSince or SysTime(); local span=math.max(0.001,SysTime()-since)
    tell(p,string.format("StartCommand (all bots): %.2f ms per second (%.2f ms per tick)",(perf.inputAcc or 0)*1000/span,(perf.inputAcc or 0)*1000/span*engine.TickInterval()))
    perf.inputAcc=0; perf.inputSince=SysTime(); perf.peak=0
end)
