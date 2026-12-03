-- V14: bounded directed escape-graph lookahead; no omniscient enemy coordinates.
function escapeExitScore(p,s,node,graph,enemy,now)
    local id=node.a:GetID(); local origin=node.a:GetCenter()
    local parent=node.parent
    local visited={[id]=true}; if parent then visited[parent]=true end
    local queue={{id=id,depth=0}}; local n=1; local far=0; local outlets=0
    while n<=#queue and n<=22 do
        local item=queue[n]; n=n+1
        for _,k in ipairs(graph[item.id] or {}) do
            if not visited[k] then
                visited[k]=true
                local a=graph.areas[k]
                if a then
                    local q=a:GetCenter(); local distance=q:Distance(origin)
                    if not enemy or q:Distance(enemy)>math.max(140,origin:Distance(enemy)-260) then
                        far=math.max(far,distance)
                        if distance>=230 then outlets=outlets+1 end
                        if item.depth<5 and #queue<32 then queue[#queue+1]={id=k,depth=item.depth+1} end
                    end
                end
            end
        end
    end
    -- An isolated end is a last resort, not a desirable hiding spot. A narrow
    -- corridor with a continuation is allowed even if there is only one exit.
    if #queue==1 then return -1600 end
    if far<120 then return -900 end
    return math.min(far,450)*1.5+math.min(outlets,4)*90
end
function escapeSegmentSafe(pos,q,enemy)
    if not enemy then return true end
    local d=q-pos; d.z=0
    local e=enemy-pos; e.z=0
    local t=math.Clamp(e:Dot(d)/math.max(1,d:LengthSqr()),0,1)
    local near=(e-d*t):Length2D()
    local start=e:Length2D()
    local finish=(q-enemy):Length2D()
    if math.abs(enemy.z-pos.z)>100 and math.abs(enemy.z-q.z)>100 then return true end
    -- Reject a crossing through the threat, not merely penalize it. An
    -- already close survivor may sidestep or move away, but not move inward.
    if start<180 then return finish>=start+6 and near>=start-8 end
    if t>0.02 and near<math.min(190,start*0.88) then return false end
    return near>=math.min(180,start*0.9)
end
