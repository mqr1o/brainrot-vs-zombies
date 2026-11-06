-- One lawn per server, with explicit queues and server-owned round membership.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local RS=game:GetService("ReplicatedStorage")
local Config=require(RS.Shared.MatchConfig)
local Versus=require(RS.Shared.VersusConfig)
local Enemies=require(RS.Shared.EnemyDefinitions)
local Grid=require(RS.Shared.GridConfig)
local Net=require(RS.Modules.Net)
local State=require(script.Parent.RoundState)
local Waves=require(script.Parent.WaveService)
local Placement=require(script.Parent.PlacementService)
local Economy=require(script.Parent.EconomyService)
local Data=require(script.Parent.PlayerDataService)
local Match={}
local queues,sendTimes={},{}
local phase,mode,wave,health,remaining="Lobby","Coop",0,Config.StartingBaseHealth,0
local forfeit=nil
local startedAt=0 -- os.clock() when the current round went live
local serial=0
-- Studio-only practice: set Workspace attribute SoloVersus=true and a lone
-- player can queue either versus side; a bot (UserId -1) takes the other seat.
local BOT_ID=-1
local function soloVersus() return RunService:IsStudio() and workspace:GetAttribute("SoloVersus")==true end
local function tell(player,message)
 Net.FireClient("ActionFeedback",player,{Success=false,Message=message})
end
local function roster()
 local list={}
 for id,role in pairs(State.Participants) do
  local p=Players:GetPlayerByUserId(id)
  if p then table.insert(list,{UserId=id,Name=p.DisplayName,Role=role}) end
 end
 return list
end
local function snapshot()
 return {State=phase,Mode=mode,Wave=wave,TotalWaves=Config.TotalWaves,
  BaseHealth=health,MaxBaseHealth=Config.StartingBaseHealth,Remaining=remaining,
  Participants=roster(),EnemyCount=Waves.GetEnemyCount()}
end
local function lobby()
 local counts={Coop=0,Defender=0,Commander=0}
 for p,q in pairs(queues) do
  if p.Parent then
   local key=q.Mode=="Coop" and "Coop" or q.Role
   counts[key]+=1
  end
 end
 return counts
end
local function broadcast()
 Net.FireAllClients("MatchStateUpdated",snapshot())
 Net.FireAllClients("LobbyUpdated",lobby())
end
local function moveCharacter(player)
 local role=player:GetAttribute("MatchRole")
 local pos=role=="Defender" and Vector3.new(15,4,37)
  or role=="Commander" and Vector3.new(146,4,37) or Vector3.new(-104,4,24)
 if player.Character then player.Character:PivotTo(CFrame.new(pos)) end
end
local function setRole(player,role)
 player:SetAttribute("MatchRole",role)
 moveCharacter(player)
end
local function queue(player,payload)
 if type(payload)~="table" then return end
 if State.Participants[player.UserId] then tell(player,"Leave your current round before joining another queue.");return end
 if payload.Mode~="Coop" and payload.Mode~="Versus" then return end
 local role=payload.Mode=="Coop" and "Defender" or payload.Role
 if role~="Defender" and role~="Commander" then return end
 serial+=1
 queues[player]={Mode=payload.Mode,Role=role,Order=serial}
 player:SetAttribute("QueueMode",payload.Mode)
 player:SetAttribute("QueueRole",role)
 Net.FireClient("ActionFeedback",player,{Success=true,Message=payload.Mode=="Coop" and "Co-op ready. Your round starts shortly." or "Queued for versus. Waiting for an opponent."})
 broadcast()
end
local function removeQueue(player)
 queues[player]=nil
 player:SetAttribute("QueueMode",nil);player:SetAttribute("QueueRole",nil)
end
local function leave(player)
 removeQueue(player)
 local role=State.Participants[player.UserId]
 if role then
  State.Participants[player.UserId]=nil
  if mode=="Versus" then forfeit=role=="Defender" and "Commander" or "Defender" end
  -- A departed co-op player cannot leave unattended defenses earning rewards.
  local toRemove={}
  for tile,u in pairs(Placement.GetAllUnits()) do
   if u.OwnerUserId==player.UserId then table.insert(toRemove,tile) end
  end
  for _,tile in ipairs(toRemove) do Placement.DestroyUnit(tile) end
 end
 -- Only send people home who were actually on the lawn; cancelling a queue
 -- while exploring the lobby shouldn't teleport you back to spawn.
 if role or player:GetAttribute("MatchRole")~="Lobby" then
  setRole(player,"Lobby")
  if player.Parent then Net.FireClient("ActionFeedback",player,{Success=true,Message=mode=="Versus" and "You left the match. Your opponent takes the win." or "You left the round."}) end
 end
 broadcast()
end
local function candidates()
 local coop,defenders,commanders={},{},{}
 for player,q in pairs(queues) do
  if player.Parent then
   local target=q.Mode=="Coop" and coop or q.Role=="Defender" and defenders or commanders
   table.insert(target,{Player=player,Order=q.Order})
  end
 end
 for _,list in ipairs({coop,defenders,commanders}) do table.sort(list,function(a,b) return a.Order<b.Order end) end
 if #defenders>0 and #commanders>0 then
  return "Versus",{[defenders[1].Player.UserId]="Defender",[commanders[1].Player.UserId]="Commander"}
 end
 if soloVersus() then
  if #defenders>0 then return "Versus",{[defenders[1].Player.UserId]="Defender",[BOT_ID]="Commander"} end
  if #commanders>0 then return "Versus",{[commanders[1].Player.UserId]="Commander",[BOT_ID]="Defender"} end
 end
 if #coop>0 then
  local members={}
  for _,entry in ipairs(coop) do members[entry.Player.UserId]="Defender" end
  return "Coop",members
 end
end
local function hasBothRoles()
 local defender,commander=false,false
 for _,role in pairs(State.Participants) do
  defender=defender or role=="Defender";commander=commander or role=="Commander"
 end
 return defender and commander
end
local function finish(winner,aborted)
 State.Active=false;State.Generation+=1
 phase="Ended";remaining=0
 Waves.ClearBoard()
 local members=roster()
 for _,entry in ipairs(members) do
  local player=Players:GetPlayerByUserId(entry.UserId)
  if player then
   local won=entry.Role==winner
   local coins=aborted and 0 or won and Config.CoinsOnVictory or math.max(0,wave-1)*Config.CoinsOnDefeatPerWaveSurvived
   -- A versus match decided by an early forfeit pays nothing, so a second
   -- account can't be used to farm instant wins.
   if mode=="Versus" and os.clock()-startedAt<45 then coins=0 end
   local data=Data.Get(player)
   if data and not aborted then
    data.Coins=(data.Coins or 0)+coins
    local stats=data.Statistics
    stats.MatchesPlayed=(stats.MatchesPlayed or 0)+1
    if won then stats.Victories=(stats.Victories or 0)+1 end
    stats.HighestWave=math.max(stats.HighestWave or 0,wave)
    Data.MarkDirty(player)
   end
   Net.FireClient("MatchEnded",player,{Result=aborted and "Cancelled" or won and "Victory" or "Defeat",Winner=winner,Rewards={Coins=coins},WaveReached=wave})
  end
 end
 broadcast()
 task.wait(aborted and 2 or 7)
 Placement.ClearBoard()
 for _,entry in ipairs(members) do
  local player=Players:GetPlayerByUserId(entry.UserId)
  if player then setRole(player,"Lobby") end
 end
 State.Participants={};sendTimes={};phase="Lobby";wave=0;remaining=0
 broadcast()
end
local function runRound(roundMode,members)
 mode=roundMode;State.Mode=mode;State.Participants=members
 State.Generation+=1;State.Active=false
 health=Config.StartingBaseHealth;wave=0;forfeit=nil;sendTimes={}
 Waves.ClearBoard();Placement.ClearBoard()
 for id,role in pairs(members) do
  local player=Players:GetPlayerByUserId(id)
  if player then
   removeQueue(player);setRole(player,role);Economy.ResetPlayer(player)
   if role=="Commander" then Economy.Set(player,Versus.StartingDread) end
  end
 end
 phase="Countdown"
 for i=Versus.Countdown,1,-1 do
  remaining=i;broadcast();task.wait(1)
  if next(State.Participants)==nil or (mode=="Versus" and not hasBothRoles()) then finish(nil,true);return end
 end
 phase="InProgress";State.Active=true;startedAt=os.clock()
 if mode=="Versus" then
  wave=1;remaining=Versus.Duration
  if members[BOT_ID]=="Commander" then
   -- Practice commander: same Dread income, costs and caps as a real player.
   local generation=State.Generation
   task.spawn(function()
    local dread,last=Versus.StartingDread,{}
    while State.Active and State.Generation==generation do
     task.wait(1)
     dread=math.min(Versus.MaxDread,dread+Versus.DreadPerSecond)
     local options={}
     for id,def in pairs(Versus.Enemies) do
      if def.Cost<=dread and os.clock()-(last[id] or -math.huge)>=def.Cooldown then table.insert(options,id) end
     end
     if #options>0 and math.random()<.45 then
      local id=options[math.random(#options)]
      local count=Enemies.ById[id].SpawnGroupSize or 1
      if Waves.GetEnemyCount()+count<=Versus.MaxEnemies then
       dread-=Versus.Enemies[id].Cost;last[id]=os.clock()
       local lane=math.random(1,Grid.Lanes)
       for _=1,count do Waves.SpawnEnemy(id,lane) end
      end
     end
    end
   end)
  end
  while remaining>0 and health>0 and not forfeit and hasBothRoles() do task.wait(1);remaining-=1;broadcast() end
  local winner=forfeit or (health<=0 and "Commander" or "Defender")
  finish(winner,false)
 else
  local generation=State.Generation
  task.spawn(function()
   for n=1,Config.TotalWaves do
    if not State.Active or State.Generation~=generation then return end
    wave=n;broadcast();Waves.RunWave(n)
    if not State.Active or State.Generation~=generation or health<=0 then return end
    for i=Config.InterWaveDelay,1,-1 do
     if not State.Active or State.Generation~=generation then return end
     remaining=i;task.wait(1)
    end
    remaining=0
   end
   if State.Generation==generation then State.Active=false end
  end)
  while State.Active and health>0 and next(State.Participants) do task.wait(1);broadcast() end
  finish(health>0 and wave==Config.TotalWaves and "Defender" or "Commander",next(State.Participants)==nil)
 end
end
local function sendEnemy(player,payload)
 if not State.IsCommander(player) or type(payload)~="table" then return end
 local id,lane=payload.EnemyId,payload.Lane
 local def=type(id)=="string" and Versus.Enemies[id]
 if not def or type(lane)~="number" or lane~=lane or lane%1~=0 or lane<1 or lane>Grid.Lanes then return end
 local now=os.clock();local times=sendTimes[player.UserId] or {};sendTimes[player.UserId]=times
 if now-(times.Any or -math.huge)<Versus.SendCooldown or now-(times[id] or -math.huge)<def.Cooldown then tell(player,"That squad is still recharging.");return end
 local count=Enemies.ById[id].SpawnGroupSize or 1
 if Waves.GetEnemyCount()+count>Versus.MaxEnemies then tell(player,"Your army is at its limit. Wait for room on the lawn.");return end
 if not Economy.Spend(player,def.Cost) then tell(player,"You need more Dread.");return end
 times.Any=now;times[id]=now
 for _=1,count do Waves.SpawnEnemy(id,lane) end
 Net.FireClient("ActionFeedback",player,{Success=true,Message="Sent to lane "..lane,EnemyId=id,Cooldown=def.Cooldown})
end
function Match.Init()
 Waves.SetBaseDamageCallback(function(amount) if State.Active then health=math.max(0,health-amount) end end)
 Net.OnEvent("RequestQueue",queue)
 Net.OnEvent("RequestLeave",leave)
 Net.OnEvent("RequestSendEnemy",sendEnemy)
 Net.OnInvoke("GetSessionState",function(player)
  return {Match=snapshot(),Lobby=lobby(),Aura=Economy.Get(player)}
 end)
 local function added(player)
  player:SetAttribute("MatchRole","Lobby")
  player.CharacterAdded:Connect(function() task.defer(moveCharacter,player) end)
  if player.Character then moveCharacter(player) end
 end
 Players.PlayerAdded:Connect(added)
 Players.PlayerRemoving:Connect(function(player) leave(player);Net.CleanupPlayer(player);sendTimes[player.UserId]=nil end)
 for _,player in ipairs(Players:GetPlayers()) do added(player) end
 local scene=workspace:FindFirstChild("GardenEnvironment")
 if scene then
  for _,obj in ipairs(scene:GetDescendants()) do
   if obj:IsA("ProximityPrompt") and obj.Parent:GetAttribute("QueueMode") then
    obj.Triggered:Connect(function(player)
     queue(player,{Mode=obj.Parent:GetAttribute("QueueMode"),Role=obj.Parent:GetAttribute("QueueRole")})
    end)
   end
  end
 end
 task.spawn(function()
  while true do
   task.wait(1)
   if State.Active then
    for id,role in pairs(State.Participants) do
     local player=Players:GetPlayerByUserId(id)
     if player then
      if role=="Commander" then Economy.Set(player,math.min(Versus.MaxDread,Economy.Get(player)+Versus.DreadPerSecond))
      else Economy.Add(player,Config.AuraRegenPerSecond) end
     end
    end
   end
  end
 end)
 task.spawn(function()
  while true do
   task.wait(1)
   local nextMode,nextMembers=candidates()
   if nextMode then
    local ok,err=pcall(runRound,nextMode,nextMembers)
    if not ok then
     warn("[Match] Round stopped: "..tostring(err));finish(nil,true)
    end
   end
  end
 end)
end
return Match
