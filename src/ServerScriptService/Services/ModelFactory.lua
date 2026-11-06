-- Art layer for the existing definitions. A named Model in ServerStorage >
-- MobModels > Defenders/Enemies overrides the built-in character of that name.
local ServerStorage = game:GetService("ServerStorage")
local Factory = {}
local C = Color3.fromRGB
local BUILT_IN_SCALE = 1.55
local white, dark, sole = C(247,240,220), C(27,36,36), C(238,232,207)

local function part(parent, name, size, pos, color, shape, angles, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(pos) * (angles or CFrame.identity)
	p.Color = color
	p.Shape = shape or Enum.PartType.Block
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local ball, cylinder = Enum.PartType.Ball, Enum.PartType.Cylinder
local upright = CFrame.Angles(0,0,math.pi/2)
local function v(x,y,z) return Vector3.new(x,y,z) end
local function eyes(m,x,y,z,direction)
	for _,side in ipairs({-1,1}) do
		part(m,"Eye",v(.28,.65,.6),v(x,y,z*side),white,ball)
		part(m,"Pupil",v(.16,.35,.29),v(x+direction*.16,y,z*side),dark,ball)
	end
end
local function shoes(m,color)
	for _,z in ipairs({-.9,.9}) do
		part(m,"Shoe",v(2,.65,1.1),v(.25,-1.45,z),color,ball)
		part(m,"Sole",v(2,.17,1.05),v(.25,-1.72,z),sole)
	end
end
local function cup(m,color,ninja)
	part(m,"Cup",v(2.7,2.7,2.7),v(0,2,0),color,cylinder,upright)
	part(m,"Rim",v(.22,2.9,2.9),v(0,3.45,0),white,cylinder,upright)
	part(m,"Coffee",v(.08,2.5,2.5),v(0,3.58,0),C(75,42,27),cylinder,upright)
	for _,y in ipairs({1.45,2.55}) do part(m,"Handle",v(.6,.45,1.5),v(0,y,-1.8),color) end
	part(m,"Handle",v(.6,1.5,.45),v(0,2,-2.4),color)
	eyes(m,1.37,2.2,.52,1)
	if ninja then
		part(m,"Headband",v(2.85,.45,2.85),v(0,2.65,0),C(192,64,68))
		part(m,"Mask",v(.2,.65,2),v(1.45,1.5,0),dark)
		for _,s in ipairs({-1,1}) do
			part(m,"Blade",v(.2,3.5,.35),v(-.5,.2,s*1.8),C(196,219,220),nil,CFrame.Angles(s*.5,0,.65))
		end
	else
		part(m,"Tutu",v(4.4,.65,4.4),v(0,.2,0),C(243,143,181),ball)
		part(m,"Waist",v(1.4,1.6,1.4),v(0,.7,0),C(250,180,202),ball)
	end
	for _,z in ipairs({-.65,.65}) do part(m,"Leg",v(.4,1.4,.4),v(0,-.8,z),color) end
	shoes(m,ninja and dark or C(227,114,163))
end

local builders = {}
builders.TungWarrior = function(m)
	local wood=C(153,98,54)
	part(m,"Log",v(5,2.65,2.65),v(0,1.3,0),wood,cylinder,upright,Enum.Material.Wood)
	part(m,"WoodRing",v(.15,2.4,2.4),v(0,3.86,0),C(210,166,100),cylinder,upright)
	for _,z in ipairs({-.8,.8}) do part(m,"Bark",v(.08,3.9,.2),v(1.34,1.4,z),C(109,66,37)) end
	eyes(m,1.4,2.5,.52,1)
	part(m,"Smile",v(.1,.16,.85),v(1.46,1.75,0),dark)
	for _,s in ipairs({-1,1}) do
		part(m,"Arm",v(.65,2,.65),v(.3,.6,s*1.9),wood,nil,CFrame.Angles(s*.3,0,0))
		part(m,"Leg",v(.7,1.7,.7),v(0,-1,s*.8),wood)
	end
	part(m,"Bat",v(4,.65,.65),v(1.4,1.6,2.4),C(184,131,72),cylinder,upright)
	shoes(m,C(80,53,35))
end
builders.TralalaShark = function(m)
	part(m,"Shark",v(6,2.9,3.1),v(0,.9,0),C(74,143,174),ball)
	part(m,"Belly",v(4.4,.8,2.6),v(.4,.05,0),white,ball)
	part(m,"Snout",v(2,1.4,2.4),v(2.6,.8,0),C(93,164,190),ball)
	part(m,"Fin",v(2,2.5,.4),v(-.5,2.5,0),C(50,106,143),nil,CFrame.Angles(0,0,-.35))
	part(m,"Tail",v(1,3.4,2),v(-3,.9,0),C(50,106,143),ball)
	for _,s in ipairs({-1,1}) do
		part(m,"Eye",v(.65,.65,.2),v(1.8,1.6,s*1.45),white,ball)
		part(m,"Pupil",v(.28,.32,.12),v(1.98,1.6,s*1.56),dark,ball)
		part(m,"Flipper",v(2,.3,1.8),v(-.4,.2,s*1.8),C(50,106,143),ball)
	end
	for _,z in ipairs({-.65,0,.65}) do part(m,"Tooth",v(.35,.45,.3),v(3.25,.3,z),white) end
	shoes(m,C(39,112,242))
end
builders.BananaGangster = function(m)
	for i=1,3 do
		part(m,"Banana",v(1.7,2.5,1.7),v((i-2)^2*.4,i*1.35-.5,0),C(246,206,58),ball,CFrame.Angles(0,0,(i-2)*.25))
	end
	part(m,"Stem",v(.55,.9,.55),v(.45,4.8,0),C(99,77,42))
	part(m,"HatBrim",v(.25,3,3),v(.2,4.25,0),dark,cylinder,upright)
	part(m,"Hat",v(1.1,2,2),v(.2,4.8,0),dark,cylinder,upright)
	part(m,"Sunglasses",v(.25,.5,1.8),v(1.1,2.6,0),dark)
	part(m,"Weapon",v(2.5,.45,.5),v(1.6,.4,1.2),C(71,79,82))
	shoes(m,dark)
end
builders.CappuccinoBallerina = function(m) cup(m,C(243,223,190),false) end
builders.EspressoNinja = function(m) cup(m,C(94,68,56),true) end
builders.ScreamingTestSubject = function(m)
	local glass=part(m,"Glass",v(5,3,3),v(0,1.1,0),C(134,231,224),cylinder,upright,Enum.Material.Glass)
	glass.Transparency=.55
	part(m,"Subject",v(1.9,3.5,1.9),v(0,.9,0),C(156,220,95),ball)
	for _,y in ipairs({-1.5,3.7}) do part(m,"Cap",v(.4,3.3,3.3),v(0,y,0),C(84,112,131),cylinder,upright,Enum.Material.Metal) end
	eyes(m,1,2.1,.45,1)
	part(m,"Scream",v(.2,.9,.7),v(1.08,1.1,0),dark,ball)
	for i=1,3 do part(m,"Bubble",v(.4,.4,.4),v(-.5,i-.7,.8),C(205,255,166),ball,nil,Enum.Material.Neon) end
end
builders.CrocodileBomber = function(m)
	local green=C(92,139,82)
	part(m,"Fuselage",v(7,2.1,2.6),v(0,1,0),green,ball)
	part(m,"Snout",v(3.8,1.3,2.7),v(3.2,.8,0),green,ball)
	part(m,"Jaw",v(3.5,.4,2.4),v(3.2,.1,0),C(181,189,121))
	part(m,"Wings",v(2.4,.35,9),v(-.2,1.1,0),C(80,100,76))
	part(m,"Tail",v(2,.4,4.6),v(-3.6,1.2,0),green)
	for _,s in ipairs({-1,1}) do
		part(m,"Eye",v(.7,.7,.7),v(2.2,1.8,s*.9),white,ball)
		part(m,"Pupil",v(.22,.35,.4),v(2.5,1.9,s*.96),dark,ball)
		part(m,"Engine",v(2.4,1.1,1.1),v(.2,.8,s*3),C(65,78,73),cylinder)
		part(m,"Propeller",v(.18,2.8,.25),v(1.5,.8,s*3),C(211,218,204))
		for i=1,4 do part(m,"Tooth",v(.25,.38,.22),v(1.8+i*.65,.38,s*1.2),white) end
	end
end
builders.BombardinoBird = function(m)
	part(m,"Bird",v(3.5,4,3.5),v(0,1,0),C(205,89,58),ball)
	part(m,"Belly",v(.3,2.4,2.4),v(1.65,.7,0),C(248,198,121),ball)
	part(m,"Head",v(2.3,2.3,2.3),v(.4,3,0),C(224,114,64),ball)
	part(m,"Beak",v(1.6,.65,.8),v(2,2.8,0),C(250,201,72),ball)
	eyes(m,1.45,3.35,.53,1)
	for _,s in ipairs({-1,1}) do part(m,"Wing",v(3,.6,2),v(-.4,1.5,s*2),C(126,65,55),ball,CFrame.Angles(s*.4,0,0)) end
	part(m,"Bomb",v(2,2,2),v(.2,-1,0),C(58,67,69),ball,nil,Enum.Material.Metal)
	part(m,"Fuse",v(.2,.7,.2),v(.2,0,0),C(244,171,62),nil,nil,Enum.Material.Neon)
end

local function zombie(m,def)
	local brute,imp=def.Id=="Brute",def.Id=="SwarmImp"
	local k=brute and 1.35 or imp and .65 or 1
	local skin=imp and C(174,187,85) or brute and C(125,142,135) or C(133,170,132)
	local coat=def.Id=="Sprinter" and C(202,101,70) or brute and C(77,83,108) or C(95,102,86)
	local function p(name,size,pos,color,shape,angles)
		return part(m,name,size*k,(pos+v(0,1.8,0))*k-v(0,1.8,0),color,shape,angles)
	end
	p("Jacket",v(2.2,2.6,2.6),v(0,.8,0),coat)
	p("Shirt",v(.18,2.1,1.4),v(-1.15,.85,0),C(217,209,173))
	p("Tie",v(.24,1.5,.35),v(-1.27,1,0),C(155,67,61))
	p("Head",v(2.3,2.2,2.3),v(-.15,3.1,0),skin,ball)
	for _,s in ipairs({-1,1}) do
		p("Eye",v(.3,.65,.6),v(-1.28,3.35,s*.5),white,ball)
		p("Pupil",v(.17,.32,.3),v(-1.47,3.35,s*.5),C(227,138,60),ball)
		p("Arm",v(2.5,.75,.75),v(-1.2,1.1,s*1.65),skin,nil,CFrame.Angles(0,s*.12,0))
		p("Sleeve",v(1.1,.86,.86),v(-.35,1.1,s*1.65),coat)
		p("Leg",v(.85,1.9,.85),v(.15,-1,s*.72),C(67,77,76))
		p("Boot",v(1.6,.65,1),v(-.2,-1.75,s*.72),dark)
	end
	p("Mouth",v(.16,.45,1.2),v(-1.3,2.6,0),dark)
	for _,z in ipairs({-.35,.1,.45}) do p("Tooth",v(.2,.2,.2),v(-1.4,2.73,z),white) end
	if brute then
		for _,s in ipairs({-1,1}) do p("Armor",v(2.2,1.2,1),v(.2,2,s*1.9),C(92,101,111),ball) end
	elseif imp then
		for _,s in ipairs({-1,1}) do p("Horn",v(.55,1.4,.55),v(0,4.4,s*.8),C(222,204,133),nil,CFrame.Angles(s*.35,0,0)) end
	elseif def.Id=="Sprinter" then
		p("Headband",v(2.35,.35,2.35),v(-.15,3.65,0),C(236,197,104))
	end
end

local function imported(def,kind)
	local bank=ServerStorage:FindFirstChild("MobModels")
	local group=bank and bank:FindFirstChild(kind)
	local template=group and (group:FindFirstChild(def.Id) or group:FindFirstChild(def.Name))
	if not template or not template:IsA("Model") or not template:FindFirstChildWhichIsA("BasePart",true) then return end
	local model=template:Clone()
	for _,obj in ipairs(model:GetDescendants()) do
		if obj:IsA("LuaSourceContainer") or obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then obj:Destroy()
		elseif obj:IsA("BasePart") then obj.Anchored=true;obj.CanCollide=false;obj.CanTouch=false;obj.CanQuery=false end
	end
	-- Roblox models face -Z by convention. Turn that front toward the enemy
	-- (defenders look down the lawn at +X, zombies walk toward -X). A template
	-- can override this with a numeric "FacingYaw" attribute in degrees.
	local yaw=template:GetAttribute("FacingYaw")
	yaw=type(yaw)=="number" and math.rad(yaw) or (kind=="Enemies" and math.pi/2 or -math.pi/2)
	model:PivotTo(CFrame.Angles(0,yaw,0)*CFrame.new(-model:GetPivot().Position)*model:GetPivot())
	local _,size=model:GetBoundingBox()
	local scale=math.min(8/math.max(size.X,size.Z,.1),8/math.max(size.Y,.1))
	model:ScaleTo(model:GetScale()*scale)
	local box,newSize=model:GetBoundingBox()
	model:PivotTo(CFrame.new(0,newSize.Y/2-1.8,0)*box:Inverse()*model:GetPivot())
	return model
end

function Factory.Create(def,kind,origin)
	local model=Instance.new("Model")
	model.Name=def.Id
	local body=part(model,"Body",v(1,1,1),v(0,0,0),dark)
	body.Transparency=1
	model.PrimaryPart=body
	local visual=imported(def,kind) or Instance.new("Model")
	if not visual.Parent and #visual:GetChildren()==0 then
		if kind=="Enemies" then zombie(visual,def) else (builders[def.Id] or builders.TungWarrior)(visual) end
		-- The built-in characters are authored small; scale them to read well on
		-- 16-stud lawn tiles while keeping their feet on the ground (y = -1.8).
		visual.WorldPivot=CFrame.identity
		visual:ScaleTo(BUILT_IN_SCALE)
		visual:PivotTo(CFrame.new(0,1.8*(BUILT_IN_SCALE-1),0))
	end
	visual.Name="Visual"
	visual.Parent=model
	-- Soft contact shadow so every mob sits on the lawn instead of floating.
	local shadow=part(model,"GroundShadow",v(.1,6.4,6.4),v(0,-1.72,0),C(18,30,22),cylinder,upright)
	shadow.Transparency=.62;shadow.CastShadow=false
	if kind=="Defenders" then
		local rarity={Common=C(176,214,150),Rare=C(120,190,255),Epic=C(205,140,255),Legendary=C(255,206,96)}
		local ring=part(model,"RarityRing",v(.08,7.6,7.6),v(0,-1.76,0),rarity[def.Rarity or "Common"] or rarity.Common,cylinder,upright,Enum.Material.Neon)
		ring.Transparency=.55;ring.CastShadow=false
	end
	model:SetAttribute("Archetype",def.Id)
	model:PivotTo(origin)
	return model
end

return Factory
