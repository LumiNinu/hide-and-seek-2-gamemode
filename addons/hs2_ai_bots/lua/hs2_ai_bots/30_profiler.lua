-- V21: opt-in profiler for this addon only. Wraps the module's own functions
-- and counts its traces; nothing outside the addon is touched.
local env=getfenv(1)
local prof={on=false,orig={},stats={},stack={},started=0,hull=0,line=0}
local function finish(name,t0,...)
    local dt=SysTime()-t0
    local stack=prof.stack
    local child=stack[#stack] or 0; stack[#stack]=nil
    local st=prof.stats[name]
    if not st then st={n=0,incl=0,self=0}; prof.stats[name]=st end
    st.n=st.n+1; st.incl=st.incl+dt; st.self=st.self+math.max(0,dt-child)
    if #stack>0 then stack[#stack]=stack[#stack]+dt end
    return ...
end
local function wrap(name,fn)
    return function(...)
        local stack=prof.stack
        if #stack>200 then prof.stack={}; stack=prof.stack end
        stack[#stack+1]=0
        local t0=SysTime()
        return finish(name,t0,fn(...))
    end
end
local skip={profStart=true,profStop=true,profReport=true,tell=true,admin=true}
function profStart()
    if prof.on then return end
    prof.on=true; prof.stats={}; prof.stack={}; prof.started=SysTime(); prof.hull=0; prof.line=0; prof.orig={}
    local names={}
    for k,v in pairs(env) do if type(v)=="function" and not skip[k] then names[#names+1]=k end end
    for _,k in ipairs(names) do prof.orig[k]=env[k]; env[k]=wrap(k,env[k]) end
    local real=_G.util
    env.util=setmetatable({
        TraceHull=function(t) prof.hull=prof.hull+1; return real.TraceHull(t) end,
        TraceLine=function(t) prof.line=prof.line+1; return real.TraceLine(t) end,
    },{__index=real})
end
function profStop()
    if not prof.on then return end
    for k,v in pairs(prof.orig) do env[k]=v end
    prof.orig={}; env.util=nil; prof.on=false; prof.stopped=SysTime()
end
function profReport(p)
    local span=math.max(0.001,(prof.on and SysTime() or (prof.stopped or SysTime()))-prof.started)
    local list={}
    for name,st in pairs(prof.stats) do list[#list+1]={name=name,st=st} end
    table.sort(list,function(a,b) return a.st.self>b.st.self end)
    tell(p,string.format("profile %.1f s | traces/s: hull %.0f, line %.0f | bots %d",span,prof.hull/span,prof.line/span,#player.GetBots()))
    tell(p,"function                 self ms/s  incl ms/s  calls/s")
    for i=1,math.min(15,#list) do
        local v=list[i]
        tell(p,string.format("%-24s %9.2f  %9.2f  %7.0f",v.name,v.st.self*1000/span,v.st.incl*1000/span,v.st.n/span))
    end
    if #list==0 then tell(p,"no data: start with hs2_ai_prof 1 during an active round") end
end
concommand.Add("hs2_ai_prof",function(p,_,args)
    if not admin(p) then return end
    local a=args[1]
    if a=="1" then profStart(); tell(p,"profiler ON. Play 15-30 s, then: hs2_ai_prof 0")
    elseif a=="0" then profStop(); profReport(p)
    else profReport(p) end
end)
