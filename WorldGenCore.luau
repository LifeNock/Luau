local Core = {}

Core.CHUNK = 512
Core.VIEW = 10
Core.FLOOR_Y = 0
Core.SPAWN_CLEAR = 50
Core.OVERLAP_MARGIN = 10
Core.ABSURD_CHANCE = 0.001
Core.DEJAVU_CHANCE = 0.0007
Core.PORTAL_CHANCE = 0.03
Core.PORTAL_TEMPLATES = { "PortalMem1", "PortalMem2" }
Core.BOOST_CHANCE = 1
Core.BOOST_RING_RADIUS = 16
Core.BOOST_Y = 10
Core.BOOST_DIAM = 50
Core.BOOST_DAY_IMAGE = "rbxassetid://71548198083720"

Core.ICE_COLORS = {
	Color3.fromRGB(178,202,224),
	Color3.fromRGB(196,216,236),
	Color3.fromRGB(162,190,216),
	Color3.fromRGB(206,224,242),
	Color3.fromRGB(150,180,210),
}

function Core.rngFor(cx, cz)
	return Random.new(cx * 73856093 + cz * 19349663 + 1013904223)
end

function Core.layoutFor(cx, cz)
	return Random.new(cx * 49979687 + cz * 86028121 + 982451653)
end

function Core.specialFor(cx, cz, n)
	return Random.new(cx * 374761393 + cz * 668265263 + n * 40503 + 3266489917)
end

local rampTemplate
function Core.rampTemplate()
	if rampTemplate and rampTemplate.Parent then return rampTemplate end
	rampTemplate = game:GetService("ReplicatedStorage"):FindFirstChild("IcecapRamp")
	return rampTemplate
end

function Core.mirrorCFrame(cf)
	local p = cf.Position
	local r = cf.RightVector
	local u = cf.UpVector
	local nr = Vector3.new(r.X, -r.Y, r.Z)
	local nu = Vector3.new(u.X, -u.Y, u.Z)
	return CFrame.fromMatrix(Vector3.new(p.X, -p.Y, p.Z), nr, nu)
end

function Core.newPart(parent, size, cframe, rng, opts)
	opts = opts or {}
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cframe
	p.Anchored = true
	p.CanCollide = true
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local mats = {Enum.Material.Glass, Enum.Material.Glacier, Enum.Material.Ice}
	p.Material = opts.material or mats[rng:NextInteger(1, #mats)]
	p.Color = opts.color or Core.ICE_COLORS[rng:NextInteger(1, #Core.ICE_COLORS)]
	p.Transparency = opts.transparency or 0
	p.Reflectance = opts.reflectance or (rng:NextNumber() * 0.12)
	p.Parent = parent
	return p
end

function Core.styleMonolith(parent, px, pz, rng, ring)
	local h = rng:NextNumber(40, 80 + ring * 10)
	local w = rng:NextNumber(20, 45)
	local d = rng:NextNumber(20, 45)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local tilt = math.rad(rng:NextNumber(-4, 4))
	local cf = CFrame.new(px, h / 2, pz) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(tilt, 0, 0)
	return { Core.newPart(parent, Vector3.new(w, h, d), cf, rng) }
end

function Core.stylePillars(parent, px, pz, rng, ring)
	local parts = {}
	local n = rng:NextInteger(2, 4)
	for i = 1, n do
		local h = rng:NextNumber(45, 120 + ring * 8)
		local t = rng:NextNumber(6, 14)
		local ox = rng:NextNumber(-22, 22)
		local oz = rng:NextNumber(-22, 22)
		local yaw = rng:NextNumber(0, math.pi * 2)
		local tilt = math.rad(rng:NextNumber(-6, 6))
		local cf = CFrame.new(px + ox, h / 2, pz + oz) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(tilt, 0, tilt * 0.5)
		parts[#parts + 1] = Core.newPart(parent, Vector3.new(t, h, t), cf, rng)
	end
	return parts
end

function Core.styleSpire(parent, px, pz, rng, ring)
	local parts = {}
	local segments = rng:NextInteger(3, 5)
	local h = rng:NextNumber(60, 140 + ring * 12)
	local segH = h / segments
	local baseW = rng:NextNumber(18, 30)
	local yaw = rng:NextNumber(0, math.pi * 2)
	for i = 0, segments - 1 do
		local frac = i / segments
		local w = baseW * (1 - frac * 0.78)
		local y = segH / 2 + i * segH
		local cf = CFrame.new(px, y, pz) * CFrame.Angles(0, yaw + i * 0.15, 0)
		parts[#parts + 1] = Core.newPart(parent, Vector3.new(w, segH * 1.02, w), cf, rng)
	end
	return parts
end

function Core.styleBerg(parent, px, pz, rng, ring)
	local parts = {}
	local layers = rng:NextInteger(2, 4)
	local w = rng:NextNumber(50, 90)
	local d = rng:NextNumber(50, 90)
	local total = rng:NextNumber(25, 55)
	local layerH = total / layers
	for i = 0, layers - 1 do
		local shrink = 1 - i * 0.18
		local y = layerH / 2 + i * layerH
		local ox = rng:NextNumber(-8, 8)
		local oz = rng:NextNumber(-8, 8)
		local yaw = rng:NextNumber(0, math.pi * 2)
		local cf = CFrame.new(px + ox, y, pz + oz) * CFrame.Angles(0, yaw, 0)
		parts[#parts + 1] = Core.newPart(parent, Vector3.new(w * shrink, layerH * 1.05, d * shrink), cf, rng)
	end
	return parts
end

function Core.styleCluster(parent, px, pz, rng, ring)
	local parts = {}
	local n = rng:NextInteger(4, 8)
	for i = 1, n do
		local h = rng:NextNumber(20, 55 + ring * 5)
		local t = rng:NextNumber(6, 16)
		local ox = rng:NextNumber(-26, 26)
		local oz = rng:NextNumber(-26, 26)
		local yaw = rng:NextNumber(0, math.pi * 2)
		local tilt = math.rad(rng:NextNumber(-25, 25))
		local roll = math.rad(rng:NextNumber(-25, 25))
		local cf = CFrame.new(px + ox, h / 2, pz + oz) * CFrame.Angles(tilt, yaw, roll)
		parts[#parts + 1] = Core.newPart(parent, Vector3.new(t, h, t), cf, rng)
	end
	return parts
end

function Core.styleShard(parent, px, pz, rng, ring)
	local h = rng:NextNumber(70, 160 + ring * 14)
	local w = rng:NextNumber(8, 18)
	local d = rng:NextNumber(28, 55)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local lean = math.rad(rng:NextNumber(8, 26))
	local cf = CFrame.new(px, h / 2, pz) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(lean, 0, 0)
	return { Core.newPart(parent, Vector3.new(w, h, d), cf, rng) }
end

function Core.styleArch(parent, px, pz, rng, ring)
	if rng:NextNumber() < Core.PORTAL_CHANCE then
		local name = Core.PORTAL_TEMPLATES[rng:NextInteger(1, #Core.PORTAL_TEMPLATES)]
		local template = game:GetService("ReplicatedStorage"):FindFirstChild(name)
		if template then
			local clone = template:Clone()
			local bbCF, bbSize = clone:GetBoundingBox()
			local yaw = rng:NextNumber(0, math.pi * 2)
			local targetCenter = CFrame.new(px, bbSize.Y / 2, pz) * CFrame.Angles(0, yaw, 0)
			clone:PivotTo(targetCenter * bbCF:ToObjectSpace(clone:GetPivot()))
			clone.Parent = parent
			return {}
		end
	end
	local parts = {}
	local h = rng:NextNumber(50, 110 + ring * 10)
	local span = rng:NextNumber(40, 80)
	local t = rng:NextNumber(12, 22)
	local yaw = rng:NextNumber(0, math.pi * 2)
	local dir = Vector3.new(math.cos(yaw), 0, math.sin(yaw))
	local p1 = Vector3.new(px, 0, pz) - dir * (span / 2)
	local p2 = Vector3.new(px, 0, pz) + dir * (span / 2)
	local leg1 = CFrame.new(p1.X, h / 2, p1.Z) * CFrame.Angles(0, yaw, 0)
	local leg2 = CFrame.new(p2.X, h / 2, p2.Z) * CFrame.Angles(0, yaw, 0)
	parts[#parts + 1] = Core.newPart(parent, Vector3.new(t, h, t), leg1, rng)
	parts[#parts + 1] = Core.newPart(parent, Vector3.new(t, h, t), leg2, rng)
	local topCenter = Vector3.new(px, h + t / 2, pz)
	local topCf = CFrame.lookAt(topCenter, topCenter + dir)
	parts[#parts + 1] = Core.newPart(parent, Vector3.new(t, t, span + t), topCf, rng)
	return parts
end

function Core.styleRamp(parent, px, pz, rng, ring)
	local w = rng:NextNumber(24, 50)
	local h = rng:NextNumber(10, 24 + ring * 2)
	local l = rng:NextNumber(36, 72)
	local wedge = Instance.new("WedgePart")
	wedge.Size = Vector3.new(w, h, l)
	wedge.Anchored = true
	wedge.CanCollide = true
	wedge.CanQuery = true
	wedge.CanTouch = false
	wedge.CastShadow = true
	wedge.TopSurface = Enum.SurfaceType.Smooth
	wedge.BottomSurface = Enum.SurfaceType.Smooth
	local mats = {Enum.Material.Glacier, Enum.Material.Ice}
	wedge.Material = mats[rng:NextInteger(1, #mats)]
	wedge.Color = Core.ICE_COLORS[rng:NextInteger(1, #Core.ICE_COLORS)]
	wedge.Reflectance = rng:NextNumber() * 0.12
	wedge.Transparency = 0
	local yaw = rng:NextNumber(0, math.pi * 2)
	wedge.CFrame = CFrame.new(px, h / 2, pz) * CFrame.Angles(0, yaw, 0)
	wedge.Parent = parent
	return { wedge }
end

Core.STYLES = {
	Core.styleMonolith,
	Core.stylePillars,
	Core.styleRamp,
	Core.styleSpire,
	Core.styleBerg,
	Core.styleCluster,
	Core.styleShard,
	Core.styleArch,
}

Core.STYLE_RADIUS = {36, 34, 62, 24, 58, 40, 42, 50}
Core.STYLE_WEIGHT = {1, 1, 0.3, 1, 1, 1, 1, 1}

function Core.bakeScale(model, px, pz, scale)
	local pivot = Vector3.new(px, 0, pz)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			local cf = p.CFrame
			local rel = cf.Position - pivot
			p.Size = p.Size * scale
			p.CFrame = (cf - cf.Position) + (pivot + rel * scale)
		end
	end
end

function Core.placeStyle(caps, refl, px, pz, rng, ring, idx, scale)
	local capModel = Instance.new("Model")
	capModel.Name = "Cap"
	local parts = Core.STYLES[idx](capModel, px, pz, rng, ring)
	if parts[1] then capModel.PrimaryPart = parts[1] end

	if scale and scale ~= 1 then
		Core.bakeScale(capModel, px, pz, scale)
	end

	if scale and scale > 1 then
		local lift = 180 + scale * 14
		for _, p in ipairs(capModel:GetDescendants()) do
			if p:IsA("BasePart") then
				p.CFrame = p.CFrame + Vector3.new(0, lift, 0)
			end
		end
		capModel.WorldPivot = CFrame.new(px, lift, pz)
		capModel:SetAttribute("FloatBase", CFrame.new(px, lift, pz))
		capModel:SetAttribute("FloatPhase", (px * 0.013 + pz * 0.017) % (math.pi * 2))
		game:GetService("CollectionService"):AddTag(capModel, "FloatCap")
		capModel.Parent = caps
		return
	end

	capModel.WorldPivot = CFrame.new(px, 0, pz)
	capModel.Parent = caps

	local reflModel = Instance.new("Model")
	reflModel.Name = "CapRefl"
	local firstRefl
	for _, p in ipairs(parts) do
		local m = p:Clone()
		m.CFrame = Core.mirrorCFrame(p.CFrame)
		m.CanCollide = false
		m.CanQuery = false
		m.CanTouch = false
		m.CastShadow = false
		m.Reflectance = 0
		m.Parent = reflModel
		if not firstRefl then firstRefl = m end
	end
	if firstRefl then reflModel.PrimaryPart = firstRefl end
	reflModel.WorldPivot = CFrame.new(px, 0, pz)
	reflModel.Parent = refl
end

local function pickStyle(rng, available)
	local total = 0
	for i = 1, available do
		total += Core.STYLE_WEIGHT[i] or 1
	end
	local r = rng:NextNumber(0, total)
	local acc = 0
	for i = 1, available do
		acc += Core.STYLE_WEIGHT[i] or 1
		if r <= acc then return i end
	end
	return available
end

function Core.chunkLayout(cx, cz)
	local rng = Core.layoutFor(cx, cz)
	local centerX = cx * Core.CHUNK
	local centerZ = cz * Core.CHUNK
	local ring = math.max(math.abs(cx), math.abs(cz))
	local count
	if ring == 0 then
		count = rng:NextInteger(3, 5)
	else
		count = rng:NextInteger(2, 4 + math.min(ring, 4))
	end
	local available = math.min(#Core.STYLES, 2 + ring)
	local list = {}
	for i = 1, count do
		local px = centerX + rng:NextNumber(-Core.CHUNK * 0.42, Core.CHUNK * 0.42)
		local pz = centerZ + rng:NextNumber(-Core.CHUNK * 0.42, Core.CHUNK * 0.42)
		local idx = pickStyle(rng, available)
		list[i] = { px = px, pz = pz, idx = idx, r = Core.STYLE_RADIUS[idx] or 36, cx = cx, cz = cz, n = i }
	end
	return list
end

local function higherPriority(a, b)
	if a.cx ~= b.cx then return a.cx < b.cx end
	if a.cz ~= b.cz then return a.cz < b.cz end
	return a.n < b.n
end

function Core.placeSpawnLook(parent, offX, offZ)
	local src = game:GetService("Workspace"):FindFirstChild("SpawnLocation")
	if not src then return end
	local clone = src:Clone()
	clone.Name = "IcePad"
	if clone:IsA("SpawnLocation") then
		clone.Enabled = false
	end
	clone.Position = Vector3.new(offX, src.Position.Y, offZ)
	clone.Parent = parent
end

local function buildFormations(caps, refl, srcCx, srcCz, offX, offZ)
	local rng = Core.rngFor(srcCx, srcCz)
	local ring = math.max(math.abs(srcCx), math.abs(srcCz))
	local mine = Core.chunkLayout(srcCx, srcCz)
	local nearby = {}
	for dx = -1, 1 do
		for dz = -1, 1 do
			local layout = (dx == 0 and dz == 0) and mine or Core.chunkLayout(srcCx + dx, srcCz + dz)
			for _, f in ipairs(layout) do
				nearby[#nearby + 1] = f
			end
		end
	end
	for _, f in ipairs(mine) do
		local blocked = false
		for _, g in ipairs(nearby) do
			if g ~= f and higherPriority(g, f) then
				local ddx = f.px - g.px
				local ddz = f.pz - g.pz
				local rr = f.r + g.r + Core.OVERLAP_MARGIN
				if ddx * ddx + ddz * ddz < rr * rr then
					blocked = true
					break
				end
			end
		end
		if not blocked and (f.px * f.px + f.pz * f.pz) >= (Core.SPAWN_CLEAR * Core.SPAWN_CLEAR) then
			local scale = nil
			if ring >= 11 then
				local sp = Core.specialFor(srcCx, srcCz, f.n)
				if sp:NextNumber() < Core.ABSURD_CHANCE then
					if sp:NextNumber() < 0.5 then
						scale = sp:NextNumber(8, 22)
					else
						scale = sp:NextNumber(0.05, 0.12)
					end
				end
			end
			Core.placeStyle(caps, refl, f.px + offX, f.pz + offZ, rng, ring, f.idx, scale)
		end
	end
end

local function nearbyFormations(cx, cz)
	local list = {}
	for dx = -1, 1 do
		for dz = -1, 1 do
			local layout = Core.chunkLayout(cx + dx, cz + dz)
			for _, f in ipairs(layout) do
				list[#list + 1] = f
			end
		end
	end
	return list
end

function Core.placeBoostRing(parent, srcCx, srcCz, offX, offZ)
	local rng = Core.specialFor(srcCx, srcCz, 5150)
	if rng:NextNumber() >= Core.BOOST_CHANCE then return end
	local forms = nearbyFormations(srcCx, srcCz)
	local centerX = srcCx * Core.CHUNK
	local centerZ = srcCz * Core.CHUNK
	local clearR = Core.SPAWN_CLEAR + 30
	local found
	for _ = 1, 14 do
		local px = centerX + rng:NextNumber(-Core.CHUNK * 0.4, Core.CHUNK * 0.4)
		local pz = centerZ + rng:NextNumber(-Core.CHUNK * 0.4, Core.CHUNK * 0.4)
		local wx, wz = px + offX, pz + offZ
		if (wx * wx + wz * wz) >= clearR * clearR then
			local clear = true
			for _, f in ipairs(forms) do
				local ddx = px - f.px
				local ddz = pz - f.pz
				local rr = f.r + Core.BOOST_RING_RADIUS + 22
				if ddx * ddx + ddz * ddz < rr * rr then
					clear = false
					break
				end
			end
			if clear then
				found = { px = wx, pz = wz, yaw = rng:NextNumber(0, math.pi * 2) }
				break
			end
		end
	end
	if not found then return end
	local ring = Instance.new("Part")
	ring.Name = "BoostRing"
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Transparency = 1
	ring.Size = Vector3.new(Core.BOOST_DIAM, Core.BOOST_DIAM * 576 / 1024, 0.2)
	ring.CFrame = CFrame.new(found.px, Core.BOOST_Y, found.pz) * CFrame.Angles(0, found.yaw, 0)
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local d = Instance.new("Decal")
		d.Name = "RingDecal"
		d.Face = face
		d.Texture = Core.BOOST_DAY_IMAGE
		d.Parent = ring
	end
	game:GetService("CollectionService"):AddTag(ring, "SpeedBoostRing")
	ring.Parent = parent
end

function Core.generateChunk(world, cx, cz)
	local key = cx .. "_" .. cz
	local chunk = Instance.new("Folder")
	chunk.Name = "Chunk_" .. key
	local caps = Instance.new("Folder")
	caps.Name = "Caps"
	caps.Parent = chunk
	local refl = Instance.new("Folder")
	refl.Name = "Reflections"
	refl.Parent = chunk

	local dejavu = (cx ~= 0 or cz ~= 0) and (Core.specialFor(cx, cz, 977):NextNumber() < Core.DEJAVU_CHANCE)
	local boosts = Instance.new("Folder")
	boosts.Name = "Boosts"
	boosts.Parent = chunk
	if dejavu then
		buildFormations(caps, refl, 0, 0, cx * Core.CHUNK, cz * Core.CHUNK)
		Core.placeSpawnLook(chunk, cx * Core.CHUNK, cz * Core.CHUNK)
		Core.placeBoostRing(boosts, 0, 0, cx * Core.CHUNK, cz * Core.CHUNK)
	else
		buildFormations(caps, refl, cx, cz, 0, 0)
		Core.placeBoostRing(boosts, cx, cz, 0, 0)
	end

	chunk.Parent = world
	return chunk
end

return Core
