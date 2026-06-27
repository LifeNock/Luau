local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local comboGlowEvent = ReplicatedStorage:WaitForChild("ComboGlowEvent")
local SkiCinematic = ReplicatedStorage:WaitForChild("SkiCinematic")

local SHOWN = 360
local FOV = 22
local REGION = 430
local MAXPARTS = 260
local REFRESH = 0.2
local MIN_SIZE = 2

local camHeight = (SHOWN * 0.5) / math.tan(math.rad(FOV) * 0.5)

local gui = playerGui:WaitForChild("MinimapUI")
local root = gui:WaitForChild("Minimap")
local ring = root:WaitForChild("Ring")
local ringGrad = ring:WaitForChild("UIGradient")
local ringStroke = ring:WaitForChild("UIStroke")
local ringStrokeGrad = ringStroke:WaitForChild("UIGradient")
local ringScale = ring:WaitForChild("UIScale")
local vp = root:WaitForChild("View")
local world = vp:FindFirstChildOfClass("WorldModel")
if not world then
	world = Instance.new("WorldModel")
	world.Parent = vp
end
local cam = vp:FindFirstChildOfClass("Camera")
if not cam then
	cam = Instance.new("Camera")
	cam.Parent = vp
end
cam.FieldOfView = FOV
vp.CurrentCamera = cam
local vpScale = vp:WaitForChild("UIScale")
local vineHolder = root:WaitForChild("Vines")
local vineScale = vineHolder:WaitForChild("UIScale")
local vineImages = {
	MANSION = root:WaitForChild("VineImage", 5),
	SCRIPTCORE = root:WaitForChild("VineImageScriptcore", 5),
	PALE = root:WaitForChild("VineImagePale", 5),
}
local activeVineImage = nil
local vineImageScales = {}
for _, im in pairs(vineImages) do
	if im then
		local us = im:FindFirstChildOfClass("UIScale")
		if us then vineImageScales[#vineImageScales + 1] = us end
	end
end
local arrow = root:WaitForChild("Player")
local cardinals = {
	root:WaitForChild("N"),
	root:WaitForChild("S"),
	root:WaitForChild("E"),
	root:WaitForChild("W"),
}

local minimapAlpha = 0

local function buildVines(color, leafColor)
	for _, c in ipairs(vineHolder:GetChildren()) do
		if not c:IsA("UIScale") then c:Destroy() end
	end
	if not color then return end
	local SIZE = vineHolder.AbsoluteSize.X
	if SIZE <= 0 then SIZE = 184 end
	local N = 60
	local baseR = SIZE / 2 - 1
	local weave = 8
	local amp = 7
	for i = 1, N do
		local ang = (i - 1) / N * math.pi * 2
		local r = baseR + math.sin(ang * weave) * amp
		local seg = Instance.new("Frame")
		seg.AnchorPoint = Vector2.new(0.5, 0.5)
		seg.Position = UDim2.new(0.5, math.cos(ang) * r, 0.5, math.sin(ang) * r)
		seg.Size = UDim2.fromOffset(9, 3.6)
		seg.BackgroundColor3 = color
		seg.BackgroundTransparency = minimapAlpha
		seg.BorderSizePixel = 0
		seg.Rotation = math.deg(ang) + 90 + math.cos(ang * weave) * 28
		seg.ZIndex = 7
		seg.Parent = vineHolder
		local sc = Instance.new("UICorner")
		sc.CornerRadius = UDim.new(1, 0)
		sc.Parent = seg
		if i % 2 == 0 then
			local out = (i % 4 == 0)
			local lr = r + (out and 8 or -7)
			local leaf = Instance.new("Frame")
			leaf.AnchorPoint = Vector2.new(0.5, 0.5)
			leaf.Position = UDim2.new(0.5, math.cos(ang) * lr, 0.5, math.sin(ang) * lr)
			leaf.Size = UDim2.fromOffset(11, 6.5)
			leaf.BackgroundColor3 = leafColor or color
			leaf.BackgroundTransparency = minimapAlpha
			leaf.BorderSizePixel = 0
			leaf.Rotation = math.deg(ang) + (out and 42 or -42)
			leaf.ZIndex = 7
			leaf.Parent = vineHolder
			local lc = Instance.new("UICorner")
			lc.CornerRadius = UDim.new(0.5, 0)
			lc.Parent = leaf
		end
	end
end

local mirrored = {}
local op = OverlapParams.new()
op.FilterType = Enum.RaycastFilterType.Exclude
op.MaxParts = MAXPARTS

local function shouldSkip(p)
	if p.Transparency >= 0.95 then return true end
	local s = p.Size
	if s.X < MIN_SIZE and s.Y < MIN_SIZE and s.Z < MIN_SIZE then return true end
	if p:FindFirstAncestor("Reflections") then return true end
	if p:FindFirstAncestor("PortalFX") then return true end
	if p:FindFirstAncestor("MinimapUI") then return true end
	return false
end

local function refreshMirror(charRoot, char)
	op.FilterDescendantsInstances = { char }
	local c = charRoot.Position
	local box = CFrame.new(c.X, c.Y, c.Z)
	local parts = Workspace:GetPartBoundsInBox(box, Vector3.new(REGION, 500, REGION), op)
	local seen = {}
	for _, p in ipairs(parts) do
		if not shouldSkip(p) then
			seen[p] = true
			if not mirrored[p] then
				local clone = p:Clone()
				clone:ClearAllChildren()
				clone.Anchored = true
				clone.CanCollide = false
				clone.CastShadow = false
				clone.Material = Enum.Material.SmoothPlastic
				clone.Reflectance = 0
				clone.Parent = world
				mirrored[p] = clone
			else
				mirrored[p].CFrame = p.CFrame
			end
		end
	end
	for real, clone in pairs(mirrored) do
		if not seen[real] or not real.Parent then
			clone:Destroy()
			mirrored[real] = nil
		end
	end
end

local ZONE = {
	ICE = { ring = Color3.fromRGB(120, 196, 255), bgA = Color3.fromRGB(36, 58, 84), bgB = Color3.fromRGB(12, 20, 32), card = Color3.fromRGB(200, 228, 255) },
	SCRIPTCORE = { ring = Color3.fromRGB(24, 24, 28), bgA = Color3.fromRGB(18, 18, 22), bgB = Color3.fromRGB(3, 3, 5), vine = Color3.fromRGB(10, 10, 12), leaf = Color3.fromRGB(34, 34, 40), card = Color3.fromRGB(188, 190, 198) },
	MANSION = { ring = Color3.fromRGB(40, 92, 44), bgA = Color3.fromRGB(72, 40, 12), bgB = Color3.fromRGB(28, 15, 5), vine = Color3.fromRGB(58, 110, 36), leaf = Color3.fromRGB(96, 168, 58), card = Color3.fromRGB(255, 168, 80) },
	PALE = { ring = Color3.fromRGB(230, 233, 240), bgA = Color3.fromRGB(150, 154, 164), bgB = Color3.fromRGB(64, 66, 74), card = Color3.fromRGB(246, 248, 252) },
}

local function zoneFor(x)
	if x > 100000 then return "MANSION" end
	if x > 30000 then return "SCRIPTCORE" end
	return "ICE"
end

local baseRingColor = ZONE.ICE.ring
local glowTween = nil
local glowTweens = {}

local function clearGlowTweens()
	for _, t in ipairs(glowTweens) do t:Cancel() end
	glowTweens = {}
end

local function restoreRingGrad()
	ringStrokeGrad.Color = ColorSequence.new(baseRingColor, Color3.new(baseRingColor.R * 0.45, baseRingColor.G * 0.45, baseRingColor.B * 0.45))
end

local function setVineImage(zoneName)
	local newImage = vineImages[zoneName]
	for _, im in pairs(vineImages) do
		if im and im ~= newImage then
			im.ImageTransparency = 1
		end
	end
	activeVineImage = newImage
	if newImage then
		newImage.ImageTransparency = minimapAlpha
	end
end

local function applyZone(name)
	local th = ZONE[name] or ZONE.ICE
	baseRingColor = th.ring
	clearGlowTweens()
	glowTween = nil
	ringScale.Scale = 1
	vpScale.Scale = 1
	vineScale.Scale = 1
	vineHolder.Rotation = 0
	ringStroke.Thickness = 2.5
	ringStroke.Transparency = 0.1 + 0.9 * minimapAlpha
	ringStroke.Color = th.ring
	ringStrokeGrad.Color = ColorSequence.new(th.ring, Color3.new(th.ring.R * 0.45, th.ring.G * 0.45, th.ring.B * 0.45))
	ringGrad.Color = ColorSequence.new(th.bgA, th.bgB)
	buildVines()
	setVineImage(name)
	for _, t in ipairs(cardinals) do
		t.TextColor3 = th.card
	end
end

comboGlowEvent.Event:Connect(function(count)
	count = tonumber(count) or 1
	local intensity = math.clamp(count / 6, 0.22, 1)
	local glow = baseRingColor:Lerp(Color3.fromRGB(255, 255, 255), 0.5 + 0.5 * intensity)
	clearGlowTweens()

	ringStroke.Color = glow
	ringStroke.Thickness = 4 + 20 * intensity
	ringStroke.Transparency = 0
	ringStrokeGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	local punch = 1 + 0.10 + 0.20 * intensity
	ringScale.Scale = punch
	vpScale.Scale = 1 + (punch - 1) * 0.45
	vineScale.Scale = punch
	vineHolder.Rotation = 12 * intensity
	for _, us in ipairs(vineImageScales) do us.Scale = punch end

	local dur = 0.45 + 0.4 * intensity
	local strokeTween = TweenService:Create(ringStroke, TweenInfo.new(dur, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Thickness = 2.5,
		Transparency = 0.1,
		Color = baseRingColor,
	})
	local ringScaleTween = TweenService:Create(ringScale, TweenInfo.new(dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	local vpScaleTween = TweenService:Create(vpScale, TweenInfo.new(dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	local vineScaleTween = TweenService:Create(vineScale, TweenInfo.new(dur * 1.15, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 })
	local vineRotTween = TweenService:Create(vineHolder, TweenInfo.new(dur * 1.25, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 })

	glowTweens = { strokeTween, ringScaleTween, vpScaleTween, vineScaleTween, vineRotTween }
	for _, us in ipairs(vineImageScales) do
		glowTweens[#glowTweens + 1] = TweenService:Create(us, TweenInfo.new(dur * 1.15, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Scale = 1 })
	end
	glowTween = strokeTween
	local token = strokeTween
	strokeTween.Completed:Connect(function()
		if glowTween == token then restoreRingGrad() end
	end)
	for _, t in ipairs(glowTweens) do t:Play() end
end)

local lastRefresh = 0
local currentZone = nil

local MINIMAP_BASE = root.Position
local swayX, swayY = 0, 0
local lastYaw, lastPitch
local INERTIA_YAW_GAIN = 5.5
local INERTIA_PITCH_GAIN = 4
local INERTIA_MAX_X = 26
local INERTIA_MAX_Y = 18
local INERTIA_RESP = 8
local INERTIA_SPEED_REF = 200

RunService.RenderStepped:Connect(function(dt)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local pos = hrp.Position

	cam.CFrame = CFrame.lookAt(
		Vector3.new(pos.X, pos.Y + camHeight, pos.Z),
		Vector3.new(pos.X, pos.Y, pos.Z),
		Vector3.new(0, 0, -1)
	)

	local now = os.clock()
	if now - lastRefresh >= REFRESH then
		lastRefresh = now
		pcall(refreshMirror, hrp, char)
	end

	local zone = zoneFor(pos.X)
	if player:GetAttribute("InPale") == true then zone = "PALE" end
	if zone ~= currentZone then
		currentZone = zone
		applyZone(zone)
	end

	local lv = hrp.CFrame.LookVector
	arrow.Rotation = math.deg(math.atan2(lv.X, -lv.Z))

	local camCF = Workspace.CurrentCamera and Workspace.CurrentCamera.CFrame
	if camCF then
		local look = camCF.LookVector
		local yaw = math.atan2(look.X, look.Z)
		local pitch = math.asin(math.clamp(look.Y, -1, 1))
		local fdt = math.max(dt or 1 / 60, 1e-3)
		local dyaw, dpitch = 0, 0
		if lastYaw then
			dyaw = (yaw - lastYaw + math.pi) % (math.pi * 2) - math.pi
			dpitch = pitch - lastPitch
		end
		lastYaw, lastPitch = yaw, pitch
		local v = hrp.AssemblyLinearVelocity
		local spd = Vector3.new(v.X, 0, v.Z).Magnitude
		local sf = math.clamp(spd / INERTIA_SPEED_REF, 0, 1)
		local tX = math.clamp(-(dyaw / fdt) * INERTIA_YAW_GAIN, -INERTIA_MAX_X, INERTIA_MAX_X) * sf
		local tY = math.clamp((dpitch / fdt) * INERTIA_PITCH_GAIN, -INERTIA_MAX_Y, INERTIA_MAX_Y) * sf
		local a = 1 - math.exp(-INERTIA_RESP * fdt)
		swayX = swayX + (tX - swayX) * a
		swayY = swayY + (tY - swayY) * a
		root.Position = MINIMAP_BASE + UDim2.fromOffset(swayX, swayY)
	end
end)

local fadeBase = {}
local fadeToken = 0
local wantHidden = false

local function fadeTargets()
	local list = {}
	local function add(inst, prop)
		local b = fadeBase[inst]
		if not b then b = {}; fadeBase[inst] = b end
		if b[prop] == nil then b[prop] = inst[prop] end
		list[#list + 1] = { inst = inst, prop = prop, base = b[prop] }
	end
	local function consider(inst)
		if inst:IsDescendantOf(vineHolder) then return end
		if inst.Name == "VineImage" or inst.Name == "VineImageScriptcore" then return end
		if inst:IsA("UIStroke") then
			add(inst, "Transparency")
		elseif inst:IsA("ViewportFrame") then
			add(inst, "BackgroundTransparency")
			add(inst, "ImageTransparency")
		elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
			add(inst, "ImageTransparency")
			add(inst, "BackgroundTransparency")
		elseif inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
			add(inst, "TextTransparency")
			add(inst, "BackgroundTransparency")
			add(inst, "TextStrokeTransparency")
		elseif inst:IsA("GuiObject") then
			add(inst, "BackgroundTransparency")
		end
	end
	consider(root)
	for _, d in ipairs(root:GetDescendants()) do
		consider(d)
	end
	return list
end

local function applyAlpha(list, alpha)
	for _, tg in ipairs(list) do
		tg.inst[tg.prop] = tg.base + (1 - tg.base) * alpha
	end
end

local function setVineAlpha(alpha)
	for _, c in ipairs(vineHolder:GetChildren()) do
		if c:IsA("Frame") then
			c.BackgroundTransparency = alpha
		end
	end
	if activeVineImage then
		activeVineImage.ImageTransparency = alpha
	end
end

local function fadeMinimap(hide, duration)
	fadeToken += 1
	local my = fadeToken
	local list = fadeTargets()
	local startA = minimapAlpha
	local goalA = hide and 1 or 0
	if duration <= 0 then
		minimapAlpha = goalA
		applyAlpha(list, goalA)
		setVineAlpha(goalA)
		return
	end
	local t0 = os.clock()
	while my == fadeToken do
		local a = math.clamp((os.clock() - t0) / duration, 0, 1)
		local e = 1 - (1 - a) * (1 - a)
		minimapAlpha = startA + (goalA - startA) * e
		applyAlpha(list, minimapAlpha)
		setVineAlpha(minimapAlpha)
		if a >= 1 then break end
		RunService.RenderStepped:Wait()
	end
	if my == fadeToken then
		minimapAlpha = goalA
		applyAlpha(list, goalA)
		setVineAlpha(goalA)
	end
end

SkiCinematic.Event:Connect(function(on)
	if on then
		wantHidden = true
		task.spawn(fadeMinimap, true, 0.35)
	else
		wantHidden = false
		task.delay(2, function()
			if not wantHidden then
				task.spawn(fadeMinimap, false, 0.6)
			end
		end)
	end
end)
