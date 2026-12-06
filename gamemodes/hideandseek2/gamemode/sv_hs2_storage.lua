-- Server-only persistence. Own transactions; never COMMIT another addon's work.
HS2 = HS2 or {}
HS2.SQLHealth = HS2.SQLHealth or {errors=0}
function HS2.SQLError(context, detail)
    local h=HS2.SQLHealth
    h.errors=h.errors+1; h.last=tostring(context)..": "..tostring(detail)
    if h.last~=h.printed or (h.printAt or 0)<=RealTime() then
        h.printed=h.last; h.printAt=RealTime()+10
        ErrorNoHalt("[HS2 SQL] "..h.last.."\n")
    end
    return false
end
function HS2.SQLQuery(query, context)
    local ran,result=pcall(sql.Query,query)
    if not ran then return HS2.SQLError(context,result) end
    if result==false then return HS2.SQLError(context,sql.LastError()) end
    return result
end
function HS2.SQLWrite(query, context)
    return HS2.SQLQuery(query,context)~=false
end
function HS2.SQLAtomic(context, fn)
    if not HS2.SQLWrite("BEGIN IMMEDIATE",context.." begin") then return false end
    local ok,result=pcall(fn)
    if ok and result==true and HS2.SQLWrite("COMMIT",context.." commit") then return true end
    HS2.SQLWrite("ROLLBACK",context.." rollback")
    if not ok then HS2.SQLError(context,result) end
    return false
end
function HS2.SQLJSON(data, context)
    local ok,json=pcall(util.TableToJSON,data)
    if not ok or not isstring(json) then HS2.SQLError(context,"JSON encoding failed"); return nil end
    return json
end
function HS2.SQLNotify(ply)
    if IsValid(ply) then ply:ChatPrint("[HS2 SQL] "..HS2_T(ply,"profile_save_failed")) end
end
