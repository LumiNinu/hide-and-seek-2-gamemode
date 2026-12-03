util.AddNetworkString("HK.QTEInput")
HalloweenKnifeQTE=HalloweenKnifeQTE or {}
local Q=HalloweenKnifeQTE
local serial=0
local function cue(p,name)if IsValid(p) and p:IsPlayer() and HalloweenKnifeHunt and HalloweenKnifeHunt.Feedback then HalloweenKnifeHunt.Feedback(p,name)end end
local function clearAttempt(s)
    s.qte=nil
    s.p:SetNW2String("HK.QTESequence","");s.p:SetNW2Int("HK.QTEStep",0)
    s.p:SetNW2Float("HK.QTEUntil",0);s.p:SetNW2Int("HK.ExecutionChoice",0)
end
function Q.Clear(p)
    if not IsValid(p)then return end
    p:SetNW2String("HK.QTESequence","");p:SetNW2Int("HK.QTEStep",0)
    p:SetNW2Float("HK.QTEUntil",0);p:SetNW2Int("HK.QTEToken",0)
    p:SetNW2Float("HK.Struggle",0);p:SetNW2Int("HK.StruggleLastKey",0)
    p:SetNW2Bool("HK.ExecutionMenu",false);p:SetNW2Int("HK.ExecutionChoice",0)
    for i=1,4 do p:SetNW2String("HK.ExecutionRow"..i,"")end
end
function Q.BeginHold(s)
    serial=serial%65535+1
    s.token=serial;s.struggle=0;s.nextStruggle=CurTime()+.15
    s.stalk=HalloweenKnifeHunt and HalloweenKnifeHunt.StalkTier(s.p,s.v) or 0
    s.grabDeadline=CurTime()+22
    s.menuHeld=false;s.qte=nil;s.inputAt=0
    for _,p in ipairs({s.p,s.v})do Q.Clear(p);p:SetNW2Int("HK.QTEToken",serial)end
    -- Unique starting digits choose a row without an extra category-selection screen.
    -- Generate once per grab: reopening the menu cannot reroll an easier sequence.
    local starts={1,2,3,4}
    for i=4,2,-1 do local j=math.random(i);starts[i],starts[j]=starts[j],starts[i]end
    s.sequences={}
    for choice=1,4 do
        local digits={starts[choice]}
        for i=2,(choice==3 and 5 or 4)do
            local digit=math.random(1,4)
            if digit==digits[i-1]then digit=digit%4+1 end
            digits[i]=digit
        end
        s.sequences[choice]=table.concat(digits)
        s.p:SetNW2String("HK.ExecutionRow"..choice,s.sequences[choice])
    end
end
function Q.SetMenu(s,held)
    held=held and s.phase==1 and IsValid(s.p) and IsValid(s.v) and s.p:Alive()
    if s.menuHeld==held then return end
    s.menuHeld=held
    s.p:SetNW2Bool("HK.ExecutionMenu",held)
    if not held then clearAttempt(s)end
end
function Q.Start(s,choice)
    if CurTime()<(s.stabUntil or 0)then return false end
    if s.qte or not s.menuHeld or s.phase~=1 or not s.sequences or not s.sequences[choice]
        or CurTime()-(s.started or 0)<.35 or CurTime()>s.grabDeadline then return false end
    if HalloweenKnifeHunt and not HalloweenKnifeHunt.FinisherAllowed(s.p,s.v,choice)then return false end
    s.qte={sequence=s.sequences[choice],step=1,ending=CurTime()+5,choice=choice}
    s.p:SetNW2String("HK.QTESequence",s.qte.sequence);s.p:SetNW2Int("HK.QTEStep",1)
    s.p:SetNW2Float("HK.QTEUntil",s.qte.ending)
    s.p:SetNW2Int("HK.ExecutionChoice",choice)
    cue(s.p,"qte_start")
    return true
end
function Q.Escape(s)
    cue(s.p,"qte_fail")
    if IsValid(s.v)then s.v:SetNW2Float("HK.GrabImmuneUntil",CurTime()+2)end
    HalloweenKnifeRelease(s.w)
    if IsValid(s.w)then s.w.HKNextGrab=CurTime()+1.25 end
end
function Q.Update(s)
    if s.phase~=1 then return true end
    local now=CurTime()
    if s.qte and now>s.qte.ending or now>s.grabDeadline then Q.Escape(s);return false end
    if s.v:IsNPC() and now>=s.nextStruggle then
        s.nextStruggle=now+.2
        s.struggle=s.struggle+math.max(.005,.018-.002*s.stalk)
    end
    if s.struggle>=1 then Q.Escape(s);return false end
    s.v:SetNW2Float("HK.Struggle",s.struggle)
    return true
end
function Q.Input(p,token,key)
    local w=p:GetNW2Entity("HK.ActionWeapon");local s=IsValid(w) and w.HKGrab
    if not s or s.phase~=1 or token~=s.token or not IsValid(s.p) or not IsValid(s.v)then return false end
    local now=CurTime()
    if now>s.grabDeadline or (s.qte and now>s.qte.ending)then Q.Escape(s);return false end
    if p==s.v then
        if (key~=5 and key~=6) or key==s.lastStruggleKey or now<s.nextStruggle then return false end
        s.nextStruggle=now+.035;s.lastStruggleKey=key
        s.struggle=s.struggle+math.max(.05,.14-.017*s.stalk)*.5
        s.v:SetNW2Float("HK.Struggle",s.struggle)
        s.v:SetNW2Int("HK.StruggleLastKey",key)
        if s.struggle>=1 then Q.Escape(s)end
        return true
    end
    if p~=s.p or not s.menuHeld or key<1 or key>4 or now<(s.inputAt or 0)
        or now-(s.started or 0)<.35 or not s.p:Alive() or s.v:Health()<=0 then return false end
    s.inputAt=now+.025
    if not s.qte then
        for choice,sequence in ipairs(s.sequences or {})do
            if tonumber(sequence:sub(1,1))==key then
                if not Q.Start(s,choice)then cue(p,"qte_miss");return false end
                break
            end
        end
        if not s.qte then cue(p,"qte_miss");return false end
    end
    local q=s.qte
    if HalloweenKnifeHunt and not HalloweenKnifeHunt.FinisherAllowed(p,s.v,q.choice)then
        clearAttempt(s);cue(p,"qte_miss");return false
    end
    if tonumber(string.sub(q.sequence,q.step,q.step))~=key then
        s.struggle=math.min(1,s.struggle+.22);clearAttempt(s)
        cue(p,"qte_miss")
        if s.struggle>=1 then Q.Escape(s)end
        return false
    end
    q.step=q.step+1;p:SetNW2Int("HK.QTEStep",q.step)
    if q.step>#q.sequence then
        clearAttempt(s)
        cue(p,"qte_success")
        Q.SetMenu(s,false)
        return HalloweenKnifeChoose(p,q.choice,true)
    end
    cue(p,"qte_good")
    return true
end
net.Receive("HK.QTEInput",function(_,p)
    if (p.HKQTEPacketAt or 0)>CurTime()then return end
    p.HKQTEPacketAt=CurTime()+.015
    local token=net.ReadUInt(16);local key=net.ReadUInt(3)
    Q.Input(p,token,key)
end)
