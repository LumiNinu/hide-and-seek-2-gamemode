-- Recovery and target-anchored hold prompt. Author: crei.k
local pressed,holding=false,false
local localTapAt=-10
local nextHold,heldKey=0,nil
local knife=Material("halloween/ui/knife.png","smooth")
local function send(name,value)
 net.Start(name);net.WriteBool(value);net.SendToServer()
end
local function keyDown(key)
 if not key or key<=0 then return false end
 if key>=MOUSE_FIRST and key<=MOUSE_LAST then return input.IsMouseDown(key)end
 return input.IsKeyDown(key)
end
hook.Add("Think","HalloweenKnife.RecoverKey",function()
 local p=LocalPlayer();if not IsValid(p)then return end
 local active=p:GetNW2Int("HK.MyersReaction",0)==3 and p:Alive()
 local allowed=active and not gui.IsGameUIVisible() and not vgui.CursorVisible()
 local down=allowed and input.IsKeyDown(KEY_SPACE)
 if down~=pressed then pressed=down;if down then localTapAt=CurTime()end;if active then send("HK.RecoverInput",down)end end
 local key=p:GetNW2Int("HK.GrabKey",KEY_F)
 if heldKey~=key and holding then send("HK.DownedHold",false);holding=false end
 heldKey=key
 local held=allowed and p:GetNW2Float("HK.RecoverProgress",0)>=.8
     and IsValid(p:GetNW2Entity("HK.DownedTarget")) and keyDown(key)
 if held then
  if not holding or CurTime()>=nextHold then send("HK.DownedHold",true);nextHold=CurTime()+.12 end
 elseif holding then send("HK.DownedHold",false)end
 holding=held
end)
surface.CreateFont("HKDownedTitle",{font="Roboto",size=23,weight=900})
surface.CreateFont("HKDownedKey",{font="Roboto",size=12,weight=800})
local shown,lastProgress,tapAt=0,0,-10
hook.Add("HUDPaint","HalloweenKnife.RecoverHUD",function()
 local p=LocalPlayer();if not IsValid(p) or p:GetNW2Int("HK.MyersReaction",0)~=3 then shown=0;lastProgress=0;tapAt=-10;return end
 local progress=p:GetNW2Float("HK.RecoverProgress",0)
 if progress>lastProgress+.001 then tapAt=CurTime()end
 lastProgress=progress
 shown=Lerp(1-math.exp(-26*FrameTime()),shown,progress)
 local age=math.max(0,CurTime()-tapAt)
 local buttonAge=math.max(0,CurTime()-math.max(tapAt,localTapAt))
 -- Visual spring settles around confirmed progress; it never removes a tap.
 local recoil=.022*math.exp(-age*8)*math.sin(age*20)
 local displayed=math.Clamp(shown+recoil,0,1)
 local scale=math.Clamp(ScrH()/1080,.65,1.4);local x,y=ScrW()*.5,ScrH()*.76
 local width,height=280*scale,36*scale
 local left=x-width*.5
 draw.SimpleTextOutlined(HS2_TR("СВАЛЕН С НОГ", "DOWNED", "CAÍDO", "DERRIBADO"),"HKDownedTitle",x,y-43*scale,Color(245,65,32),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER,1,Color(0,0,0,200))
 surface.SetDrawColor(26,27,22,230);surface.DrawRect(left,y,width,height)
 surface.SetDrawColor(155,155,143,230);surface.DrawRect(x-width*.5*displayed,y,width*displayed,height)
 -- The outside fifth becomes red at the same server-authoritative 80% threshold.
 local ready=progress>=.8
 surface.SetDrawColor(ready and Color(210,40,30,210) or Color(105,24,20,150))
 surface.DrawRect(left,y,width*.1,height);surface.DrawRect(x+width*.4,y,width*.1,height)
 surface.SetDrawColor(182,181,162,230);surface.DrawOutlinedRect(left,y,width,height,1)
 for _,edge in ipairs({-.4,.4})do surface.DrawLine(x+width*edge,y,x+width*edge,y+height)end
 local cy=y+height*.5;local radius=19*scale
 draw.RoundedBox(radius,x-radius,cy-radius,radius*2,radius*2,Color(50+math.floor(100*math.exp(-buttonAge*12)),50,44,245))
 surface.DrawCircle(x,cy,radius,230,230,216,255)
 draw.SimpleText(HS2_TR("ПРОБЕЛ", "SPACE", "ESPAÇO", "ESPACIO"),"HKDownedKey",x,cy,Color(250,250,240),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)
 if ready then draw.SimpleTextOutlined(HS2_TR("КАЗНЬ ГОТОВА", "EXECUTION READY", "EXECUÇÃO PRONTA", "EJECUCIÓN LISTA"),"DermaDefaultBold",x,y+height+13*scale,Color(255,80,60),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER,1,Color(0,0,0))end
 local target=p:GetNW2Entity("HK.DownedTarget")
 if progress<.8 or not IsValid(target)then return end
 local pos=(target:WorldSpaceCenter()+Vector(0,0,24)):ToScreen()
 if not pos.visible then return end
 local tx,ty=pos.x,pos.y;local radius=25*scale
 draw.RoundedBox(radius,tx-radius,ty-radius,radius*2,radius*2,Color(8,8,8,215))
 surface.SetMaterial(knife);surface.SetDrawColor(245,245,235)
 surface.DrawTexturedRect(tx-18*scale,ty-7*scale,36*scale,14*scale)
 local started=p:GetNW2Float("HK.DownedHoldStart",0)
 local fraction=started>0 and math.Clamp(CurTime()-started,0,1) or 0
 for i=1,48 do
  local a,b=(i-1)/48*math.pi*2-math.pi/2,i/48*math.pi*2-math.pi/2
  surface.SetDrawColor(i/48<=fraction and Color(240,55,45) or Color(220,220,210,100))
  surface.DrawLine(tx+math.cos(a)*radius,ty+math.sin(a)*radius,tx+math.cos(b)*radius,ty+math.sin(b)*radius)
 end
 local key=string.upper(input.GetKeyName(p:GetNW2Int("HK.GrabKey",KEY_F)) or "?")
 draw.SimpleTextOutlined(HS2_TR("УДЕРЖИВАЙ ", "HOLD ", "SEGURE ", "MANTÉN ")..key..HS2_TR(" - 1с", " - 1s", " - 1s", " - 1s"),"DermaDefaultBold",tx,ty+32*scale,color_white,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER,1,Color(0,0,0))
end)
