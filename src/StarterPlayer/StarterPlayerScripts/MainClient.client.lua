local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local GuiService=game:GetService("GuiService")
local Lighting=game:GetService("Lighting")
local Debris=game:GetService("Debris")
local setMood
local refreshCoins
local Units=require(RS.Shared.UnitDefinitions)
local Enemies=require(RS.Shared.EnemyDefinitions)
local Versus=require(RS.Shared.VersusConfig)
local Grid=require(RS.Shared.GridConfig)
local remotes=RS:WaitForChild("RemoteEvents")
local player=Players.LocalPlayer
local camera=workspace.CurrentCamera
local C=Color3.fromRGB
local palette={Ink=C(24,44,39),Panel=C(36,59,50),Line=C(89,112,88),Cream=C(249,239,211),Muted=C(174,193,162),Gold=C(246,199,111),Green=C(132,220,166),Purple=C(198,157,240),Red=C(237,134,113)}
local function make(class,parent,props)
 local x=Instance.new(class)
 for k,v in pairs(props or {}) do x[k]=v end
 x.Parent=parent;return x
end
local function round(x,r) make("UICorner",x,{CornerRadius=UDim.new(0,r or 12)}) end
local function stroke(x,color,thickness) return make("UIStroke",x,{Color=color or palette.Line,Thickness=thickness or 1,Transparency=.25}) end
local function label(parent,text,size,pos,textSize,color,font)
 return make("TextLabel",parent,{Text=text,Size=size,Position=pos,BackgroundTransparency=1,TextColor3=color or palette.Cream,Font=font or Enum.Font.GothamMedium,TextSize=textSize or 16,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true})
end
local function button(parent,text,size,pos,color)
 local b=make("TextButton",parent,{Text=text,Size=size,Position=pos,BackgroundColor3=color or palette.Panel,BorderSizePixel=0,TextColor3=palette.Cream,Font=Enum.Font.GothamBold,TextSize=16,AutoButtonColor=true})
 round(b,12);stroke(b);return b
end
local gui=make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="BvZGarden",ResetOnSpawn=false,IgnoreGuiInset=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local menu=make("Frame",gui,{Size=UDim2.fromOffset(450,592),Position=UDim2.new(.04,0,.5,0),AnchorPoint=Vector2.new(0,.5),BackgroundColor3=palette.Ink,BackgroundTransparency=.04,BorderSizePixel=0})
round(menu,24);stroke(menu,palette.Line)
local menuScale=make("UIScale",menu,{Scale=1})
label(menu,"THE GARDEN IS COUNTING ON YOU",UDim2.fromOffset(398,24),UDim2.fromOffset(26,23),12,palette.Green)
label(menu,"BRAINROT\nvs ZOMBIES",UDim2.fromOffset(400,120),UDim2.fromOffset(24,51),49,palette.Cream,Enum.Font.FredokaOne)
label(menu,"Build your defense. Command the horde.\nOne lawn. Two sides. Make it yours.",UDim2.fromOffset(398,46),UDim2.fromOffset(26,177),16,palette.Muted)
local coop=button(menu,"PLAY CO-OP   →",UDim2.fromOffset(398,58),UDim2.fromOffset(26,244),palette.Green)
coop.TextColor3=palette.Ink
label(menu,"Team up or practice solo • 10 waves",UDim2.fromOffset(398,22),UDim2.fromOffset(28,310),13,palette.Muted)
label(menu,"1 vs 1  /  PICK YOUR SIDE",UDim2.fromOffset(398,24),UDim2.fromOffset(28,352),12,palette.Gold)
local defend=button(menu,"DEFEND THE GARDEN",UDim2.fromOffset(192,53),UDim2.fromOffset(26,386))
defend.TextSize=13;stroke(defend,palette.Gold)
local command=button(menu,"COMMAND ZOMBIES",UDim2.fromOffset(192,53),UDim2.fromOffset(232,386),C(77,62,100))
command.TextSize=13
local queueLabel=label(menu,"Choose a mode to ready up.",UDim2.fromOffset(398,36),UDim2.fromOffset(26,451),14,palette.Muted)
local cancel=button(menu,"CANCEL QUEUE",UDim2.fromOffset(398,38),UDim2.fromOffset(26,492));cancel.Visible=false
local closeMenu=button(menu,"X",UDim2.fromOffset(36,36),UDim2.fromOffset(392,16));closeMenu.TextSize=15
local explore=button(menu,"Explore lobby",UDim2.fromOffset(192,37),UDim2.fromOffset(26,541));explore.TextSize=13
local watch=button(menu,"Watch the lawn",UDim2.fromOffset(192,37),UDim2.fromOffset(232,541));watch.TextSize=13
local menuButton=button(gui,"MENU",UDim2.fromOffset(86,36),UDim2.fromOffset(16,14));menuButton.TextSize=12
local effects=button(gui,"FX: ON",UDim2.fromOffset(86,32),UDim2.new(1,-102,1,-42));effects.TextSize=12
local hud=make("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false})
local top=make("Frame",hud,{Size=UDim2.new(1,-224,0,68),Position=UDim2.fromOffset(112,12),BackgroundColor3=palette.Ink,BackgroundTransparency=.05,BorderSizePixel=0})
round(top,16);stroke(top)
local healthLabel=label(top,"GARDEN  500 / 500",UDim2.new(.32,-12,0,22),UDim2.fromOffset(16,10),14,palette.Cream)
local healthBg=make("Frame",top,{Size=UDim2.new(.31,-12,0,6),Position=UDim2.fromOffset(16,43),BackgroundColor3=palette.Panel,BorderSizePixel=0});round(healthBg,5)
local healthFill=make("Frame",healthBg,{Size=UDim2.fromScale(1,1),BackgroundColor3=palette.Green,BorderSizePixel=0});round(healthFill,5)
local stateLabel=label(top,"CO-OP",UDim2.new(.36,0,1,-8),UDim2.new(.32,0,0,4),17,palette.Gold,Enum.Font.GothamBold);stateLabel.TextXAlignment=Enum.TextXAlignment.Center
local auraLabel=label(top,"AURA  0",UDim2.new(.3,-14,0,28),UDim2.new(.7,0,0,8),21,palette.Green,Enum.Font.GothamBold);auraLabel.TextXAlignment=Enum.TextXAlignment.Right
local coinsLabel=label(top,"",UDim2.new(.3,-14,0,18),UDim2.new(.7,0,0,40),12,palette.Muted);coinsLabel.TextXAlignment=Enum.TextXAlignment.Right
local shop=make("ScrollingFrame",hud,{Size=UDim2.new(1,-36,0,140),Position=UDim2.new(0,18,1,-155),BackgroundColor3=palette.Ink,BackgroundTransparency=.04,BorderSizePixel=0,ScrollBarThickness=3,ScrollBarImageColor3=palette.Gold,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.X,ScrollingDirection=Enum.ScrollingDirection.X})
round(shop,18);stroke(shop)
make("UIPadding",shop,{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12),PaddingTop=UDim.new(0,10)})
make("UIListLayout",shop,{FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
local hint=label(hud,"Select a defender, then click a lawn tile.",UDim2.new(1,-260,0,34),UDim2.new(0,130,1,-198),14,palette.Cream);hint.TextXAlignment=Enum.TextXAlignment.Center
local sell=button(hud,"SELL",UDim2.fromOffset(72,32),UDim2.new(0,20,1,-197));sell.TextSize=12
local upgrade=button(hud,"UPGRADE",UDim2.fromOffset(90,32),UDim2.new(1,-110,1,-197));upgrade.TextSize=12
local lanes=make("Frame",hud,{Size=UDim2.fromOffset(106,224),Position=UDim2.new(1,-124,.5,-85),BackgroundColor3=palette.Ink,BackgroundTransparency=.1,BorderSizePixel=0,Visible=false});round(lanes,16)
label(lanes,"SEND TO",UDim2.fromOffset(90,24),UDim2.fromOffset(8,5),11,palette.Muted).TextXAlignment=Enum.TextXAlignment.Center
local laneButtons={}
for lane=1,Grid.Lanes do
 local b=button(lanes,"LANE "..lane,UDim2.fromOffset(90,30),UDim2.fromOffset(8,32+(lane-1)*36));b.TextSize=12
 laneButtons[lane]=b
end
local toast=make("TextLabel",gui,{Size=UDim2.new(.72,0,0,48),Position=UDim2.new(.14,0,.17,0),BackgroundColor3=palette.Ink,BackgroundTransparency=.05,BorderSizePixel=0,TextColor3=palette.Cream,Font=Enum.Font.GothamBold,TextSize=17,TextWrapped=true,Visible=false,ZIndex=20});round(toast,14);stroke(toast)
local toastToken=0
local function flash(message,color,duration)
 toastToken+=1;local token=toastToken
 toast.Text=message;toast.TextColor3=color or palette.Cream;toast.Visible=true
 task.delay(duration or 3,function() if token==toastToken then toast.Visible=false end end)
end
local match={State="Lobby",Mode="Coop",Participants={}}
local selected,tool=nil,nil
local cards,cooldowns={},{}
local role="Lobby"
local cameraMode="Lobby"
local zoom=151
local balance=0
local function resize()
 local s=camera.ViewportSize
 menuScale.Scale=math.min(1,s.X/510,s.Y/680)
 local small=s.X<750
 top.Size=UDim2.new(1,-(small and 120 or 224),0,68)
 top.Position=UDim2.fromOffset(small and 106 or 112,12)
 stateLabel.TextSize=small and 12 or 17;auraLabel.TextSize=small and 15 or 21;healthLabel.TextSize=small and 11 or 14
 hint.TextSize=small and 11 or 14
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize);resize()
local function cameraTo(which)
 cameraMode=which
 if which=="Explore" then camera.CameraType=Enum.CameraType.Custom;camera.CameraSubject=player.Character and player.Character:FindFirstChildOfClass("Humanoid");return end
 camera.CameraType=Enum.CameraType.Scriptable
 local cf=which=="Lobby" and CFrame.lookAt(Vector3.new(-96,46,96),Vector3.new(-105,8,-18))
  or CFrame.lookAt(Vector3.new(63,zoom,zoom*.69),Vector3.new(63,0,0))
 Tween:Create(camera,TweenInfo.new(.85,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{CFrame=cf,FieldOfView=which=="Lobby" and 50 or 48}):Play()
end
local function choose(id)
 selected=id;tool=nil
 for key,data in pairs(cards) do data.Stroke.Color=key==id and palette.Gold or palette.Line;data.Stroke.Thickness=key==id and 3 or 1 end
 hint.Text=role=="Commander" and "Choose a lane on the right, or click the lawn to send." or "Click a tile to place • Right-click to sell • 1–8 select"
end
local previews=RS:WaitForChild("CharacterPreviews",20)
local function preview(parent,id,kind)
 local folder=previews and previews:FindFirstChild(kind)
 local source=folder and folder:FindFirstChild(id)
 if not source then return end
 local viewport=make("ViewportFrame",parent,{Size=UDim2.new(1,0,0,75),Position=UDim2.fromOffset(0,17),BackgroundTransparency=1,Ambient=C(199,204,194),LightColor=C(255,239,201),LightDirection=Vector3.new(-1,-1,-1)})
 local world=make("WorldModel",viewport)
 local clone=source:Clone();clone.Parent=world;clone:PivotTo(CFrame.identity)
 -- Defenders face +X and zombies face -X, so look at each from the front.
 local side=kind=="Enemies" and -1 or 1
 local cam=make("Camera",viewport,{CFrame=CFrame.lookAt(Vector3.new(12.5*side,7.5,13.5),Vector3.new(0,2.5,0)),FieldOfView=40})
 viewport.CurrentCamera=cam
end
local function buildCards()
 for _,entry in pairs(cards) do entry.Button:Destroy() end
 cards={};selected=nil;tool=nil
 local commander=role=="Commander"
 for i,def in ipairs(commander and Enemies.List or Units.List) do
  local cost=commander and Versus.Enemies[def.Id].Cost or def.Cost
  local b=button(shop,"",UDim2.fromOffset(116,118),UDim2.new());b.LayoutOrder=i
  local border=b:FindFirstChildOfClass("UIStroke")
  preview(b,def.Id,commander and "Enemies" or "Defenders")
  label(b,tostring(i),UDim2.fromOffset(18,18),UDim2.fromOffset(8,4),11,palette.Muted)
  local price=label(b,tostring(cost),UDim2.fromOffset(56,20),UDim2.fromOffset(51,3),14,commander and palette.Purple or palette.Green,Enum.Font.GothamBold);price.TextXAlignment=Enum.TextXAlignment.Right
  local name=label(b,def.Name,UDim2.new(1,-8,0,30),UDim2.fromOffset(4,84),12,palette.Cream,Enum.Font.GothamBold);name.TextXAlignment=Enum.TextXAlignment.Center
  local recharge=make("TextLabel",b,{Size=UDim2.fromScale(1,1),BackgroundColor3=palette.Ink,BackgroundTransparency=.2,TextColor3=palette.Gold,Font=Enum.Font.GothamBold,TextSize=25,Visible=false,ZIndex=5});round(recharge,12)
  cards[def.Id]={Button=b,Stroke=border,Cost=cost,Recharge=recharge}
  b.Activated:Connect(function() choose(if selected==def.Id then nil else def.Id) end)
 end
 lanes.Visible=commander;sell.Visible=not commander;upgrade.Visible=not commander
 hint.Text=commander and "Select a zombie, then choose its lane." or "Select a defender, then click a lawn tile."
end
local function syncRole()
 local newRole=player:GetAttribute("MatchRole") or "Lobby"
 if newRole~=role then
  role=newRole;cooldowns={};buildCards()
  if role~="Lobby" then menu.Visible=false;hud.Visible=true;cameraTo("Board")
  else menu.Visible=true;hud.Visible=false;cameraTo("Lobby") end
 end
end
-- Lighting mood is a local effect: versus plays out at dusk, co-op in the afternoon.
local moods={
 Day={ClockTime=16.4,Tint=C(255,247,228),Saturation=.12,Brightness=2.5},
 Dusk={ClockTime=17.75,Tint=C(236,222,255),Saturation=.18,Brightness=2.1},
}
local currentMood
setMood=function(name)
 if name==currentMood then return end
 currentMood=name
 local m=moods[name];local info=TweenInfo.new(2.5,Enum.EasingStyle.Sine)
 Tween:Create(Lighting,info,{ClockTime=m.ClockTime,Brightness=m.Brightness}):Play()
 local grade=Lighting:FindFirstChild("GardenGrade")
 if grade then Tween:Create(grade,info,{TintColor=m.Tint,Saturation=m.Saturation}):Play() end
end
local function updateMatch(data)
 match=data
 local pct=math.clamp((data.BaseHealth or 500)/(data.MaxBaseHealth or 500),0,1)
 healthFill.Size=UDim2.fromScale(pct,1);healthFill.BackgroundColor3=pct>.3 and palette.Green or palette.Red
 healthLabel.Text=string.format("GARDEN  %d / %d",data.BaseHealth or 500,data.MaxBaseHealth or 500)
 if data.State=="Countdown" then stateLabel.Text="READY IN "..tostring(data.Remaining or 0)
 elseif data.State=="Ended" then stateLabel.Text="ROUND COMPLETE"
 elseif data.Mode=="Versus" then
  local t=data.Remaining or 0;stateLabel.Text=string.format("VERSUS  %d:%02d",math.floor(t/60),t%60)
 elseif (data.Remaining or 0)>0 and (data.EnemyCount or 0)==0 then stateLabel.Text=string.format("WAVE %d / %d  •  NEXT IN %d",data.Wave or 0,data.TotalWaves or 10,data.Remaining)
 else stateLabel.Text=string.format("WAVE %d / %d",data.Wave or 0,data.TotalWaves or 10) end
 syncRole()
 setMood(data.Mode=="Versus" and data.State~="Lobby" and "Dusk" or "Day")
end
local function updateQueue(data)
 local q=player:GetAttribute("QueueMode")
 cancel.Visible=q~=nil
 if q then
  queueLabel.Text=q=="Coop" and "Ready for co-op. Your round is starting…" or string.format("VERSUS QUEUE  •  %d defender / %d commander",data.Defender or 0,data.Commander or 0)
  if match.State~="Lobby" and match.State~="Ended" then queueLabel.Text="Queued for the next round • Current match in progress." end
 else queueLabel.Text=string.format("%d ready for co-op  •  Versus needs 2 players",data.Coop or 0) end
end
coop.Activated:Connect(function() remotes.RequestQueue:FireServer({Mode="Coop",Role="Defender"}) end)
defend.Activated:Connect(function() remotes.RequestQueue:FireServer({Mode="Versus",Role="Defender"}) end)
command.Activated:Connect(function() remotes.RequestQueue:FireServer({Mode="Versus",Role="Commander"}) end)
cancel.Activated:Connect(function() remotes.RequestLeave:FireServer() end)
explore.Activated:Connect(function() menu.Visible=false;hud.Visible=false;cameraTo("Explore") end)
closeMenu.Activated:Connect(function() menu.Visible=false;hud.Visible=false;cameraTo("Explore") end)
watch.Activated:Connect(function() menu.Visible=false;hud.Visible=true;shop.Visible=false;hint.Text="Watching the lawn • Open MENU to join a queue.";cameraTo("Board") end)
menuButton.Activated:Connect(function()
 if role~="Lobby" then remotes.RequestLeave:FireServer()
 else menu.Visible=not menu.Visible;hud.Visible=false;cameraTo(menu.Visible and "Lobby" or "Explore") end
end)
player:GetAttributeChangedSignal("MatchRole"):Connect(function() syncRole();shop.Visible=role~="Lobby";menuButton.Text=role=="Lobby" and "MENU" or "LEAVE" end)
local fx=true
effects.Activated:Connect(function()
 fx=not fx;effects.Text=fx and "FX: ON" or "FX: OFF"
 for _,effect in ipairs(Lighting:GetChildren()) do if effect:IsA("PostEffect") and effect.Name~="LobbyFocus" then effect.Enabled=fx end end
end)
local function toolSelect(name)
 selected=nil;tool=if tool==name then nil else name
 for _,data in pairs(cards) do data.Stroke.Thickness=1 end
 hint.Text=tool=="Sell" and "Click one of your defenders to sell it for 50% Aura." or tool=="Upgrade" and "Click one of your defenders to upgrade it." or "Select a defender, then click a lawn tile."
end
sell.Activated:Connect(function() toolSelect("Sell") end)
upgrade.Activated:Connect(function() toolSelect("Upgrade") end)
local function send(lane)
 if role~="Commander" or not selected then flash("Select a zombie first.",palette.Purple);return end
 remotes.RequestSendEnemy:FireServer({EnemyId=selected,Lane=lane})
end
for lane,b in ipairs(laneButtons) do b.Activated:Connect(function() send(lane) end) end
local function tileAt(position)
 local inset=GuiService:GetGuiInset()
 local ray=camera:ViewportPointToRay(position.X,position.Y-inset.Y)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances=player.Character and {player.Character} or {}
 local hit=workspace:Raycast(ray.Origin,ray.Direction*1000,params)
 local target=hit and hit.Instance
 if target and target:GetAttribute("Lane") and target:GetAttribute("Column") then return target end
end
local function act(position,right)
 if menu.Visible or role=="Lobby" or match.State~="InProgress" then return end
 local tile=tileAt(position);if not tile then return end
 local tileId=tile.Name
 if role=="Commander" then send(tile:GetAttribute("Lane"));return end
 if right or tool=="Sell" then remotes.RequestSellUnit:FireServer({tileId=tileId})
 elseif tool=="Upgrade" then
  task.spawn(function()
   local ok,result=pcall(function() return remotes.RequestUpgradeUnit:InvokeServer({tileId=tileId}) end)
   if ok and result then flash(if result.success then "Defender upgraded to level "..result.newLevel else ({InsufficientAura="Not enough Aura to upgrade.",MaxLevel="Already at max level.",NotOwner="That defender belongs to a teammate.",NoUnitOnTile="No defender on that tile."})[result.error] or tostring(result.error),result.success and palette.Green or palette.Red) end
  end)
 elseif selected then remotes.RequestPlaceUnit:FireServer({tileId=tileId,unitId=selected}) end
end
UIS.InputBegan:Connect(function(input,processed)
 if processed then return end
 if input.UserInputType==Enum.UserInputType.MouseButton1 then act(UIS:GetMouseLocation(),false)
 elseif input.UserInputType==Enum.UserInputType.MouseButton2 then act(UIS:GetMouseLocation(),true)
 elseif input.KeyCode==Enum.KeyCode.Escape then choose(nil)
 else
  local n=({[Enum.KeyCode.One]=1,[Enum.KeyCode.Two]=2,[Enum.KeyCode.Three]=3,[Enum.KeyCode.Four]=4,[Enum.KeyCode.Five]=5,[Enum.KeyCode.Six]=6,[Enum.KeyCode.Seven]=7,[Enum.KeyCode.Eight]=8})[input.KeyCode]
  local list=role=="Commander" and Enemies.List or Units.List
  if n and list[n] then choose(list[n].Id) end
 end
end)
UIS.TouchTapInWorld:Connect(function(position,processed) if not processed then act(position,false) end end)
UIS.InputChanged:Connect(function(input,processed)
 if not processed and input.UserInputType==Enum.UserInputType.MouseWheel and cameraMode=="Board" then
  zoom=math.clamp(zoom-input.Position.Z*7,95,195)
  camera.CFrame=CFrame.lookAt(Vector3.new(63,zoom,zoom*.69),Vector3.new(63,0,0))
 end
end)
local highlight=make("Highlight",workspace,{Name="PlacementPreview",FillTransparency=.75,OutlineTransparency=.05,Enabled=false,DepthMode=Enum.HighlightDepthMode.Occluded})
local uiTime=0
Run.RenderStepped:Connect(function(dt)
 uiTime+=dt
 menuButton.Visible=not menu.Visible
 local focus=Lighting:FindFirstChild("LobbyFocus")
 if focus then focus.Enabled=fx and cameraMode=="Lobby" and menu.Visible end
 if cameraMode=="Lobby" then
  camera.CameraType=Enum.CameraType.Scriptable
  local t=os.clock()*.08
  camera.CFrame=CFrame.lookAt(Vector3.new(-96+math.sin(t)*4,46,96+math.cos(t)*3),Vector3.new(-105,8,-18))
 end
 if uiTime<.08 then return end
 uiTime=0
 local tile=role~="Lobby" and cameraMode=="Board" and not menu.Visible and tileAt(UIS:GetMouseLocation())
 highlight.Enabled=tile~=nil and (selected~=nil or tool~=nil)
 if tile then
  highlight.Adornee=tile
  highlight.FillColor=tile:GetAttribute("Occupied") and tool==nil and palette.Red or role=="Commander" and palette.Purple or palette.Green
  highlight.OutlineColor=highlight.FillColor
 end
 for id,entry in pairs(cards) do
  local timeLeft=(cooldowns[id] or 0)-os.clock()
  entry.Recharge.Visible=timeLeft>0;entry.Recharge.Text=tostring(math.ceil(timeLeft))
  entry.Button.BackgroundColor3=balance>=entry.Cost and palette.Panel or C(52,56,48)
 end
end)
remotes.AuraUpdated.OnClientEvent:Connect(function(data)
 balance=data.currentAura or 0
 auraLabel.Text=(role=="Commander" and "DREAD  " or "AURA  ")..math.floor(balance)
 auraLabel.TextColor3=role=="Commander" and palette.Purple or palette.Green
end)
remotes.MatchStateUpdated.OnClientEvent:Connect(updateMatch)
remotes.LobbyUpdated.OnClientEvent:Connect(updateQueue)
remotes.ActionFeedback.OnClientEvent:Connect(function(data)
 if data.UnitId and data.Success then cooldowns[data.UnitId]=os.clock()+(data.Cooldown or 0) end
 if data.EnemyId and data.Success then cooldowns[data.EnemyId]=os.clock()+(data.Cooldown or 0) end
 local friendly={TileOccupied="That tile already has a defender.",InsufficientAura="Not enough Aura yet.",TileNotPlaceable="Defenders can't stand on the edge rows.",BadTileId="Pick a lawn tile.",TileNotFound="Pick a lawn tile.",MaxLevel="Already at max level.",NotOwner="That defender belongs to a teammate.",NoUnitOnTile="No defender on that tile."}
 if data.Message then flash(friendly[data.Message] or data.Message,data.Success and palette.Green or palette.Red) end
end)
remotes.WaveStarted.OnClientEvent:Connect(function(data) if role=="Defender" then flash("WAVE "..data.Wave.." • Hold the garden",palette.Gold) end end)
remotes.MatchEnded.OnClientEvent:Connect(function(data)
 local message=data.Result=="Cancelled" and "Round cancelled • Waiting for players" or data.Result=="Victory" and "VICTORY • +"..(data.Rewards.Coins or 0).." coins" or "DEFEAT • The other side takes the garden"
 flash(message,data.Result=="Victory" and palette.Green or palette.Red,6);choose(nil)
end)
-- Client-side combat effects. The server only reports what happened.
local fxFolder=make("Folder",workspace,{Name="ClientFx"})
local burstPart=make("Part",fxFolder,{Name="Burst",Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,Transparency=1,Size=Vector3.one})
local burstAt=make("Attachment",burstPart)
local sparks=make("ParticleEmitter",burstAt,{Enabled=false,Lifetime=NumberRange.new(.25,.55),Speed=NumberRange.new(8,18),SpreadAngle=Vector2.new(180,180),LightEmission=.7,Drag=6,
 Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,0)})})
local puff=make("ParticleEmitter",burstAt,{Enabled=false,Lifetime=NumberRange.new(.6,1.1),Speed=NumberRange.new(3,7),SpreadAngle=Vector2.new(180,180),Drag=3,Acceleration=Vector3.new(0,4,0),RotSpeed=NumberRange.new(-90,90),
 Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1.2),NumberSequenceKeypoint.new(1,3.2)}),Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.25),NumberSequenceKeypoint.new(1,1)})})
local function burst(emitter,position,color,count)
 burstAt.WorldPosition=position;emitter.Color=ColorSequence.new(color);emitter:Emit(count)
end
local function fxPart(props)
 props.Anchored=true;props.CanCollide=false;props.CanQuery=false;props.CanTouch=false;props.CastShadow=false
 return make("Part",fxFolder,props)
end
local function shake(power)
 if cameraMode~="Board" then return end
 task.spawn(function()
  for i=1,6 do
   local base=CFrame.lookAt(Vector3.new(63,zoom,zoom*.69),Vector3.new(63,0,0))
   camera.CFrame=base*CFrame.new((math.random()-.5)*power,(math.random()-.5)*power,0)
   task.wait(.03)
  end
  if cameraMode=="Board" then camera.CFrame=CFrame.lookAt(Vector3.new(63,zoom,zoom*.69),Vector3.new(63,0,0)) end
 end)
end
local vfx={}
function vfx.Shot(d)
 local from,to=d.From,d.To;if not from or not to then return end
 local color=d.Color or palette.Gold
 local bolt=fxPart({Shape=Enum.PartType.Ball,Material=Enum.Material.Neon,Color=color,Size=Vector3.one*(d.Splash and 1.3 or .7),CFrame=CFrame.new(from+Vector3.new(0,1,0))})
 local travel=d.Splash and .38 or .14
 if d.Splash then
  local start=os.clock()
  local conn;conn=Run.RenderStepped:Connect(function()
   local t=math.min(1,(os.clock()-start)/travel)
   bolt.CFrame=CFrame.new(from:Lerp(to,t)+Vector3.new(0,1+math.sin(t*math.pi)*7,0))
   if t>=1 then conn:Disconnect() end
  end)
 else
  Tween:Create(bolt,TweenInfo.new(travel,Enum.EasingStyle.Linear),{CFrame=CFrame.new(to)}):Play()
 end
 Debris:AddItem(bolt,travel+.02)
 task.delay(travel,function() burst(sparks,to,color,d.Splash and 16 or 7) end)
end
function vfx.Sweep(d)
 local ring=fxPart({Shape=Enum.PartType.Cylinder,Material=Enum.Material.Neon,Color=d.Color or palette.Gold,Transparency=.35,
  Size=Vector3.new(.2,2,2),CFrame=CFrame.new(d.From)*CFrame.Angles(0,0,math.pi/2)})
 Tween:Create(ring,TweenInfo.new(.35,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=Vector3.new(.2,22,22),Transparency=1}):Play()
 Debris:AddItem(ring,.4)
end
function vfx.Death(d)
 if not d.To then return end
 burst(puff,d.To,C(205,214,190),10);burst(sparks,d.To,d.Color or palette.Green,12)
end
function vfx.BaseHit(d)
 if not d.To then return end
 burst(sparks,d.To,palette.Red,18);shake(1.2)
end
function vfx.Mower(d)
 if not d.To then return end
 for i=0,6 do task.delay(i*.18,function() burst(puff,d.To+Vector3.new(i*19,0,0),C(170,205,120),8) end) end
 shake(.8)
end
function vfx.Place(d)
 burst(sparks,d.To,palette.Green,14);burst(puff,d.To,C(235,245,215),6)
end
remotes:WaitForChild("Vfx").OnClientEvent:Connect(function(d)
 if not fx or type(d)~="table" then return end
 local handler=vfx[d.Kind];if handler then handler(d) end
end)
remotes.UnitPlaced.OnClientEvent:Connect(function(d)
 if not fx or type(d)~="table" or d.Removed then return end
 local board=workspace:FindFirstChild("Boards") and workspace.Boards:FindFirstChild("MainBoard")
 local tile=board and board.Tiles:FindFirstChild(d.TileId)
 if tile then vfx.Place({To=tile.Position+Vector3.new(0,1,0)}) end
end)
player.CharacterAdded:Connect(function() if cameraMode=="Explore" then task.defer(function() cameraTo("Explore") end) end end)
cameraTo("Lobby")
-- Save data can take a few seconds to load, so retry briefly.
refreshCoins=function()
 for _=1,4 do
  local loaded,result=pcall(function() return remotes.GetPlayerData:InvokeServer() end)
  if loaded and result and result.success and result.playerData then coinsLabel.Text=tostring(result.playerData.Coins or 0).." COINS";return end
  task.wait(3)
 end
end
remotes.MatchEnded.OnClientEvent:Connect(function() task.delay(1,refreshCoins) end)
task.spawn(function()
 local ok,data=pcall(function() return remotes.GetSessionState:InvokeServer() end)
 if ok and data then updateMatch(data.Match);updateQueue(data.Lobby);balance=data.Aura or 0 end
 refreshCoins()
end)
