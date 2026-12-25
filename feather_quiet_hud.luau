-- Quiet native HUD. Exact CoreStats remain authoritative; only presentation is throttled.
return function(H)
 local e=H.env
 local old=e.FeatherQuietHUD
 if old and old.Owner==H.player.UserId and old.Job==H.job then return old end
 local p=H.player;local gui=p.PlayerGui:FindFirstChild('ScreenGui');assert(gui,'Native ScreenGui unavailable')
 local meters=assert(gui:FindFirstChild('MeterHUD'),'Native meters unavailable')
 local stats=p:FindFirstChild('CoreStats');assert(stats and stats:FindFirstChild('Honey')and stats:FindFirstChild('Pollen')and stats:FindFirstChild('Capacity'),'Native stats unavailable')
 local r={Owner=p.UserId,Job=H.job,Connections={},Values={},Alive=true}
 e.FeatherQuietHUD=r
 local alerts=gui:FindFirstChild('Alerts');if alerts then alerts.Visible=false end
 local function update()
  if not r.Alive then return end
  local honey,pollen,capacity=stats.Honey.Value,stats.Pollen.Value,stats.Capacity.Value
  r.Values={Honey=honey,Pollen=pollen,Capacity=capacity}
  meters.HoneyMeter.Bar.TextLabel.Text=H.format(honey)
  meters.PollenMeter.Bar.TextLabel.Text=H.format(pollen)..'/'..H.format(capacity)
  meters.PollenMeter.Bar.FillBar.Size=UDim2.new(capacity>0 and math.clamp(pollen/capacity,0,1)or 0,0,1,0)
 end
 for _,name in ipairs({'HoneyMeter','PollenMeter'})do
  local bar=meters[name].Bar;local rate=bar:FindFirstChild('PerSecLabel');if rate then rate.Visible=false end
 end
 local script=p.PlayerScripts:FindFirstChild('MeterHUDInit')
 if script then r.NativeScript=script;r.BeforeEnabled=script.Enabled;script.Enabled=false end
 function r.ReadExact()return {Honey=stats.Honey.Value,Pollen=stats.Pollen.Value,Capacity=stats.Capacity.Value}end
 local elapsed=0
 r.Connections[1]=H.heartbeat:Connect(function(dt)
  elapsed+=dt;if elapsed>=.5 then elapsed=0;update()end
 end)
 update()
 function r.Stop()
  r.Alive=false;for _,c in ipairs(r.Connections)do c:Disconnect()end
  if r.NativeScript then r.NativeScript.Enabled=r.BeforeEnabled end
  if alerts then alerts.Visible=true end
  e.FeatherQuietHUD=nil
 end
 return r
end
