local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Grid = require(ReplicatedStorage.Shared.GridConfig)
local Units = require(ReplicatedStorage.Shared.UnitDefinitions)
local Enemies = require(ReplicatedStorage.Shared.EnemyDefinitions)
local MapBuilder = require(script.Parent.MapBuilder)
local Factory = require(script.Parent.ModelFactory)
local Environment = {}
local C, V = Color3.fromRGB, Vector3.new
local white = C(247,240,220)
local stone, moss, ink, gold = C(222,208,170),C(70,108,75),C(34,54,48),C(242,192,98)

local function part(parent,name,size,pos,color,material,shape)
	local p=Instance.new("Part")
	p.Name=name;p.Size=size;p.CFrame=CFrame.new(pos);p.Color=color
	p.Material=material or Enum.Material.SmoothPlastic
	p.Shape=shape or Enum.PartType.Block
	p.Anchored=true;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
	p.Parent=parent
	return p
end
local function sign(parent,text,pos,color,width)
	local anchor=part(parent,"Sign",V(.1,.1,.1),pos,ink)
	anchor.Transparency=1;anchor.CanCollide=false;anchor.CanQuery=false
	local gui=Instance.new("BillboardGui")
	gui.Size=UDim2.fromOffset(width or 250,42);gui.AlwaysOnTop=false;gui.MaxDistance=230;gui.Parent=anchor
	local label=Instance.new("TextLabel")
	label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1
	label.Font=Enum.Font.FredokaOne;label.Text=text;label.TextSize=24
	label.TextColor3=color or white;label.TextStrokeColor3=ink;label.TextStrokeTransparency=.3;label.Parent=gui
	return anchor
end
local function tree(parent,x,z,scale)
	local h=scale or 1
	part(parent,"Trunk",V(2.4,11,2.4)*h,V(x,5.5*h,z),C(112,79,53),Enum.Material.Wood)
	for _,d in ipairs({V(0,15,0),V(-3,12,0),V(3,12,1)}) do
		local p=part(parent,"Canopy",V(10,11,10)*h,V(x,0,z)+d*h,C(75+d.X*3,128+d.X*2,78),nil,Enum.PartType.Ball)
		p.CanCollide=false
	end
end
local function lamp(parent,x,z)
	part(parent,"LampPost",V(.55,9,.55),V(x,4.5,z),ink,Enum.Material.Metal)
	part(parent,"LanternCap",V(2.3,.45,2.3),V(x,10,z),ink)
	local bulb=part(parent,"Lantern",V(1.5,1.8,1.5),V(x,8.9,z),gold,Enum.Material.Neon)
	local light=Instance.new("PointLight");light.Color=gold;light.Brightness=1.1;light.Range=18;light.Shadows=true;light.Parent=bulb
end
local function gate(parent,x,title,sub,color,mode,role)
	local z=-31
	part(parent,"GateBase",V(22,.8,13),V(x,.6,z),stone,Enum.Material.Slate)
	for _,s in ipairs({-1,1}) do
		part(parent,"Pillar",V(3,13,3),V(x+s*9,7,z),ink,Enum.Material.Slate)
		part(parent,"PillarCap",V(4,.8,4),V(x+s*9,13.8,z),gold)
	end
	for i=0,10 do
		local a=i*math.pi/10
		local p=part(parent,"Arch",V(3.5,2.3,3),V(x+math.cos(a)*9,13+math.sin(a)*6,z),ink,Enum.Material.Slate)
		p.CFrame*=CFrame.Angles(0,0,a)
	end
	local portal=part(parent,"Portal",V(14,12,.35),V(x,7,z),color,Enum.Material.Neon)
	portal.Transparency=.68;portal.CanCollide=false;portal.CanQuery=false
	portal:SetAttribute("QueueMode",mode);portal:SetAttribute("QueueRole",role)
	local prompt=Instance.new("ProximityPrompt")
	prompt.ActionText="Join "..sub;prompt.ObjectText=title;prompt.MaxActivationDistance=16
	prompt.RequiresLineOfSight=false;prompt.Parent=portal
	sign(parent,title,V(x,27,z),color,270)
	sign(parent,sub,V(x,23.5,z),C(245,232,195),220)
end

function Environment.Build()
	if workspace:FindFirstChild("GardenEnvironment") then return end
	local scene=Instance.new("Model");scene.Name="GardenEnvironment";scene.Parent=workspace
	local previews=ReplicatedStorage:FindFirstChild("CharacterPreviews") or Instance.new("Folder")
	previews.Name="CharacterPreviews";previews.Parent=ReplicatedStorage
	for kind,definitions in pairs({Defenders=Units.List,Enemies=Enemies.List}) do
		local group=previews:FindFirstChild(kind) or Instance.new("Folder")
		group.Name=kind;group.Parent=previews
		for _,def in ipairs(definitions) do
			if not group:FindFirstChild(def.Id) then Factory.Create(def,kind,CFrame.identity).Parent=group end
		end
	end
	Lighting.ClockTime=16.4;Lighting.Brightness=2.5;Lighting.GlobalShadows=true
	Lighting.Ambient=C(92,103,113);Lighting.OutdoorAmbient=C(145,155,136)
	Lighting.EnvironmentDiffuseScale=.65;Lighting.EnvironmentSpecularScale=.65
	Lighting.ShadowSoftness=.3;Lighting.ExposureCompensation=.05
	for _,effect in ipairs(Lighting:GetChildren()) do
		if effect:IsA("PostEffect") or effect:IsA("Atmosphere") then effect:Destroy() end
	end
	local atmosphere=Instance.new("Atmosphere")
	atmosphere.Density=.24;atmosphere.Offset=.15;atmosphere.Color=C(216,232,217)
	atmosphere.Decay=C(158,179,170);atmosphere.Glare=.15;atmosphere.Haze=1.3;atmosphere.Parent=Lighting
	local bloom=Instance.new("BloomEffect");bloom.Name="GardenBloom"
	bloom.Intensity=.16;bloom.Size=28;bloom.Threshold=1.6;bloom.Parent=Lighting
	local grade=Instance.new("ColorCorrectionEffect");grade.Name="GardenGrade"
	grade.Contrast=.06;grade.Saturation=.12;grade.TintColor=C(255,247,228);grade.Parent=Lighting
	local rays=Instance.new("SunRaysEffect");rays.Intensity=.035;rays.Spread=.85;rays.Parent=Lighting
	local focus=Instance.new("DepthOfFieldEffect");focus.Name="LobbyFocus"
	focus.FarIntensity=.18;focus.FocusDistance=60;focus.InFocusRadius=55;focus.NearIntensity=0
	focus.Enabled=false;focus.Parent=Lighting -- the client turns this on while the lobby menu is open
	local terrain=workspace:FindFirstChildOfClass("Terrain")
	if terrain and not terrain:FindFirstChildOfClass("Clouds") then
		local clouds=Instance.new("Clouds");clouds.Cover=.52;clouds.Density=.62;clouds.Color=C(255,250,240);clouds.Parent=terrain
	end

	part(scene,"Meadow",V(560,4,420),V(-15,-3,0),C(101,141,83),Enum.Material.Grass)
	part(scene,"LobbyFoundation",V(148,1,118),V(-104,-.1,0),C(174,167,135),Enum.Material.Cobblestone)
	part(scene,"Plaza",V(137,.5,106),V(-104,.6,0),C(224,215,184),Enum.Material.Sandstone)
	part(scene,"GardenRunner",V(16,.15,88),V(-104,.94,0),C(165,184,139),Enum.Material.Grass)
	part(scene,"WalkToLawn",V(42,.5,14),V(-23,.2,28),stone,Enum.Material.Cobblestone)
	for _,x in ipairs({-169,-39}) do
		part(scene,"Planter",V(5,1.7,96),V(x,1.5,0),ink,Enum.Material.Slate)
		part(scene,"Hedge",V(4,4.5,95),V(x,4,0),moss,Enum.Material.Grass)
	end
	gate(scene,-146,"CO-OP","Defend together",C(124,221,164),"Coop","Defender")
	gate(scene,-104,"VERSUS","Defender",C(248,203,112),"Versus","Defender")
	gate(scene,-62,"VERSUS","Zombie commander",C(199,151,239),"Versus","Commander")
	sign(scene,"BRAINROT vs ZOMBIES",V(-104,34,-48),C(255,233,183),640)
	for _,x in ipairs({-164,-124,-84,-44}) do lamp(scene,x,17) end
	for _,x in ipairs({-175,-30}) do for _,z in ipairs({-57,55}) do tree(scene,x,z,1.2) end end
	-- Drifting pollen over the plaza and fireflies over the graveyard.
	local function drift(name,size,pos,color,rate,speed,light)
		local zone=part(scene,name,size,pos,white)
		zone.Transparency=1;zone.CanCollide=false;zone.CanQuery=false;zone.CanTouch=false
		local e=Instance.new("ParticleEmitter")
		e.Rate=rate;e.Lifetime=NumberRange.new(5,9);e.Speed=NumberRange.new(speed*.4,speed)
		e.SpreadAngle=Vector2.new(180,180);e.Color=ColorSequence.new(color)
		e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.2,.32),NumberSequenceKeypoint.new(1,0)})
		e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.25,.2),NumberSequenceKeypoint.new(1,1)})
		e.LightEmission=light;e.Acceleration=V(0,.25,0);e.RotSpeed=NumberRange.new(-40,40)
		e.Parent=zone
	end
	drift("Pollen",V(130,1,96),V(-104,9,0),C(255,244,190),9,1.2,.35)
	drift("Fireflies",V(30,1,88),V(156,5,0),C(190,255,150),6,.8,1)
	local spawn=Instance.new("SpawnLocation")
	spawn.Name="LobbySpawn";spawn.Anchored=true;spawn.Neutral=true;spawn.Duration=0
	spawn.Size=V(10,.4,10);spawn.CFrame=CFrame.new(-104,1.3,24)
	spawn.Transparency=1;spawn.Parent=scene
	for i,def in ipairs(Units.List) do
		local x=-160+(i-1)*16
		local podium=part(scene,"Podium_"..def.Id,V(1,10,10),V(x,1.3,43),ink,Enum.Material.Slate,Enum.PartType.Cylinder)
		podium.CFrame*=CFrame.Angles(0,0,math.pi/2)
		local model=Factory.Create(def,"Defenders",CFrame.new(x,4,43)*CFrame.Angles(0,math.pi/2,0))
		model.Name="Showcase_"..def.Id;model.Parent=scene
		sign(scene,def.Name,V(x,14.5,43),C(255,239,204),160)
	end

	local board=MapBuilder.Build()
	board.BaseWall.Transparency=1
	board.Baseplate.Color=C(78,115,68)
	board.SpawnEdge.Color=C(189,125,161);board.SpawnEdge.Transparency=.35
	local oldSpawn=board:FindFirstChild("MainSpawn");if oldSpawn then oldSpawn:Destroy() end
	for _,tile in ipairs(board.Tiles:GetChildren()) do
		local parity=(tile:GetAttribute("Lane")+tile:GetAttribute("Column"))%2
		tile.Color=parity==0 and C(136,177,91) or C(118,160,81)
		tile.Material=Enum.Material.Grass;tile.Size=V(Grid.CellSize-.35,.35,Grid.CellSize-.35)
	end
	for _,z in ipairs({-45,45}) do
		part(scene,"FenceRail",V(148,.65,.65),V(65,2.5,z),C(238,227,190),Enum.Material.Wood)
		part(scene,"FenceRail",V(148,.65,.65),V(65,4.5,z),C(238,227,190),Enum.Material.Wood)
		for x=-6,138,6 do
			part(scene,"Picket",V(.8,5.5,.8),V(x,2.8,z),C(244,233,202),Enum.Material.Wood)
		end
	end
	-- A warm greenhouse anchors the defended end of the lawn.
	part(scene,"Greenhouse",V(18,14,34),V(-16,7,-9),C(219,198,153),Enum.Material.Brick)
	part(scene,"Roof",V(23,2,39),V(-16,15,-9),C(78,112,94),Enum.Material.Slate)
	for _,z in ipairs({-20,-9,2}) do
		part(scene,"WindowFrame",V(.5,8,8),V(-6.7,9,z),ink)
		part(scene,"Window",V(.55,6.8,6.8),V(-6.35,9,z),C(175,217,210),Enum.Material.Glass).Transparency=.3
	end
	sign(scene,"DEFEND THE GARDEN",V(-8,22,-9),C(246,222,155),330)
	for lane=1,Grid.Lanes do
		sign(scene,tostring(lane),V(137,2,Grid.LaneToZ(lane)),C(255,220,173),48)
	end
	part(scene,"CemeteryPath",V(26,.4,87),V(150,.1,0),C(111,111,108),Enum.Material.Slate)
	for i=1,10 do
		local z=-39+(i-1)*8.5
		local tomb=part(scene,"Headstone",V(2.3,5,3.6),V(160,2.5,z),C(131,143,137),Enum.Material.Slate)
		tomb.CFrame*=CFrame.Angles(0,.08*(i%3),0)
		part(scene,"GraveInset",V(.15,.4,2),V(158.8,3.5,z),C(83,97,95))
	end
	for _,z in ipairs({-57,57}) do
		for _,x in ipairs({8,56,104,160}) do tree(scene,x,z,.8+(x%3)*.12) end
	end
	for i=1,16 do
		local x=-240+(i-1)*32
		part(scene,"DistantHill",V(95,48+(i%4)*9,80),V(x,-8,-135-(i%2)*25),C(114,149,108),nil,Enum.PartType.Ball)
	end
	return scene
end

return Environment
