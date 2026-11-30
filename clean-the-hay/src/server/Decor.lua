-- Bedroom set dressing + lighting, built from code. Returns blocked rects so hay never spawns inside furniture.
-- Room space: hay area x,z in [-w/2, w/2] x [-d/2, d/2]; landing z in [d/2, d/2 + landing]. Floor top at y = 0.05.
local Lighting = game:GetService("Lighting")

local Decor = {}

local C = {
	wall = Color3.fromRGB(250, 214, 226),
	wainscot = Color3.fromRGB(232, 178, 200),
	trim = Color3.fromRGB(255, 250, 245),
	wood = Color3.fromRGB(150, 102, 70),
	woodDark = Color3.fromRGB(110, 72, 50),
	pink = Color3.fromRGB(255, 150, 196),
	lilac = Color3.fromRGB(180, 150, 235),
	mint = Color3.fromRGB(150, 225, 200),
	white = Color3.fromRGB(255, 252, 248),
	sky = Color3.fromRGB(170, 225, 255),
}

local function part(props, parent)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function cyl(props, parent)
	-- Cylinder axis is the part's X axis; rotate so it stands upright.
	local p = part(props, parent)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function upright(pos)
	return CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
end

local function walls(model, w, d, landing, H)
	local totalD = d + landing
	local zMid = landing / 2
	local specs = {
		{ "WallBack", Vector3.new(w + 2, H, 1), Vector3.new(0, H / 2, -d / 2 - 0.5), Vector3.new(0, 0, 1) },
		{ "WallFront", Vector3.new(w + 2, H, 1), Vector3.new(0, H / 2, d / 2 + landing + 0.5), Vector3.new(0, 0, -1) },
		{ "WallLeft", Vector3.new(1, H, totalD + 2), Vector3.new(-w / 2 - 0.5, H / 2, zMid), Vector3.new(1, 0, 0) },
		{ "WallRight", Vector3.new(1, H, totalD + 2), Vector3.new(w / 2 + 0.5, H / 2, zMid), Vector3.new(-1, 0, 0) },
	}
	for _, s in specs do
		local name, size, pos, inward = s[1], s[2], s[3], s[4]
		part({ Name = name, Size = size, Position = pos, Color = C.wall }, model)
		-- two-tone: wainscot panel, chair rail, baseboard (each a hair in front of the wall)
		local thin = Vector3.new(math.abs(inward.X) > 0 and 0.2 or size.X - 2, 0, math.abs(inward.Z) > 0 and 0.2 or size.Z - 2)
		local face = pos + inward * 0.55
		part({ Name = "Wainscot", Size = thin + Vector3.new(0, 4, 0), Position = Vector3.new(face.X, 2, face.Z), Color = C.wainscot, CanCollide = false }, model)
		part({ Name = "Rail", Size = thin + Vector3.new(0, 0.35, 0) + Vector3.new(math.abs(inward.X) * 0.2, 0, math.abs(inward.Z) * 0.2),
			Position = Vector3.new(face.X, 4.1, face.Z) + inward * 0.1, Color = C.trim, CanCollide = false }, model)
		part({ Name = "Baseboard", Size = thin + Vector3.new(0, 0.6, 0) + Vector3.new(math.abs(inward.X) * 0.2, 0, math.abs(inward.Z) * 0.2),
			Position = Vector3.new(face.X, 0.35, face.Z) + inward * 0.1, Color = C.trim, CanCollide = false }, model)
	end
end

local function window(model, d, H)
	local z = -d / 2 + 0.06
	part({ Name = "WindowFrame", Size = Vector3.new(11, 7, 0.3), Position = Vector3.new(0, 8, z), Color = C.trim, CanCollide = false }, model)
	local glass = part({ Name = "WindowGlass", Size = Vector3.new(10, 6, 0.3), Position = Vector3.new(0, 8, z + 0.05),
		Color = C.sky, Material = Enum.Material.Neon, Transparency = 0.15, CanCollide = false }, model)
	part({ Name = "Mullion", Size = Vector3.new(0.3, 6, 0.35), Position = Vector3.new(0, 8, z + 0.1), Color = C.trim, CanCollide = false }, model)
	part({ Name = "Mullion", Size = Vector3.new(10, 0.3, 0.35), Position = Vector3.new(0, 8, z + 0.1), Color = C.trim, CanCollide = false }, model)
	part({ Name = "Sill", Size = Vector3.new(12, 0.4, 1.2), Position = Vector3.new(0, 4.6, z + 0.5), Color = C.trim, CanCollide = false }, model)
	for _, x in { -7, 7 } do
		part({ Name = "Curtain", Size = Vector3.new(2.4, 8.5, 0.3), Position = Vector3.new(x, 7.6, z + 0.4), Color = C.pink, Material = Enum.Material.Fabric, CanCollide = false }, model)
	end
	part({ Name = "CurtainRod", Size = Vector3.new(17, 0.25, 0.25), Position = Vector3.new(0, 12, z + 0.5), Color = C.woodDark, CanCollide = false }, model)
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Back -- toward +Z, into the room
	light.Angle = 70
	light.Range = 28
	light.Brightness = 2.2
	light.Color = Color3.fromRGB(255, 240, 210)
	light.Shadows = true
	light.Parent = glass
end

local function bed(model, w, d)
	local x0, z0 = -w / 2 + 4, -d / 2 + 6 -- centre of an 8 x 12 footprint against the back-left corner
	part({ Name = "BedFrame", Size = Vector3.new(8, 1.4, 12), Position = Vector3.new(x0, 0.75, z0), Color = C.wood, Material = Enum.Material.Wood }, model)
	part({ Name = "Mattress", Size = Vector3.new(7.6, 1.2, 11.4), Position = Vector3.new(x0, 2, z0), Color = C.white, Material = Enum.Material.Fabric }, model)
	part({ Name = "Blanket", Size = Vector3.new(8, 0.5, 7.5), Position = Vector3.new(x0, 2.7, z0 + 1.9), Color = C.lilac, Material = Enum.Material.Fabric }, model)
	part({ Name = "BlanketFold", Size = Vector3.new(8, 0.6, 1), Position = Vector3.new(x0, 2.9, z0 - 1.6), Color = C.white, Material = Enum.Material.Fabric }, model)
	part({ Name = "Pillow", Size = Vector3.new(5.5, 0.9, 2.2), Position = Vector3.new(x0, 3, z0 - 4.3), Color = C.pink, Material = Enum.Material.Fabric }, model)
	part({ Name = "Headboard", Size = Vector3.new(8.4, 5.5, 0.6), Position = Vector3.new(x0, 2.75, -d / 2 + 0.3), Color = C.woodDark, Material = Enum.Material.Wood }, model)
	part({ Name = "HeadboardPad", Size = Vector3.new(7, 3, 0.3), Position = Vector3.new(x0, 4, -d / 2 + 0.7), Color = C.pink, Material = Enum.Material.Fabric }, model)
	-- Nightstand + lamp
	local nx, nz = x0 + 5.5, -d / 2 + 1.5
	part({ Name = "Nightstand", Size = Vector3.new(2.6, 2.6, 2.6), Position = Vector3.new(nx, 1.35, nz), Color = C.white }, model)
	part({ Name = "Drawer", Size = Vector3.new(2.2, 0.8, 0.1), Position = Vector3.new(nx, 1.6, nz + 1.32), Color = C.mint }, model)
	cyl({ Name = "LampBase", Size = Vector3.new(1.2, 0.6, 0.6), CFrame = upright(Vector3.new(nx, 3.2, nz)), Color = C.woodDark }, model)
	local shade = cyl({ Name = "LampShade", Size = Vector3.new(1.2, 1.6, 1.6), CFrame = upright(Vector3.new(nx, 4.3, nz)),
		Color = Color3.fromRGB(255, 230, 170), Material = Enum.Material.Neon, Transparency = 0.1 }, model)
	local pl = Instance.new("PointLight")
	pl.Range = 14
	pl.Brightness = 1.4
	pl.Color = Color3.fromRGB(255, 200, 140)
	pl.Shadows = true
	pl.Parent = shade
	return {
		{ -w / 2, -w / 2 + 8, -d / 2, -d / 2 + 12 },
		{ nx - 1.4, nx + 1.4, -d / 2, nz + 1.4 },
	}
end

local function dresser(model, w, d)
	local x, z = w / 2 - 3, -d / 2 + 1.5
	part({ Name = "Dresser", Size = Vector3.new(6, 5, 3), Position = Vector3.new(x, 2.55, z), Color = C.white }, model)
	for k = 0, 2 do
		part({ Name = "DresserDrawer", Size = Vector3.new(5.4, 1.2, 0.1), Position = Vector3.new(x, 1 + k * 1.55, z + 1.52), Color = C.mint }, model)
		part({ Name = "Knob", Size = Vector3.new(0.4, 0.4, 0.2), Position = Vector3.new(x, 1 + k * 1.55, z + 1.6), Color = C.woodDark }, model)
	end
	part({ Name = "Mirror", Size = Vector3.new(3.6, 4, 0.2), Position = Vector3.new(x, 7.2, -d / 2 + 0.15), Color = Color3.fromRGB(200, 230, 245),
		Material = Enum.Material.Glass, Reflectance = 0.4 }, model)
	part({ Name = "MirrorFrame", Size = Vector3.new(4.2, 4.6, 0.15), Position = Vector3.new(x, 7.2, -d / 2 + 0.07), Color = C.pink }, model)
	cyl({ Name = "Pot", Size = Vector3.new(1, 1, 1), CFrame = upright(Vector3.new(x + 1.8, 5.6, z)), Color = Color3.fromRGB(230, 140, 110) }, model)
	local leaves = part({ Name = "Plant", Size = Vector3.new(1.6, 1.6, 1.6), Position = Vector3.new(x + 1.8, 6.6, z), Color = Color3.fromRGB(110, 190, 110),
		Material = Enum.Material.Grass, Shape = Enum.PartType.Ball }, model)
	leaves.CanCollide = false
	return { { w / 2 - 6, w / 2, -d / 2, -d / 2 + 3 } }
end

local function desk(model, w)
	local x = w / 2 - 1.75
	part({ Name = "DeskTop", Size = Vector3.new(3.5, 0.4, 7), Position = Vector3.new(x, 3, 0), Color = C.wood, Material = Enum.Material.Wood }, model)
	for _, dz in { -3.2, 3.2 } do
		part({ Name = "DeskLeg", Size = Vector3.new(3.2, 2.8, 0.4), Position = Vector3.new(x, 1.45, dz), Color = C.white }, model)
	end
	part({ Name = "Laptop", Size = Vector3.new(1.6, 0.12, 2.2), Position = Vector3.new(x - 0.2, 3.26, 0), Color = Color3.fromRGB(200, 200, 210) }, model)
	local screen = part({ Name = "LaptopScreen", Size = Vector3.new(0.12, 1.5, 2.2), CFrame = CFrame.new(x + 0.65, 3.95, 0) * CFrame.Angles(0, 0, math.rad(-12)),
		Color = Color3.fromRGB(120, 200, 255), Material = Enum.Material.Neon }, model)
	screen.CanCollide = false
	-- chair
	local cx = x - 3
	part({ Name = "ChairSeat", Size = Vector3.new(2.2, 0.4, 2.2), Position = Vector3.new(cx, 2, 0), Color = C.pink }, model)
	part({ Name = "ChairBack", Size = Vector3.new(0.4, 2.6, 2.2), Position = Vector3.new(cx - 1, 3.4, 0), Color = C.pink }, model)
	cyl({ Name = "ChairPole", Size = Vector3.new(1.8, 0.4, 0.4), CFrame = upright(Vector3.new(cx, 1, 0)), Color = C.woodDark }, model)
	return { { cx - 1.4, w / 2, -3.6, 3.6 } }
end

local function posters(model, w, d)
	local colors = { C.mint, C.lilac, C.pink, Color3.fromRGB(255, 210, 120) }
	local spots = {
		{ Vector3.new(-w / 2 + 0.1, 8, 4), Vector3.new(0.15, 4, 3) },
		{ Vector3.new(-w / 2 + 0.1, 7.5, 10), Vector3.new(0.15, 3, 2.4) },
		{ Vector3.new(w / 2 - 0.1, 8.5, 0), Vector3.new(0.15, 3.5, 5) },
		{ Vector3.new(-w / 2 + 0.1, 9, -3), Vector3.new(0.15, 2.4, 2.4) },
	}
	for k, s in spots do
		part({ Name = "PosterFrame", Size = s[2] + Vector3.new(0, 0.4, 0.4), Position = s[1], Color = C.trim, CanCollide = false }, model)
		local inward = s[1].X < 0 and 0.05 or -0.05
		part({ Name = "Poster", Size = s[2], Position = s[1] + Vector3.new(inward, 0, 0), Color = colors[k], CanCollide = false }, model)
		-- simple star/heart motif so it reads as art, not a coloured block
		part({ Name = "PosterArt", Size = Vector3.new(0.1, s[2].Y * 0.45, s[2].Y * 0.45), Shape = Enum.PartType.Ball,
			Position = s[1] + Vector3.new(inward * 2, 0, 0), Color = C.white, CanCollide = false }, model)
	end
	-- fairy lights along the back wall top
	for k = 0, 12 do
		local bulb = part({ Name = "FairyLight", Size = Vector3.new(0.35, 0.35, 0.35), Shape = Enum.PartType.Ball,
			Position = Vector3.new(-w / 2 + 3 + k * ((w - 6) / 12), 12.6 - math.sin(k / 12 * math.pi) * 0.8, -d / 2 + 0.3),
			Color = ({ C.pink, Color3.fromRGB(255, 230, 150), C.mint })[k % 3 + 1], Material = Enum.Material.Neon, CanCollide = false }, model)
		bulb.CastShadow = false
	end
end

local function landingDecor(model, w, d, landing)
	-- Door to the (future) Hallway on the front wall
	local z = d / 2 + landing + 0.05
	part({ Name = "DoorFrame", Size = Vector3.new(6, 9.5, 0.4), Position = Vector3.new(0, 4.8, z), Color = C.trim, CanCollide = false }, model)
	local door = part({ Name = "HallwayDoor", Size = Vector3.new(5, 9, 0.4), Position = Vector3.new(0, 4.55, z - 0.1), Color = C.wood, Material = Enum.Material.Wood }, model)
	part({ Name = "DoorKnob", Size = Vector3.new(0.5, 0.5, 0.5), Shape = Enum.PartType.Ball, Position = Vector3.new(1.8, 4.3, z - 0.45), Color = Color3.fromRGB(240, 200, 90) }, model)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 0.18)
	t.Position = UDim2.fromScale(0, 0.12)
	t.BackgroundTransparency = 1
	t.Text = "HALLWAY\ncoming soon"
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.new(1, 1, 1)
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Parent = t
	t.Parent = sg
	sg.Parent = door
	-- Round rug in the middle of the hay area: a nice reveal once the hay is cleared
	cyl({ Name = "Rug", Size = Vector3.new(0.1, 18, 18), CFrame = upright(Vector3.new(0, 0.1, 0)), Color = C.lilac, Material = Enum.Material.Fabric, CanCollide = false }, model)
	cyl({ Name = "RugInner", Size = Vector3.new(0.11, 12, 12), CFrame = upright(Vector3.new(0, 0.11, 0)), Color = C.pink, Material = Enum.Material.Fabric, CanCollide = false }, model)
	cyl({ Name = "RugCore", Size = Vector3.new(0.12, 5, 5), CFrame = upright(Vector3.new(0, 0.12, 0)), Color = C.white, Material = Enum.Material.Fabric, CanCollide = false }, model)
	-- Landing runner
	part({ Name = "Runner", Size = Vector3.new(8, 0.1, landing - 2), Position = Vector3.new(0, 0.1, d / 2 + landing / 2), Color = C.mint, Material = Enum.Material.Fabric, CanCollide = false }, model)
end

function Decor.lighting()
	Lighting.ClockTime = 15.5
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(95, 80, 95)
	Lighting.OutdoorAmbient = Color3.fromRGB(165, 145, 155)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.ShadowSoftness = 0.35
	Lighting.GlobalShadows = true

	local function ensure(class, name)
		local e = Lighting:FindFirstChild(name) or Instance.new(class)
		e.Name = name
		e.Parent = Lighting
		return e
	end
	local atm = ensure("Atmosphere", "HayAtmosphere")
	atm.Density = 0.25
	atm.Haze = 1
	atm.Glare = 0.2
	atm.Color = Color3.fromRGB(255, 235, 215)
	atm.Decay = Color3.fromRGB(240, 190, 200)
	local bloom = ensure("BloomEffect", "HayBloom")
	bloom.Intensity = 0.35
	bloom.Size = 24
	bloom.Threshold = 0.95
	local cc = ensure("ColorCorrectionEffect", "HayColor")
	cc.Saturation = 0.15
	cc.Contrast = 0.08
	cc.Brightness = 0.02
	cc.TintColor = Color3.fromRGB(255, 246, 236)
end

-- Builds everything; returns the list of blocked rects {minX, maxX, minZ, maxZ}.
function Decor.furnish(model, w, d, landing, H)
	walls(model, w, d, landing, H)
	window(model, d, H)
	posters(model, w, d)
	landingDecor(model, w, d, landing)
	local blocked = {}
	for _, list in { bed(model, w, d), dresser(model, w, d), desk(model, w) } do
		for _, r in list do
			table.insert(blocked, r)
		end
	end
	Decor.lighting()
	return blocked
end

return Decor
