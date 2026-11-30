-- Client-only juice: particles, sounds, camera punch. Nothing here affects gameplay.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Effects = {}
local Config
local emitters = {}
local lastSound = {}
local BASE_FOV = 70

local function makeEmitter(name, props)
	local p = Instance.new("Part")
	p.Name = "FX_" .. name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	local a = Instance.new("Attachment")
	a.Parent = p
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	for k, v in props do
		e[k] = v
	end
	e.Parent = a
	p.Parent = workspace
	emitters[name] = { part = p, emitter = e }
end

function Effects.init(config)
	Config = config
	makeEmitter("Hay", {
		Color = ColorSequence.new(Color3.fromRGB(240, 205, 110), Color3.fromRGB(200, 160, 70)),
		Size = NumberSequence.new(0.35, 0.1),
		Lifetime = NumberRange.new(0.4, 0.8),
		Speed = NumberRange.new(8, 16),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -35, 0),
		Drag = 2,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-300, 300),
		Squash = NumberSequence.new(-2),
	})
	makeEmitter("Dust", {
		Color = ColorSequence.new(Color3.fromRGB(230, 215, 180)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1.1),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
	})
	makeEmitter("Gold", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 225, 80)),
		LightEmission = 1,
		Size = NumberSequence.new(0.8, 0),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(6, 12),
		SpreadAngle = Vector2.new(180, 180),
	})
	makeEmitter("Sparkle", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		LightEmission = 0.8,
		Size = NumberSequence.new(0.6, 0),
		Lifetime = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(2, 4),
		SpreadAngle = Vector2.new(180, 180),
	})
	makeEmitter("Cash", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(110, 255, 120)),
		LightEmission = 1,
		Size = NumberSequence.new(1.2, 0),
		Lifetime = NumberRange.new(0.6, 1.0),
		Speed = NumberRange.new(10, 20),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, -20, 0),
	})
end

function Effects.burst(name, pos: Vector3, count)
	local e = emitters[name]
	if not e then
		return
	end
	e.part.Position = pos
	e.emitter:Emit(count)
end

function Effects.sound(name, volume, minGap)
	local id = Config.Sounds[name]
	if not id or id == "" then
		return
	end
	local now = os.clock()
	if minGap and now - (lastSound[name] or 0) < minGap then
		return
	end
	lastSound[name] = now
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 0.5
	s.PlaybackSpeed = 0.9 + math.random() * 0.25
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, Config.SoundCut and Config.SoundCut[name] or 3)
end

-- "+3" that pops up over the hay and floats away.
function Effects.floatText(pos: Vector3, text, color)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = pos + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 60)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = color or Color3.new(1, 1, 1)
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.fromRGB(90, 55, 20)
	st.Parent = t
	local sc = Instance.new("UIScale")
	sc.Scale = 0.4
	sc.Parent = t
	t.Parent = bb
	bb.Parent = anchor
	anchor.Parent = workspace
	TweenService:Create(sc, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(anchor, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = anchor.Position + Vector3.new(0, 3, 0) }):Play()
	TweenService:Create(t, info, { TextTransparency = 1 }):Play()
	TweenService:Create(st, info, { Transparency = 1 }):Play()
	Debris:AddItem(anchor, 0.9)
end

-- Little hay balls that arc from the pile into the player's sack.
function Effects.flyChunks(from: Vector3, root: BasePart, count, golden)
	for k = 1, count do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * (0.5 + math.random() * 0.3)
		p.Color = golden and Color3.fromRGB(255, 200, 40) or Color3.fromRGB(250, 205, 90)
		p.Material = golden and Enum.Material.Foil or Enum.Material.Grass
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Position = from + Vector3.new(math.random() * 2 - 1, math.random(), math.random() * 2 - 1)
		p.Parent = workspace
		local start = p.Position
		local delay = (k - 1) * 0.03
		local t0 = os.clock() + delay
		local dur = 0.35
		local conn
		conn = game:GetService("RunService").RenderStepped:Connect(function()
			local a = (os.clock() - t0) / dur
			if a < 0 then
				return
			end
			if a >= 1 or not root.Parent then
				conn:Disconnect()
				p:Destroy()
				return
			end
			local target = (root.CFrame * CFrame.new(0, 0.5, 1)).Position -- the sack on her back
			local arc = Vector3.new(0, math.sin(a * math.pi) * 3, 0)
			p.Position = start:Lerp(target, a * a) + arc
			p.Size = Vector3.one * (0.7 * (1 - a * 0.6))
		end)
	end
end

function Effects.punch(amount)
	local cam = workspace.CurrentCamera
	cam.FieldOfView = BASE_FOV + amount
	TweenService:Create(cam, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = BASE_FOV }):Play()
end

return Effects
