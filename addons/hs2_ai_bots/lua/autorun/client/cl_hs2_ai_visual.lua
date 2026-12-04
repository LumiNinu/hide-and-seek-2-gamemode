-- V16 administrator visual debugging; read-only rendering, disabled by default.
if engine.ActiveGamemode()~="hideandseek2" then return end
local rows,expires={},0
local vertices={}
local circleSides=16
for i=0,circleSides-1 do
    local angle=i*2*math.pi/circleSides
    vertices[i+1]=Vector(math.cos(angle),math.sin(angle),0)
end

local function circlePoints(radius)
    if radius<=0 then return end
    local points={}
    for i,vector in ipairs(vertices) do points[i]=vector*radius end
    return points
end
local function readPoint() if net.ReadBool() then return net.ReadVector() end end
net.Receive("HS2_AI_VisualV25",function()
    local out={}
    for i=1,net.ReadUInt(4) do
        local r={}
        r.ent=net.ReadEntity(); r.pos=net.ReadVector(); r.name=net.ReadString()
        r.action=net.ReadString(); r.style=net.ReadString(); r.stamina=net.ReadUInt(7); r.speed=net.ReadUInt(12)
        r.nav=net.ReadString(); r.perception=net.ReadString(); r.door=net.ReadString(); r.reset=net.ReadString()
        r.idle=net.ReadUInt(8); r.sector=net.ReadUInt(8); r.radius=net.ReadFloat(); r.heatRadius=net.ReadFloat(); r.bodyRadius=net.ReadFloat(); r.heatHeight=net.ReadFloat()
        r.bodyBottom=net.ReadFloat(); r.bodyTop=net.ReadFloat()
        r.goal=readPoint(); r.way=readPoint(); r.seen=readPoint()
        r.path={}; for j=1,net.ReadUInt(4) do r.path[j]=net.ReadVector() end
        r.bypass={}; for j=1,net.ReadUInt(2) do r.bypass[j]=net.ReadVector() end
        if net.ReadBool() then
            r.scanOrigin=net.ReadVector(); r.scanRadius=net.ReadUInt(8); r.scan={}
            for j=1,12 do r.scan[j]=net.ReadUInt(4)/15 end
        end
        r.circle=circlePoints(r.radius); r.heatCircle=circlePoints(r.heatRadius); r.bodyCircle=circlePoints(r.bodyRadius)
        r.labels={r.name.." | "..r.action.." | "..r.style,
            "STA "..r.stamina.."% | "..r.speed.." u/s | NAV "..r.nav.." | "..r.perception,
            "idle "..r.idle.."s / sector "..r.sector.."s | "..r.reset}
        if r.door~="-" then r.labels[#r.labels+1]=r.door end
        out[#out+1]=r
    end
    rows=out; expires=RealTime()+1.3
end)
local green=Color(100,245,120); local yellow=Color(255,215,70); local blue=Color(80,175,255)
local red=Color(255,90,90); local purple=Color(220,120,255); local white=Color(255,255,255)
local black=Color(0,0,0,220); local lift=Vector(0,0,5)
local orange=Color(255,145,45,160); local labelOffset=Vector(0,0,100)
local function activeRows()
    local p=LocalPlayer()
    return IsValid(p) and p:IsAdmin() and RealTime()<expires and #rows>0
end
local function pos(r) return IsValid(r.ent) and r.ent:GetPos() or r.pos end
local function line(a,b,c) render.DrawLine(a+lift,b+lift,c,true) end
local function cross(q,c)
    line(q-Vector(8,0,0),q+Vector(8,0,0),c); line(q-Vector(0,8,0),q+Vector(0,8,0),c)
    line(q,q+Vector(0,0,20),c)
end
local function circle(q,points,c)
    local center=q+lift
    local last=center+points[#points]
    for _,offset in ipairs(points) do
        local point=center+offset
        render.DrawLine(last,point,c,true)
        last=point
    end
end
hook.Add("PostDrawTranslucentRenderables","HS2_AI_VisualPaths",function(depth,sky)
    if depth or sky or not activeRows() then return end
    local eye=EyePos()
    for _,r in ipairs(rows) do
        local p=pos(r)
        if p:DistToSqr(eye)<3000^2 then
            local last=p
            for _,q in ipairs(r.path) do line(last,q,blue); last=q end
            if r.way then
                line(p,r.way,green)
                if r.circle then circle(r.way,r.circle,r.radius<=32 and purple or green) end
            end
            if r.bodyCircle then
                local bottom=p+Vector(0,0,r.bodyBottom)
                local top=p+Vector(0,0,r.bodyTop)
                circle(bottom,r.bodyCircle,white)
                circle(top,r.bodyCircle,white)
                for j=1,#r.bodyCircle,4 do
                    local v=r.bodyCircle[j]
                    line(bottom+v,top+v,white)
                end
            end
            if r.heatCircle then
                circle(p,r.heatCircle,orange)
                -- Sparse top/bottom markers show the actual vertical tolerance,
                -- not a promise that every NAV area in this volume is warmed.
                local h=Vector(0,0,r.heatHeight)
                for j=1,#r.heatCircle,4 do
                    local v=p+r.heatCircle[j]
                    line(v-h,v+h,orange)
                end
            end
            if r.scan then
                for i,fraction in ipairs(r.scan) do
                    local a=(i-1)*math.pi/6
                    local d=Vector(math.cos(a),math.sin(a),0)
                    render.DrawLine(r.scanOrigin,r.scanOrigin+d*r.scanRadius*fraction,fraction<0.7 and red or green,true)
                end
            end
            if r.goal then cross(r.goal,yellow); line(last,r.goal,yellow) end
            if r.seen then cross(r.seen,red); line(p,r.seen,red) end
            last=p; for _,q in ipairs(r.bypass) do line(last,q,purple); cross(q,purple); last=q end
        end
    end
end)
hook.Add("HUDPaint","HS2_AI_VisualLabels",function()
    if not activeRows() then return end
    draw.SimpleTextOutlined("HS2 AI | blue: path  green: waypoint  yellow: goal  purple: door/alignment  red: enemy memory  orange: heat | white: arrival volume | radial: red blocked / green clear", "DermaDefaultBold", 12, 12,white,TEXT_ALIGN_LEFT,TEXT_ALIGN_TOP,1,black)
    local eye=EyePos()
    for _,r in ipairs(rows) do
        local p=pos(r)
        if p:DistToSqr(eye)<2500^2 then
            local pt=(p+labelOffset):ToScreen()
            if pt.visible and pt.x>0 and pt.x<ScrW() and pt.y>0 and pt.y<ScrH() then
                for i,t in ipairs(r.labels) do draw.SimpleTextOutlined(t,"DermaDefaultBold",pt.x,pt.y+(i-1)*15,i==1 and yellow or white,TEXT_ALIGN_CENTER,TEXT_ALIGN_TOP,1,black) end
            end
        end
    end
end)
