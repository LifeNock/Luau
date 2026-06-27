local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local comboGlowEvent = game:GetService("ReplicatedStorage"):WaitForChild("ComboGlowEvent")
local submitScoreEvent = nil
local submitComboEvent = nil
task.spawn(function()
	local rem = game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents", 30)
	if rem then
		submitScoreEvent = rem:WaitForChild("SubmitScore", 30)
		submitComboEvent = rem:WaitForChild("SubmitCombo", 30)
	end
end)
local VCRTextHelper = require(game:GetService("ReplicatedStorage"):WaitForChild("VCRTextHelper"))
local TextRenderer = require(game:GetService("ReplicatedStorage"):WaitForChild("Text"))
local VCR_FONT = require(game:GetService("ReplicatedStorage"):WaitForChild("Text").CustomFonts.VCR_OSD_MONO)

local function renderVCR(group, text, color, size, xAlign, yAlign)
	local old = group:FindFirstChild("TextHolder")
	if old then old:Destroy() end
	local holder = Instance.new("Frame")
	holder.Name = "TextHolder"
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.Parent = group
	local shadow = Instance.new("Frame")
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.Position = UDim2.fromOffset(3, 4)
	shadow.BackgroundTransparency = 1
	shadow.ZIndex = 1
	shadow.Parent = holder
	VCRTextHelper.Create(shadow, text, { Size = size, Color = Color3.fromRGB(6, 12, 26), Transparency = 0.15, XAlignment = xAlign, YAlignment = yAlign, Dynamic = false })
	local main = Instance.new("Frame")
	main.Size = UDim2.fromScale(1, 1)
	main.BackgroundTransparency = 1
	main.ZIndex = 2
	main.Parent = holder
	VCRTextHelper.Create(main, text, { Size = size, Color = color, Transparency = 0, XAlignment = xAlign, YAlignment = yAlign, Dynamic = false })
end

local CFG = {}
CFG.MAX_DRAG = 18
CFG.MAX_SPEED = 340
CFG.POWER_EXP = 1
CFG.MIN_LAUNCH = 45
CFG.FRICTION = 0.32
CFG.LINEAR_BLEED = 6
CFG.STOP_SPEED = 5
CFG.READY_SPEED = 7
CFG.MIN_DRAG = 2
CFG.AIM_SMOOTH_RATE = 14
CFG.HORIZON_EPS = 0.05
CFG.ARROW_Y = 0.5
CFG.ARROW_SCALE = 0.34
CFG.SHAFT_WIDTH = 1.2
CFG.DISC_RADIUS = 1.8
CFG.ARROW_FADE_SPEED = 16
CFG.HOVER_GAP = 0.05
CFG.CAM_MIN_Y = 1.2
CFG.TURN_RATE = 2.2
CFG.STEER_MIN_SPEED = 12
CFG.CARVE_DRAG = 0.1
CFG.LEAN_MAX = math.rad(16)
CFG.LEAN_RESP = 8
CFG.CAM_ROLL_MAX = math.rad(11)
CFG.CAM_ROLL_RESP = 7
CFG.AIR_SPIN_DECAY = 1.6
CFG.CAM_FOV_RESP = 4
CFG.CAM_SHAKE_DECAY = 6
CFG.GRAVITY = 95
CFG.GROUND_STICK = 4
CFG.SLOPE_ACCEL = 1.4
CFG.DOWNHILL_GLIDE = 0.62
CFG.TAP_TIME = 0.16
CFG.SCOOT_SPEED = 60
CFG.WALL_MIN_SPEED = 65
CFG.WALL_DETECT = 4.2
CFG.WALL_MAX_TIME = 2.2
CFG.WALL_STICK = 10
CFG.WALL_GRAV = 0.22
CFG.WALL_JUMP_OUT = 70
CFG.WALL_JUMP_UP = 85
CFG.WALL_COOLDOWN = 0.45
CFG.JUMP_SPEED = 62
CFG.FLIP_RATE = math.rad(480)
CFG.FLIP_SLACK = math.rad(35)
CFG.SPIN_RATE = math.rad(360)
CFG.AIR_LEVEL_RESP = 2.5
CFG.TRICK_MIN_AIRTIME = 0.35
CFG.UP_SMOOTH_RESP = 22
CFG.HOVER_RESP = 20
CFG.HOVER_VMAX = 250
CFG.RAGDOLL_TIME = 1.2
CFG.UPRIGHT_DOT = 0.5
CFG.PTS_FLIP = 100
CFG.PTS_SPIN = 70
CFG.PTS_BIGAIR = 150
CFG.PTS_ROLL = 80
CFG.ROLL_RATE = math.rad(400)
CFG.GRAB_MULT = 2
CFG.GRAB_SENS = 2
CFG.BIG_AIR_TIME = 1.6
CFG.COMBO_COLOR = Color3.fromRGB(150, 226, 255)
CFG.SUCCESS_COLOR = Color3.fromRGB(120, 255, 160)
CFG.FAIL_COLOR = Color3.fromRGB(255, 80, 80)

local controls
do
	local ps = player:FindFirstChild("PlayerScripts") or player:WaitForChild("PlayerScripts")
	local pm = ps:FindFirstChild("PlayerModule")
	if pm then
		local ok, mod = pcall(require, pm)
		if ok and mod and mod.GetControls then
			controls = mod:GetControls()
		end
	end
end

local character, humanoid, root, align
local footOffset = 3
local skiReach = 2.5
local gliding = false
local facing = Vector3.new(0, 0, 1)
local aiming = false
local aimPressTime = 0
local aimVec = Vector3.new(0, 0, 1)
local arrowAlpha = 0
local steerLeft = false
local steerRight = false
local lean = 0
local camRoll = 0
local camShake = 0
local fovPunch = 0
local airPitchVel = 0
local airYawVel = 0
local airRollVel = 0
local cinematic = false
local walkMode = false
local walkMutedRunningId = nil
local grabHeld = false
local grabbing = false
local keyRollL = false
local keyRollR = false
local rollAccum = 0
local prevRollN = 0
local cRolls = 0
local cGrab = false
local setGrab
local vel = Vector3.zero
local airborne = false
local wallRunning = false
local wallNormal = Vector3.yAxis
local wallRunTime = 0
local wallCD = 0
local airCF = CFrame.identity
local flipAccum = 0
local spinAccum = 0
local airTime = 0
local jumpQueued = false
local lastNormal = Vector3.yAxis
local smoothUp = Vector3.yAxis
local keyFwd = false
local keyBack = false
local comboCount = 0
local comboPoints = 0
local cFlips = 0
local cSpins = 0
local cBigAir = false
local cFlipSign = 1
local cBoost = 0
local groundBankToken = 0
local GROUND_COMBO_GRACE = 1.2
local bankCombo
local prevFlipN = 0
local prevSpinN = 0
local totalScore = 0
local comboToken = 0
local ragdolling = false
local ragdollUntil = 0
local ragdollData = nil

local arrowFolder = Instance.new("Folder")
arrowFolder.Name = "SkiAimArrow"
arrowFolder.Parent = Workspace

local function newArrowPart(name, isDisc)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Transparency = 1
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(1, 0.2, 1)
	if isDisc then p.Shape = Enum.PartType.Cylinder end
	p.Parent = arrowFolder
	return p
end

local shaft = newArrowPart("Shaft")
local disc = newArrowPart("Disc", true)

local function powerColor(frac)
	return Color3.fromHSV((1 - frac) * 0.33, 1, 1)
end

local PlayerGui = player:WaitForChild("PlayerGui")
local POWER_BASE_OFFSET = Vector3.new(3.1, 0.3, 0)
local powerBillboard = Instance.new("BillboardGui")
powerBillboard.Name = "SkiPowerGui"
powerBillboard.Size = UDim2.fromScale(2.8, 0.9)
powerBillboard.StudsOffset = POWER_BASE_OFFSET
powerBillboard.AlwaysOnTop = true
powerBillboard.LightInfluence = 0
powerBillboard.MaxDistance = 250
powerBillboard.Enabled = false
powerBillboard.ResetOnSpawn = false
powerBillboard.Parent = PlayerGui

local powerLabel = Instance.new("TextLabel")
powerLabel.Name = "PowerLabel"
powerLabel.AnchorPoint = Vector2.new(0.5, 0.5)
powerLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
powerLabel.Size = UDim2.new(1, 0, 1, 0)
powerLabel.BackgroundTransparency = 1
powerLabel.Font = Enum.Font.Cartoon
powerLabel.Text = "Power: 1"
powerLabel.TextScaled = true
powerLabel.TextColor3 = Color3.fromRGB(90, 255, 100)
powerLabel.TextStrokeTransparency = 1
powerLabel.Parent = powerBillboard

local powerStroke = Instance.new("UIStroke")
powerStroke.Thickness = 2.5
powerStroke.Color = Color3.fromRGB(0, 0, 0)
powerStroke.Transparency = 1
powerStroke.Parent = powerLabel

local TRICK_BASE = Vector3.new(0, 4.2, 0)
local trickBillboard = Instance.new("BillboardGui")
trickBillboard.Name = "SkiTrickGui"
trickBillboard.Size = UDim2.fromScale(7, 1.5)
trickBillboard.StudsOffset = TRICK_BASE
trickBillboard.AlwaysOnTop = true
trickBillboard.LightInfluence = 0
trickBillboard.MaxDistance = 400
trickBillboard.Enabled = false
trickBillboard.ResetOnSpawn = false
trickBillboard.Parent = PlayerGui

local trickLabel = Instance.new("TextLabel")
trickLabel.Name = "TrickLabel"
trickLabel.AnchorPoint = Vector2.new(0.5, 0.5)
trickLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
trickLabel.Size = UDim2.new(1, 0, 1, 0)
trickLabel.BackgroundTransparency = 1
trickLabel.Font = Enum.Font.Cartoon
trickLabel.Text = ""
trickLabel.TextScaled = true
trickLabel.TextColor3 = Color3.fromRGB(150, 226, 255)
trickLabel.TextTransparency = 1
trickLabel.Parent = trickBillboard

local trickStroke = Instance.new("UIStroke")
trickStroke.Thickness = 3
trickStroke.Color = Color3.fromRGB(18, 48, 90)
trickStroke.Transparency = 1
trickStroke.Parent = trickLabel

local trickScale = Instance.new("UIScale")
trickScale.Scale = 1
trickScale.Parent = trickLabel

local SoundService = game:GetService("SoundService")
local sndFolder = Instance.new("Folder")
sndFolder.Name = "SkiComboSounds"
sndFolder.Parent = SoundService
local function newSnd(id, vol)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.Volume = vol or 0.275
	s.Parent = sndFolder
	return s
end
local SND_ESCALATE = {
	newSnd(102328620810324), newSnd(124669085562961), newSnd(114531385777225),
	newSnd(132769240199451), newSnd(115554363346808), newSnd(87521708119139),
}
local SND_FULLCOMBO = newSnd(131479109784059, 0.35)
local SND_SUCCESS = newSnd(92388304439489, 0.35)
local SND_FAIL = newSnd(92056926389330, 0.35)
local function playSnd(s)
	if s then
		s.TimePosition = 0
		s:Play()
	end
end

do
	for _, s in ipairs(sndFolder:GetChildren()) do
		if s:IsA("Sound") then
			local p = Instance.new("PitchShiftSoundEffect")
			p.Octave = 0.78
			p.Enabled = false
			p.Parent = s
			local d = Instance.new("DistortionSoundEffect")
			d.Level = 0.4
			d.Enabled = false
			d.Parent = s
		end
	end
	local isNight = false
	local function inMemory()
		return player:GetAttribute("InMemory") == true
	end
	local function setNightAudio(on)
		for _, s in ipairs(sndFolder:GetChildren()) do
			for _, fx in ipairs(s:GetChildren()) do
				if fx:IsA("PitchShiftSoundEffect") or fx:IsA("DistortionSoundEffect") then
					fx.Enabled = on
				end
			end
		end
	end
	local function updateNightAudio()
		setNightAudio(isNight and not inMemory())
	end
	task.spawn(function()
		local weather = game:GetService("ReplicatedStorage"):WaitForChild("WeatherState", 15)
		if weather then
			isNight = (weather:GetAttribute("State") == "night")
			updateNightAudio()
			weather.OnClientEvent:Connect(function(state)
				isNight = (state == "night")
				updateNightAudio()
			end)
			weather:GetAttributeChangedSignal("State"):Connect(function()
				isNight = (weather:GetAttribute("State") == "night")
				updateNightAudio()
			end)
		end
	end)
	player:GetAttributeChangedSignal("InMemory"):Connect(updateNightAudio)
end

local function fmtNum(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return out
end

local comboGui = Instance.new("ScreenGui")
comboGui.Name = "SkiComboUI"
comboGui.ResetOnSpawn = false
comboGui.IgnoreGuiInset = true
comboGui.DisplayOrder = 60
comboGui.Parent = PlayerGui

local comboHolder = Instance.new("Frame")
comboHolder.Name = "Holder"
comboHolder.AnchorPoint = Vector2.new(0, 0)
comboHolder.Position = UDim2.fromScale(0, 0)
comboHolder.Size = UDim2.fromScale(1, 1)
comboHolder.BackgroundTransparency = 1
comboHolder.ZIndex = 3
comboHolder.Parent = comboGui

local TRICKS_POS = UDim2.new(1, -34, 1, -70)
local POINTS_POS = UDim2.new(1, -34, 1, -22)

local failFlash = Instance.new("Frame")
failFlash.Name = "FailFlash"
failFlash.Size = UDim2.new(1, 0, 1, 0)
failFlash.BackgroundColor3 = Color3.fromRGB(150, 18, 18)
failFlash.BackgroundTransparency = 1
failFlash.BorderSizePixel = 0
failFlash.ZIndex = 2
failFlash.Parent = comboGui

local tricksLabel = Instance.new("CanvasGroup")
tricksLabel.Name = "Tricks"
tricksLabel.AnchorPoint = Vector2.new(1, 1)
tricksLabel.Position = TRICKS_POS
tricksLabel.Size = UDim2.new(0, 820, 0, 40)
tricksLabel.BackgroundTransparency = 1
tricksLabel.GroupTransparency = 1
tricksLabel.ZIndex = 3
tricksLabel.Parent = comboHolder
local tricksScale = Instance.new("UIScale")
tricksScale.Parent = tricksLabel

local function setTricks(text, color)
	renderVCR(tricksLabel, text, color, 24, "Right", "Bottom")
end

local pointsLabel = Instance.new("CanvasGroup")
pointsLabel.Name = "Points"
pointsLabel.AnchorPoint = Vector2.new(1, 1)
pointsLabel.Position = POINTS_POS
pointsLabel.Size = UDim2.new(0, 520, 0, 64)
pointsLabel.BackgroundTransparency = 1
pointsLabel.GroupTransparency = 1
pointsLabel.ZIndex = 3
pointsLabel.Parent = comboHolder
local pointsGrad = Instance.new("UIGradient")
pointsGrad.Rotation = 90
pointsGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 224, 255)),
})
pointsGrad.Parent = pointsLabel
local pointsScale = Instance.new("UIScale")
pointsScale.Parent = pointsLabel

local function setPoints(text, color)
	renderVCR(pointsLabel, text, color, 44, "Right", "Bottom")
end

local BOOST_COOLDOWN = 5
local boostReadyAt = 0

local boostBarTrack = Instance.new("Frame")
boostBarTrack.Name = "BoostCooldown"
boostBarTrack.AnchorPoint = Vector2.new(1, 1)
boostBarTrack.Position = UDim2.new(1, -34, 1, -6)
boostBarTrack.Size = UDim2.fromOffset(260, 7)
boostBarTrack.BackgroundColor3 = Color3.fromRGB(10, 16, 22)
boostBarTrack.BackgroundTransparency = 0.35
boostBarTrack.BorderSizePixel = 0
boostBarTrack.Visible = false
boostBarTrack.ZIndex = 3
boostBarTrack.Parent = comboHolder
local boostTrackStroke = Instance.new("UIStroke")
boostTrackStroke.Color = Color3.fromRGB(0, 0, 0)
boostTrackStroke.Thickness = 2
boostTrackStroke.Transparency = 0.15
boostTrackStroke.LineJoinMode = Enum.LineJoinMode.Miter
boostTrackStroke.Parent = boostBarTrack

local boostFill = Instance.new("Frame")
boostFill.Name = "Fill"
boostFill.AnchorPoint = Vector2.new(1, 0.5)
boostFill.Position = UDim2.fromScale(1, 0.5)
boostFill.Size = UDim2.new(1, 0, 1, 0)
boostFill.BackgroundColor3 = CFG.COMBO_COLOR
boostFill.BorderSizePixel = 0
boostFill.ZIndex = 4
boostFill.Parent = boostBarTrack

RunService.RenderStepped:Connect(function()
	local remain = boostReadyAt - os.clock()
	if remain > 0 then
		if not boostBarTrack.Visible then boostBarTrack.Visible = true end
		boostFill.Size = UDim2.new(math.clamp(remain / BOOST_COOLDOWN, 0, 1), 0, 1, 0)
	elseif boostBarTrack.Visible then
		boostBarTrack.Visible = false
	end
end)

local wipeLabel = Instance.new("CanvasGroup")
wipeLabel.Name = "Wipeout"
wipeLabel.AnchorPoint = Vector2.new(0.5, 0.5)
wipeLabel.Position = UDim2.new(0.5, 0, 0.4, 0)
wipeLabel.Size = UDim2.new(0.9, 0, 0, 130)
wipeLabel.BackgroundTransparency = 1
wipeLabel.GroupTransparency = 1
wipeLabel.Visible = false
wipeLabel.ZIndex = 4
wipeLabel.Parent = comboGui
local wipeScale = Instance.new("UIScale")
wipeScale.Parent = wipeLabel

local function setWipe()
	renderVCR(wipeLabel, "WIPEOUT!", Color3.fromRGB(255, 72, 72), 104, "Center", "Center")
end

local function easeOutBack(t)
	local c1 = 1.70158
	local c3 = c1 + 1
	local x = t - 1
	return 1 + c3 * x * x * x + c1 * x * x
end

local function updatePowerGui(frac, alpha)
	if alpha <= 0.01 then
		if powerBillboard.Enabled then powerBillboard.Enabled = false end
		return
	end
	powerBillboard.Enabled = true
	local power = math.clamp(math.floor(frac * 100 + 0.5), 1, 100)
	local color
	if power >= 100 then
		color = Color3.fromRGB(255, 70, 70)
		local jx = (math.random() - 0.5) * 0.16
		local jy = (math.random() - 0.5) * 0.16
		powerBillboard.StudsOffset = POWER_BASE_OFFSET + Vector3.new(jx, jy, 0)
	else
		color = powerColor(frac)
		powerBillboard.StudsOffset = POWER_BASE_OFFSET
	end
	powerLabel.Text = "Power: " .. power
	powerLabel.TextColor3 = color
	powerLabel.TextTransparency = 1 - alpha
	powerStroke.Transparency = 1 - alpha
end

local function hideArrow()
	shaft.Transparency = 1
	disc.Transparency = 1
end

local function groundParams()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, arrowFolder }
	return params
end

local function groundYUnder(x, z, fallback)
	local originY = (root and root.Position.Y or CFG.ARROW_Y) + 14
	local res = Workspace:Raycast(Vector3.new(x, originY, z), Vector3.new(0, -500, 0), groundParams())
	if res then return res.Position.Y end
	return fallback
end

local function placeLine(part, p1, p2, width)
	local d = p2 - p1
	local len = d.Magnitude
	if len < 0.01 then part.Transparency = 1 return end
	local mid = (p1 + p2) * 0.5
	part.Size = Vector3.new(width, 0.2, len)
	part.CFrame = CFrame.lookAt(mid, mid + d.Unit)
end

local function renderArrow(originXZ, dir, drag, frac, alpha)
	local col = powerColor(frac)
	shaft.Color = col
	disc.Color = col
	local at = 1 - alpha

	local groundY = groundYUnder(originXZ.X, originXZ.Z, CFG.ARROW_Y)
	local start = Vector3.new(originXZ.X, groundY + 0.35, originXZ.Z)
	local visLen = drag * CFG.ARROW_SCALE
	local tip = start + dir * visLen

	if visLen > 0.4 then
		placeLine(shaft, start, tip, CFG.SHAFT_WIDTH)
		shaft.Transparency = at
	else
		shaft.Transparency = 1
	end

	local pulse = 1 + 0.1 * math.sin(os.clock() * 6)
	local r = CFG.DISC_RADIUS * pulse * (0.3 + 0.7 * alpha)
	disc.Size = Vector3.new(0.14, r * 2, r * 2)
	disc.CFrame = CFrame.new(Vector3.new(originXZ.X, groundY + 0.35, originXZ.Z)) * CFrame.Angles(0, 0, math.pi / 2)
	disc.Transparency = 1 - 0.85 * alpha
end

local function measureFootOffset()
	local lowest = math.huge
	for _, p in ipairs(character:GetDescendants()) do
		if p:IsA("BasePart") then
			local b = p.Position.Y - p.Size.Y * 0.5
			if b < lowest then lowest = b end
		end
	end
	if lowest == math.huge then return 3 end
	local rp = root.Position
	local reach = 0
	for _, p in ipairs(character:GetDescendants()) do
		if p:IsA("BasePart") then
			local b = p.Position.Y - p.Size.Y * 0.5
			if b < lowest + 1.5 then
				local dx = p.Position.X - rp.X
				local dz = p.Position.Z - rp.Z
				local r = math.sqrt(dx * dx + dz * dz) + math.max(p.Size.X, p.Size.Z) * 0.5
				if r > reach then reach = r end
			end
		end
	end
	skiReach = reach
	return rp.Y - lowest
end

local function setupCharacter(char)
	character = char
	walkMode = false
	humanoid = char:WaitForChild("Humanoid")
	root = char:WaitForChild("HumanoidRootPart")
	gliding = false
	aiming = false
	arrowAlpha = 0
	steerLeft = false
	steerRight = false
	lean = 0
	vel = Vector3.zero
	airborne = false
	jumpQueued = false
	keyFwd = false
	keyBack = false
	smoothUp = Vector3.yAxis
	ragdolling = false
	ragdollData = nil
	comboCount = 0
	comboPoints = 0
	cFlips = 0
	cSpins = 0
	cBigAir = false
	cRolls = 0
	prevFlipN = 0
	prevSpinN = 0
	prevRollN = 0
	cGrab = false
	grabbing = false
	grabHeld = false
	keyRollL = false
	keyRollR = false
	airRollVel = 0
	rollAccum = 0
	pointsLabel.GroupTransparency = 1
	pointsLabel.Visible = false
	tricksLabel.GroupTransparency = 1
	tricksLabel.Visible = false
	wipeLabel.Visible = false
	failFlash.BackgroundTransparency = 1
	pointsGrad.Enabled = true
	hideArrow()

	local head = char:FindFirstChild("Head") or char:WaitForChild("Head", 5)
	if head then
		powerBillboard.Adornee = head
		trickBillboard.Adornee = head
	end
	powerBillboard.Enabled = false
	trickBillboard.Enabled = false

	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("ForceField") then c:Destroy() end
	end
	char.ChildAdded:Connect(function(c)
		if c:IsA("ForceField") then c:Destroy() end
	end)

	footOffset = measureFootOffset()

	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	humanoid.AutoRotate = false
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid.PlatformStand = true
	if controls then controls:Disable() end

	local att = root:FindFirstChild("SkiOrientAtt")
	if not att then
		att = Instance.new("Attachment")
		att.Name = "SkiOrientAtt"
		att.Parent = root
	end
	local existing = root:FindFirstChild("SkiAlign")
	if existing then existing:Destroy() end
	align = Instance.new("AlignOrientation")
	align.Name = "SkiAlign"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.RigidityEnabled = false
	align.Responsiveness = 55
	align.MaxTorque = 1000000
	align.Parent = root
	facing = root.CFrame.LookVector
	camera.CameraType = Enum.CameraType.Custom
end


local function isGrounded()
	if not root then return false end
	local res = Workspace:Raycast(root.Position, Vector3.new(0, -(footOffset + 6), 0), groundParams())
	return res ~= nil
end

local function currentFlatSpeed()
	if not root then return 0 end
	local v = root.AssemblyLinearVelocity
	return Vector3.new(v.X, 0, v.Z).Magnitude
end

local function rawAim()
	if not root then return nil end
	local planeY = root.Position.Y - footOffset
	local loc = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(loc.X, loc.Y)
	local origin, dir = ray.Origin, ray.Direction
	local gp
	if dir.Y < -CFG.HORIZON_EPS then
		local t = -(origin.Y - planeY) / dir.Y
		gp = origin + dir * t
	else
		local flat = Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude < 1e-3 then
			local lv = camera.CFrame.LookVector
			flat = Vector3.new(lv.X, 0, lv.Z)
		end
		if flat.Magnitude < 1e-3 then return nil end
		gp = Vector3.new(root.Position.X, planeY, root.Position.Z) + flat.Unit * (CFG.MAX_DRAG * 4)
	end
	local v = Vector3.new(gp.X - root.Position.X, 0, gp.Z - root.Position.Z)
	if v.Magnitude > CFG.MAX_DRAG then
		v = v.Unit * CFG.MAX_DRAG
	end
	return v
end

local function addShake(a)
	if a > camShake then camShake = a end
end

local function launch(dir, speed)
	if not root then return end
	facing = dir
	gliding = true
	airborne = false
	if align then align.RigidityEnabled = false end
	vel = Vector3.new(dir.X * speed, 0, dir.Z * speed)
	root.AssemblyLinearVelocity = vel
	addShake(0.45)
	fovPunch = 14
end

CFG.BOOST_FLOOR = 200
CFG.BOOST_ADD = 130
CFG.BOOST_CEIL = 420
CFG.PTS_BOOST = 120

player.CharacterAdded:Connect(setupCharacter)
if player.Character then
	task.defer(setupCharacter, player.Character)
end

UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if cinematic or walkMode or ragdolling or not root or gliding then return end
	if player:GetAttribute("SkiHoverSelf") then return end
	if currentFlatSpeed() > CFG.READY_SPEED then return end
	if not isGrounded() then return end
	aiming = true
	aimPressTime = os.clock()
	local raw = rawAim()
	if raw and raw.Magnitude > 0.5 then
		aimVec = raw
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if not aiming then return end
	aiming = false
	if not root then return end
	if os.clock() - aimPressTime < CFG.TAP_TIME then
		local d = Vector3.new(aimVec.X, 0, aimVec.Z)
		local dir = (d.Magnitude > 0.5) and d.Unit or facing
		if dir and dir.Magnitude > 0.1 then
			launch(dir, CFG.SCOOT_SPEED)
		end
		return
	end
	local mag = aimVec.Magnitude
	if mag < CFG.MIN_DRAG then return end
	local drag = math.min(mag, CFG.MAX_DRAG)
	local frac = drag / CFG.MAX_DRAG
	local speed = math.max(CFG.MIN_LAUNCH, CFG.MAX_SPEED * frac ^ CFG.POWER_EXP)
	launch(-aimVec.Unit, speed)
end)

UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if cinematic or walkMode then return end
	local k = input.KeyCode
	if k == Enum.KeyCode.A or k == Enum.KeyCode.Left then
		steerLeft = true
	elseif k == Enum.KeyCode.D or k == Enum.KeyCode.Right then
		steerRight = true
	elseif k == Enum.KeyCode.W or k == Enum.KeyCode.Up then
		keyFwd = true
	elseif k == Enum.KeyCode.S or k == Enum.KeyCode.Down then
		keyBack = true
	elseif k == Enum.KeyCode.Q then
		keyRollL = true
	elseif k == Enum.KeyCode.E then
		grabHeld = false
	elseif k == Enum.KeyCode.Space then
		if not airborne then jumpQueued = true end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local k = input.KeyCode
	if k == Enum.KeyCode.A or k == Enum.KeyCode.Left then
		steerLeft = false
	elseif k == Enum.KeyCode.D or k == Enum.KeyCode.Right then
		steerRight = false
	elseif k == Enum.KeyCode.W or k == Enum.KeyCode.Up then
		keyFwd = false
	elseif k == Enum.KeyCode.S or k == Enum.KeyCode.Down then
		keyBack = false
	elseif k == Enum.KeyCode.Q then
		keyRollL = false
	elseif k == Enum.KeyCode.E then
		grabHeld = false
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if aiming and root then
		local raw = rawAim()
		if raw then
			aimVec = aimVec:Lerp(raw, 1 - math.exp(-CFG.AIM_SMOOTH_RATE * dt))
		end
	end
	local target = (aiming and root) and 1 or 0
	arrowAlpha = arrowAlpha + (target - arrowAlpha) * (1 - math.exp(-CFG.ARROW_FADE_SPEED * dt))

	local frac = 0
	if root and aimVec.Magnitude > 0.5 then
		frac = math.min(aimVec.Magnitude, CFG.MAX_DRAG) / CFG.MAX_DRAG
	end
	updatePowerGui(frac, arrowAlpha)

	if arrowAlpha < 0.003 and target == 0 then
		hideArrow()
		return
	end
	if root and aimVec.Magnitude > 0.5 then
		local drag = math.min(aimVec.Magnitude, CFG.MAX_DRAG)
		renderArrow(root.Position, aimVec.Unit, drag, frac, arrowAlpha)
	end
end)

local trickToken = 0
local function showTrick(text)
	trickToken += 1
	local my = trickToken
	trickLabel.Text = text
	trickBillboard.Enabled = true
	trickLabel.TextTransparency = 0
	trickStroke.Transparency = 0
	trickScale.Scale = 0.5
	trickBillboard.StudsOffset = TRICK_BASE
	TweenService:Create(trickScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.1 }):Play()
	TweenService:Create(trickBillboard, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = TRICK_BASE + Vector3.new(0, 2.4, 0) }):Play()
	task.delay(0.85, function()
		if trickToken ~= my then return end
		TweenService:Create(trickLabel, TweenInfo.new(0.45), { TextTransparency = 1 }):Play()
		TweenService:Create(trickStroke, TweenInfo.new(0.45), { Transparency = 1 }):Play()
		task.delay(0.5, function()
			if trickToken == my then trickBillboard.Enabled = false end
		end)
	end)
end

local function buildTrickText(flipSigned, flips, spins)
	local segs = {}
	if flips > 0 then
		local nm = (flipSigned < 0) and "FRONTFLIP" or "BACKFLIP"
		if flips > 1 then nm = nm .. " X" .. flips end
		segs[#segs + 1] = nm
	end
	if spins > 0 then
		segs[#segs + 1] = (spins * 360) .. " SPIN"
	end
	if #segs == 0 then return "NICE!" end
	return table.concat(segs, "  +  ") .. "!"
end

local function enterAir()
	groundBankToken += 1
	airborne = true
	airTime = 0
	flipAccum = 0
	spinAccum = 0
	airPitchVel = 0
	airYawVel = 0
	airRollVel = 0
	rollAccum = 0
	grabbing = false
	gliding = true
	local n = lastNormal
	if n.Magnitude < 0.001 then n = Vector3.yAxis end
	local fwd = facing - n * facing:Dot(n)
	if fwd.Magnitude < 0.01 then fwd = Vector3.new(facing.X, 0, facing.Z) end
	if fwd.Magnitude < 0.01 then fwd = Vector3.new(0, 0, 1) end
	airCF = CFrame.lookAt(Vector3.zero, fwd.Unit, n)
	if align then align.RigidityEnabled = true end
end

local function comboText()
	local segs = {}
	if cBoost > 0 then segs[#segs + 1] = (cBoost > 1) and ("SPEED BOOST X" .. cBoost) or "SPEED BOOST" end
	if cBigAir then segs[#segs + 1] = "BIG AIR" end
	if cFlips > 0 and cSpins > 0 then
		segs[#segs + 1] = (cFlips * 360 + cSpins * 180) .. " CORKSCREW"
	elseif cFlips > 0 then
		local nm = (cFlipSign < 0) and "FRONTFLIP" or "BACKFLIP"
		local prefix = ({ "", "DOUBLE ", "TRIPLE ", "QUAD " })[cFlips]
		if not prefix then prefix = cFlips .. "X " end
		segs[#segs + 1] = prefix .. nm
	elseif cSpins > 0 then
		segs[#segs + 1] = (cSpins * 180) .. " SPIN"
	end
	if cRolls > 0 then
		segs[#segs + 1] = (cRolls > 1) and ("ROLL X" .. cRolls) or "BARREL ROLL"
	end
	local text = table.concat(segs, " + ")
	if cGrab and #segs > 0 then
		text = "GRABBED " .. text
	end
	return text
end

local function comboReset()
	comboCount = 0
	comboPoints = 0
	cFlips = 0
	cSpins = 0
	cBigAir = false
	cRolls = 0
	prevFlipN = 0
	prevSpinN = 0
	prevRollN = 0
	cGrab = false
	cBoost = 0
end

local comboHideTweens = {}
local function cancelComboHide()
	for _, tw in ipairs(comboHideTweens) do
		pcall(function() tw:Cancel() end)
	end
	comboHideTweens = {}
end

local function hideComboText(dur)
	dur = dur or 0.35
	cancelComboHide()
	local my = comboToken
	local ti = TweenInfo.new(dur, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	local pOut = POINTS_POS + UDim2.fromOffset(160, 0)
	local tOut = TRICKS_POS + UDim2.fromOffset(160, 0)
	local pt = TweenService:Create(pointsLabel, ti, { Position = pOut, GroupTransparency = 1 })
	pt.Completed:Connect(function()
		if comboToken ~= my then return end
		pointsLabel.Visible = false
		pointsLabel.Position = POINTS_POS
	end)
	local tt = TweenService:Create(tricksLabel, ti, { Position = tOut, GroupTransparency = 1 })
	tt.Completed:Connect(function()
		if comboToken ~= my then return end
		tricksLabel.Visible = false
		tricksLabel.Position = TRICKS_POS
	end)
	comboHideTweens = { pt, tt }
	pt:Play()
	tt:Play()
end

local function updateComboUI()
	comboToken += 1
	cancelComboHide()
	pointsGrad.Enabled = true
	setPoints(fmtNum(comboPoints) .. "  X" .. comboCount, Color3.fromRGB(255, 255, 255))
	setTricks(comboText(), CFG.COMBO_COLOR)
	pointsLabel.Visible = true
	tricksLabel.Visible = true
	pointsLabel.Position = POINTS_POS
	pointsLabel.GroupTransparency = 0
	tricksLabel.GroupTransparency = 0
	pointsScale.Scale = 1.45
	TweenService:Create(pointsScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	tricksLabel.Position = TRICKS_POS + UDim2.fromOffset(46, 0)
	tricksScale.Scale = 1.18
	TweenService:Create(tricksLabel, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = TRICKS_POS }):Play()
	TweenService:Create(tricksScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function addTrick(pts)
	boostReadyAt = 0
	comboCount += 1
	if grabbing then cGrab = true end
	comboPoints += pts * comboCount * (grabbing and CFG.GRAB_MULT or 1)
	playSnd(SND_ESCALATE[math.min(comboCount, #SND_ESCALATE)])
	addShake(0.12)
	updateComboUI()
end

game:GetService("ReplicatedStorage"):WaitForChild("SpeedBoostHit").Event:Connect(function(hintDir)
	if not root or cinematic or walkMode or ragdolling then return end
	local horiz = Vector3.new(vel.X, 0, vel.Z)
	local curSpeed = horiz.Magnitude
	local dir
	if curSpeed > 30 then
		dir = horiz.Unit
	elseif typeof(hintDir) == "Vector3" then
		local h = Vector3.new(hintDir.X, 0, hintDir.Z)
		dir = (h.Magnitude > 0.01) and h.Unit or facing
	else
		dir = facing
	end
	local newSpeed = math.min(math.max(curSpeed, CFG.BOOST_FLOOR) + CFG.BOOST_ADD, CFG.BOOST_CEIL)
	vel = Vector3.new(dir.X * newSpeed, vel.Y, dir.Z * newSpeed)
	if not airborne then
		gliding = true
	end
	local cur = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(vel.X, cur.Y, vel.Z)
	fovPunch = math.max(fovPunch, 26)
	addShake(0.8)
	cBoost = cBoost + 1
	addTrick(CFG.PTS_BOOST)
	boostReadyAt = os.clock() + BOOST_COOLDOWN
	if not airborne then
		groundBankToken += 1
		local my = groundBankToken
		task.delay(GROUND_COMBO_GRACE, function()
			if my == groundBankToken and comboCount > 0 and not airborne and not ragdolling then
				bankCombo()
			end
		end)
	end
end)

function bankCombo()
	if comboCount == 0 then return end
	groundBankToken += 1
	totalScore += comboPoints
	if submitScoreEvent then submitScoreEvent:FireServer(totalScore) end
	if submitComboEvent then submitComboEvent:FireServer(comboPoints) end
	comboToken += 1
	local my = comboToken
	setPoints(fmtNum(comboPoints) .. "  X" .. comboCount, CFG.SUCCESS_COLOR)
	setTricks(comboText() .. "   SCORE " .. fmtNum(totalScore), CFG.SUCCESS_COLOR)
	pointsGrad.Enabled = false
	if comboCount >= 6 then playSnd(SND_FULLCOMBO) else playSnd(SND_SUCCESS) end
	if comboCount >= 4 then
		fovPunch = -24
		addShake(math.min(0.3 + 0.08 * comboCount, 0.8))
	end
	comboGlowEvent:Fire(comboCount)
	pointsScale.Scale = 1.32
	TweenService:Create(pointsScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	comboReset()
	task.delay(1.5, function()
		if comboToken == my then hideComboText(0.4) end
	end)
end

local function startRagdoll()
	if ragdolling or not character then return end
	ragdolling = true
	groundBankToken += 1
	ragdollUntil = os.clock() + CFG.RAGDOLL_TIME
	airborne = false
	gliding = false
	ragdollData = { motors = {}, extras = {}, collide = {} }
	pcall(function()
		if align then align.Enabled = false end
		for _, d in ipairs(character:GetDescendants()) do
			if d:IsA("Motor6D") and d.Part0 and d.Part1 then
				local a0 = Instance.new("Attachment")
				a0.CFrame = d.C0
				a0.Parent = d.Part0
				local a1 = Instance.new("Attachment")
				a1.CFrame = d.C1
				a1.Parent = d.Part1
				local bsc = Instance.new("BallSocketConstraint")
				bsc.Attachment0 = a0
				bsc.Attachment1 = a1
				bsc.LimitsEnabled = true
				bsc.TwistLimitsEnabled = true
				bsc.UpperAngle = 38
				bsc.TwistLowerAngle = -28
				bsc.TwistUpperAngle = 28
				bsc.Parent = d.Part1
				d.Enabled = false
				ragdollData.motors[#ragdollData.motors + 1] = d
				ragdollData.extras[#ragdollData.extras + 1] = bsc
				ragdollData.extras[#ragdollData.extras + 1] = a0
				ragdollData.extras[#ragdollData.extras + 1] = a1
			end
		end
		for _, p in ipairs(character:GetDescendants()) do
			if p:IsA("BasePart") and p ~= root then
				ragdollData.collide[#ragdollData.collide + 1] = { p, p.CanCollide }
				p.CanCollide = true
			end
		end
		root.AssemblyAngularVelocity = Vector3.new((math.random() - 0.5) * 14, (math.random() - 0.5) * 8, (math.random() - 0.5) * 14)
	end)
end

local function recoverRagdoll()
	ragdolling = false
	jumpQueued = false
	pcall(function()
		if ragdollData then
			for _, e in ipairs(ragdollData.extras) do if e then e:Destroy() end end
			for _, m in ipairs(ragdollData.motors) do if m and m.Parent then m.Enabled = true end end
			for _, rec in ipairs(ragdollData.collide) do
				if rec[1] and rec[1].Parent then rec[1].CanCollide = rec[2] end
			end
		end
		ragdollData = nil
		if align then align.Enabled = true end
		if root then
			local p = root.Position
			local f = Vector3.new(facing.X, 0, facing.Z)
			if f.Magnitude < 0.01 then f = Vector3.new(0, 0, 1) end
			root.CFrame = CFrame.lookAt(p + Vector3.new(0, 1, 0), p + Vector3.new(0, 1, 0) + f.Unit)
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end)
	vel = Vector3.zero
	airborne = false
	wallRunning = false
	gliding = false
	smoothUp = Vector3.yAxis
end

local function failCombo()
	playSnd(SND_FAIL)
	addShake(1.8)
	comboToken += 1
	local my = comboToken
	failFlash.BackgroundTransparency = 0.35
	TweenService:Create(failFlash, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	setWipe()
	wipeLabel.Visible = true
	wipeLabel.GroupTransparency = 0
	wipeScale.Scale = 2.4
	TweenService:Create(wipeScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.spawn(function()
		for _ = 1, 12 do
			if comboToken ~= my then break end
			wipeLabel.Position = UDim2.new(0.5, (math.random() - 0.5) * 26, 0.4, (math.random() - 0.5) * 18)
			task.wait(0.025)
		end
		if comboToken == my then wipeLabel.Position = UDim2.new(0.5, 0, 0.4, 0) end
	end)
	task.delay(0.75, function()
		if comboToken ~= my then return end
		local wt = TweenService:Create(wipeLabel, TweenInfo.new(0.4), { GroupTransparency = 1 })
		wt.Completed:Connect(function() wipeLabel.Visible = false end)
		wt:Play()
	end)
	if comboCount > 0 then
		pointsGrad.Enabled = false
		setPoints(fmtNum(comboPoints) .. "  X" .. comboCount, CFG.FAIL_COLOR)
		setTricks("WIPEOUT", CFG.FAIL_COLOR)
		hideComboText(0.5)
	end
	comboReset()
	startRagdoll()
end

RunService.Heartbeat:Connect(function(dt)
	if not root then return end
	if cinematic or walkMode then return end
	if ragdolling then
		if os.clock() >= ragdollUntil then recoverRagdoll() end
		return
	end
	local pos = root.Position
	if setGrab then setGrab(grabHeld) end
	local res = Workspace:Raycast(pos, Vector3.new(0, -(footOffset + CFG.GROUND_STICK), 0), groundParams())
	local steer = (steerRight and 1 or 0) - (steerLeft and 1 or 0)
	local pitchIn = (keyFwd and 1 or 0) - (keyBack and 1 or 0)
	local rollIn = (keyRollR and 1 or 0) - (keyRollL and 1 or 0)
	local leanTarget = 0

	if wallCD > 0 then wallCD = math.max(0, wallCD - dt) end

	if airborne and not wallRunning and wallCD <= 0 then
		local hor = Vector3.new(vel.X, 0, vel.Z)
		local hs = hor.Magnitude
		if hs > CFG.WALL_MIN_SPEED then
			local fdir = hor.Unit
			local sdir = fdir:Cross(Vector3.yAxis)
			for _, s in ipairs({ 1, -1 }) do
				local hit = Workspace:Raycast(pos, sdir * (s * CFG.WALL_DETECT), groundParams())
				if hit and math.abs(hit.Normal.Y) < 0.35 then
					wallRunning = true
					wallNormal = hit.Normal
					wallRunTime = 0
					airborne = false
					lastNormal = Vector3.yAxis
					if align then align.RigidityEnabled = true end
					addShake(0.25)
					fovPunch = 8
					break
				end
			end
		end
	end

	if wallRunning then
		wallRunTime += dt
		local probe = Workspace:Raycast(pos, -wallNormal * (CFG.WALL_DETECT + 2), groundParams())
		local hs = Vector3.new(vel.X, 0, vel.Z).Magnitude
		local stop = (not probe) or math.abs(probe.Normal.Y) >= 0.35 or hs < CFG.WALL_MIN_SPEED * 0.5 or wallRunTime > CFG.WALL_MAX_TIME or res ~= nil
		if jumpQueued and not stop then
			jumpQueued = false
			local tang = vel - wallNormal * vel:Dot(wallNormal)
			local th = Vector3.new(tang.X, 0, tang.Z)
			facing = (th.Magnitude > 0.1) and th.Unit or facing
			vel = th + wallNormal * CFG.WALL_JUMP_OUT + Vector3.new(0, CFG.WALL_JUMP_UP, 0)
			wallRunning = false
			wallCD = CFG.WALL_COOLDOWN
			lastNormal = Vector3.yAxis
			enterAir()
			addShake(0.6)
			fovPunch = 16
			root.AssemblyLinearVelocity = vel
			lean = lean + (leanTarget - lean) * (1 - math.exp(-CFG.LEAN_RESP * dt))
			return
		end
		if stop then
			wallRunning = false
			wallCD = CFG.WALL_COOLDOWN
			local th = Vector3.new(vel.X, 0, vel.Z)
			facing = (th.Magnitude > 0.1) and th.Unit or facing
			lastNormal = Vector3.yAxis
			enterAir()
			root.AssemblyLinearVelocity = vel
			lean = lean + (leanTarget - lean) * (1 - math.exp(-CFG.LEAN_RESP * dt))
			return
		end
		wallNormal = probe.Normal
		vel = vel - wallNormal * vel:Dot(wallNormal)
		local standErr = math.clamp(probe.Distance - (footOffset + 0.4), -2, 2)
		vel = vel - wallNormal * (standErr * CFG.WALL_STICK)
		vel = vel + Vector3.new(0, -CFG.GRAVITY * CFG.WALL_GRAV * dt, 0)
		local tdir = Vector3.new(vel.X, 0, vel.Z)
		if tdir.Magnitude > 0.5 then
			tdir = tdir.Unit
			facing = tdir
			local upv = wallNormal
			if upv.Magnitude < 0.001 then upv = Vector3.yAxis end
			if align then align.CFrame = CFrame.lookAt(Vector3.zero, tdir, upv.Unit) end
		end
		root.AssemblyLinearVelocity = vel
		lean = lean + (leanTarget - lean) * (1 - math.exp(-CFG.LEAN_RESP * dt))
		return
	end

	if airborne then
		airTime += dt
		vel = vel + Vector3.new(0, -CFG.GRAVITY, 0) * dt
		local sens = grabbing and CFG.GRAB_SENS or 1
		if pitchIn ~= 0 then
			airPitchVel = pitchIn * CFG.FLIP_RATE * sens
		else
			airPitchVel = airPitchVel * (1 - math.exp(-CFG.AIR_SPIN_DECAY * dt))
		end
		if steer ~= 0 then
			airYawVel = steer * CFG.SPIN_RATE * sens
		else
			airYawVel = airYawVel * (1 - math.exp(-CFG.AIR_SPIN_DECAY * dt))
		end
		if rollIn ~= 0 then
			airRollVel = rollIn * CFG.ROLL_RATE * sens
		else
			airRollVel = airRollVel * (1 - math.exp(-CFG.AIR_SPIN_DECAY * dt))
		end
		local dpitch = airPitchVel * dt
		local dyaw = airYawVel * dt
		local droll = airRollVel * dt
		airCF = airCF * CFrame.Angles(dpitch, -dyaw, droll)
		flipAccum += dpitch
		spinAccum += dyaw
		rollAccum += droll
		if math.abs(airPitchVel) < 0.4 and math.abs(airYawVel) < 0.4 and math.abs(airRollVel) < 0.4 then
			local h = Vector3.new(vel.X, 0, vel.Z)
			if h.Magnitude > 1 then
				airCF = airCF:Lerp(CFrame.lookAt(Vector3.zero, h.Unit), 1 - math.exp(-CFG.AIR_LEVEL_RESP * dt))
			end
		end
		if align then align.CFrame = airCF end

		local fN = math.floor((math.abs(flipAccum) + CFG.FLIP_SLACK) / (math.pi * 2))
		if fN > prevFlipN then
			for _ = prevFlipN + 1, fN do
				cFlips += 1
				cFlipSign = (flipAccum < 0) and -1 or 1
				addTrick(CFG.PTS_FLIP)
			end
			prevFlipN = fN
		end
		local sN = math.floor(math.abs(spinAccum) / math.pi)
		if sN > prevSpinN then
			for _ = prevSpinN + 1, sN do
				cSpins += 1
				addTrick(CFG.PTS_SPIN)
			end
			prevSpinN = sN
		end
		local rN = math.floor(math.abs(rollAccum) / (math.pi * 2))
		if rN > prevRollN then
			for _ = prevRollN + 1, rN do
				cRolls += 1
				addTrick(CFG.PTS_ROLL)
			end
			prevRollN = rN
		end
		if not cBigAir and airTime > CFG.BIG_AIR_TIME then
			cBigAir = true
			addTrick(CFG.PTS_BIGAIR)
		end
		local landDist = footOffset + math.max(CFG.GROUND_STICK, math.abs(vel.Y) * dt * 1.7 + 3)
		local landRes = Workspace:Raycast(pos, Vector3.new(0, -landDist, 0), groundParams())
		if landRes and airTime > 0.1 and vel.Y <= 30 then
			local n = landRes.Normal
			airborne = false
			if align then align.RigidityEnabled = false end
			addShake(math.clamp(math.abs(vel.Y) / 90, 0.2, 1.6))
			fovPunch = -math.clamp(6 + math.abs(vel.Y) / 12, 6, 18)
			if airCF.UpVector.Y >= CFG.UPRIGHT_DOT then
				local into = vel:Dot(n)
				if into < 0 then vel = vel - n * into end
				local h = Vector3.new(vel.X, 0, vel.Z)
				if h.Magnitude > 0.1 then facing = h.Unit end
				lastNormal = n
				gliding = true
				if comboCount > 0 then
					vel = vel * (1 + 0.14 + math.min(0.06 * comboCount, 0.55))
					fovPunch = 18 + math.min(comboCount * 3, 22)
					bankCombo()
				end
			else
				failCombo()
				lean = lean + (leanTarget - lean) * (1 - math.exp(-CFG.LEAN_RESP * dt))
				return
			end
		end

		root.AssemblyLinearVelocity = vel
		lean = lean + (leanTarget - lean) * (1 - math.exp(-CFG.LEAN_RESP * dt))
		return
	end

	if not res then
		local n = lastNormal
		local h = Vector3.new(vel.X, 0, vel.Z)
		local launchVel = h - n * h:Dot(n)
		vel = Vector3.new(launchVel.X, math.max(launchVel.Y, 0), launchVel.Z)
		enterAir()
		root.AssemblyLinearVelocity = vel
		lean = lean + (leanTarget - lean) * (1 - math.exp(-CFG.LEAN_RESP * dt))
		return
	end

	local n = res.Normal
	lastNormal = n
	local horiz = Vector3.new(vel.X, 0, vel.Z)
	local speed = horiz.Magnitude

	if speed > 0.05 then
		local dirv = horiz.Unit
		if steer ~= 0 and speed > CFG.STEER_MIN_SPEED then
			local right = dirv:Cross(Vector3.yAxis)
			dirv = (dirv + right * (steer * CFG.TURN_RATE * dt)).Unit
			speed = speed * (1 - CFG.CARVE_DRAG * dt)
			leanTarget = steer
		end
		horiz = dirv * speed
		facing = dirv
	end

	local g = Vector3.new(0, -CFG.GRAVITY, 0)
	local gOnPlane = g - n * g:Dot(n)
	horiz = horiz + Vector3.new(gOnPlane.X, 0, gOnPlane.Z) * (dt * CFG.SLOPE_ACCEL)

	speed = horiz.Magnitude
	if speed > 0 then
		local slopeDir = Vector3.new(gOnPlane.X, 0, gOnPlane.Z)
		local downhill = 0
		if slopeDir.Magnitude > 0.01 then
			downhill = math.clamp(horiz.Unit:Dot(slopeDir.Unit), 0, 1)
		end
		local fric = CFG.FRICTION * (1 - CFG.DOWNHILL_GLIDE * downhill)
		speed = math.max(0, speed * math.exp(-fric * dt) - CFG.LINEAR_BLEED * dt)
		speed = math.min(speed, CFG.MAX_SPEED * 1.25)
		horiz = (horiz.Magnitude > 0.0001) and horiz.Unit * speed or Vector3.zero
	end

	if jumpQueued then
		jumpQueued = false
		local slopeVel = horiz - n * horiz:Dot(n)
		vel = slopeVel + n * CFG.JUMP_SPEED
		enterAir()
		root.AssemblyLinearVelocity = vel
		lean = lean + (leanTarget - lean) * (1 - math.exp(-CFG.LEAN_RESP * dt))
		return
	end

	if speed <= CFG.STOP_SPEED then
		speed = 0
		horiz = Vector3.zero
		gliding = false
	else
		gliding = true
	end
	vel = Vector3.new(horiz.X, 0, horiz.Z)

	smoothUp = smoothUp:Lerp(n, 1 - math.exp(-CFG.UP_SMOOTH_RESP * dt))
	if smoothUp.Magnitude > 0.001 then smoothUp = smoothUp.Unit end

	local nY = math.max(n.Y, 0.3)
	local tiltSin = math.sqrt(math.max(0, 1 - nY * nY))
	local desiredY = res.Position.Y + CFG.HOVER_GAP + footOffset / nY + skiReach * tiltSin * 0.5
	local climbRate = -(n.X * horiz.X + n.Z * horiz.Z) / nY
	local hoverVy = math.clamp(climbRate + (desiredY - pos.Y) * CFG.HOVER_RESP, -CFG.HOVER_VMAX, CFG.HOVER_VMAX)
	root.AssemblyLinearVelocity = Vector3.new(horiz.X, hoverVy, horiz.Z)

	if align then
		local fwd = facing - smoothUp * facing:Dot(smoothUp)
		if fwd.Magnitude > 0.01 then
			align.CFrame = CFrame.lookAt(Vector3.zero, fwd.Unit, smoothUp) * CFrame.Angles(0, 0, -lean * CFG.LEAN_MAX)
		end
	end

	lean = lean + (leanTarget - lean) * (1 - math.exp(-CFG.LEAN_RESP * dt))
end)

local blurAmt = 0
local Lighting = game:GetService("Lighting")
local skiDOF = Lighting:FindFirstChild("DepthOfField")
if not skiDOF or not skiDOF:IsA("DepthOfFieldEffect") then
	skiDOF = Instance.new("DepthOfFieldEffect")
	skiDOF.FocusDistance = 60
	skiDOF.InFocusRadius = 500
	skiDOF.FarIntensity = 0.18
	skiDOF.NearIntensity = 0
	skiDOF.Parent = Lighting
end
skiDOF.Enabled = true
local baseFar = skiDOF.FarIntensity
local baseRadius = skiDOF.InFocusRadius
local baseFocus = skiDOF.FocusDistance

do
local camFov = 70
local lastSp = 0
local accelSmooth = 0
local speedVig = 0
local hudSwayX, hudSwayY = 0, 0
local lastHudYaw, lastHudPitch
local SPEED_DOF_FAR = 1
local SPEED_DOF_RADIUS = 22
local SPEED_DOF_FOCUS = 26

local BASE_FOV = 70
local SPEED_FOV_ADD = 40
local FOV_CURVE = 1.3
local AIR_FOV = 6
local ACCEL_FOV_GAIN = 0.03
local ACCEL_FOV_MAX = 15
local ACCEL_FOV_MIN = -7
local FOV_OPEN_RESP = 9
local FOV_CLOSE_RESP = 3.4
local FOV_MIN = 55
local FOV_MAX = 115
local SPEED_VIG_MAX = 0.35
local HUD_YAW_GAIN = 5.5
local HUD_PITCH_GAIN = 4
local HUD_MAX_X = 26
local HUD_MAX_Y = 18
local HUD_INERTIA_RESP = 8
local HUD_SPEED_REF = 200

local speedVigGui = Instance.new("ScreenGui")
speedVigGui.Name = "SpeedVignette"
speedVigGui.ResetOnSpawn = false
speedVigGui.IgnoreGuiInset = true
speedVigGui.DisplayOrder = 50
speedVigGui.Parent = PlayerGui
local speedVigSeq = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.3, 1),
	NumberSequenceKeypoint.new(0.7, 1),
	NumberSequenceKeypoint.new(1, 0),
})
local speedVigFrames = {}
for _, rot in ipairs({ 0, 90 }) do
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, 1)
	f.Parent = speedVigGui
	local grad = Instance.new("UIGradient")
	grad.Rotation = rot
	grad.Transparency = speedVigSeq
	grad.Parent = f
	speedVigFrames[#speedVigFrames + 1] = f
end

RunService:BindToRenderStep("SkiCamFX", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if cinematic or walkMode then
		if walkMode then
			vel = Vector3.zero
			camShake = 0
			camRoll = 0
			lean = 0
			fovPunch = 0
			blurAmt = blurAmt * (1 - math.exp(-10 * dt))
			camFov = camFov + (BASE_FOV - camFov) * (1 - math.exp(-10 * dt))
			camera.FieldOfView = camFov
			skiDOF.FarIntensity = baseFar + (SPEED_DOF_FAR - baseFar) * blurAmt
			skiDOF.InFocusRadius = baseRadius + (SPEED_DOF_RADIUS - baseRadius) * blurAmt
			skiDOF.FocusDistance = baseFocus + (SPEED_DOF_FOCUS - baseFocus) * blurAmt
		end
		if speedVig > 0.001 then
			speedVig = speedVig * (1 - math.exp(-8 * dt))
			for _, f in ipairs(speedVigFrames) do f.BackgroundTransparency = 1 - speedVig end
		end
		return
	end
	local TURN_BLUR_MAX = 17
	local TURN_BLUR_RESP = 9
	local SPEED_BLUR = 9
	local SPEED_BLUR_START = 0.68
	local TURN_FOV = 13
	local AIR_SPIN_BLUR = 10
	camRoll = camRoll + (lean - camRoll) * (1 - math.exp(-CFG.CAM_ROLL_RESP * dt))
	local sp = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local spd = math.clamp(sp / CFG.MAX_SPEED, 0, 1.3)

	local accel = (sp - lastSp) / math.max(dt, 1e-3)
	lastSp = sp
	accelSmooth = accelSmooth + (accel - accelSmooth) * (1 - math.exp(-9 * dt))
	local accelFov = math.clamp(accelSmooth * ACCEL_FOV_GAIN, ACCEL_FOV_MIN, ACCEL_FOV_MAX)

	fovPunch = fovPunch * (1 - math.exp(-6 * dt))
	local turnAmt = math.min(math.abs(camRoll), 1)
	local spinAmt = airborne and math.min(math.abs(airYawVel) / CFG.SPIN_RATE, 1.4) or 0
	local speedFov = SPEED_FOV_ADD * (spd ^ FOV_CURVE)
	local targetFov = BASE_FOV + speedFov + (airborne and AIR_FOV or 0) + turnAmt * spd * TURN_FOV + accelFov + fovPunch
	local fovResp = (targetFov > camFov) and FOV_OPEN_RESP or FOV_CLOSE_RESP
	camFov = camFov + (targetFov - camFov) * (1 - math.exp(-fovResp * dt))
	camFov = math.clamp(camFov, FOV_MIN, FOV_MAX)
	camera.FieldOfView = camFov

	local blurTarget = math.clamp(spd * 0.95
		+ turnAmt * spd * 0.7
		+ spinAmt * 0.6, 0, 1)
	blurAmt = blurAmt + (blurTarget - blurAmt) * (1 - math.exp(-TURN_BLUR_RESP * dt))
	skiDOF.FarIntensity = baseFar + (SPEED_DOF_FAR - baseFar) * blurAmt
	skiDOF.InFocusRadius = baseRadius + (SPEED_DOF_RADIUS - baseRadius) * blurAmt
	skiDOF.FocusDistance = baseFocus + (SPEED_DOF_FOCUS - baseFocus) * blurAmt

	camShake = camShake * (1 - math.exp(-CFG.CAM_SHAKE_DECAY * dt))
	local sh = camShake + spd * 0.05

	local vigTarget = math.clamp((spd - 0.5) * 0.62, 0, SPEED_VIG_MAX)
	speedVig = speedVig + (vigTarget - speedVig) * (1 - math.exp(-5 * dt))
	for _, f in ipairs(speedVigFrames) do
		f.BackgroundTransparency = 1 - speedVig
	end

	local hlook = camera.CFrame.LookVector
	local hyaw = math.atan2(hlook.X, hlook.Z)
	local hpitch = math.asin(math.clamp(hlook.Y, -1, 1))
	local hfdt = math.max(dt, 1e-3)
	local dyaw, dpitch = 0, 0
	if lastHudYaw then
		dyaw = (hyaw - lastHudYaw + math.pi) % (math.pi * 2) - math.pi
		dpitch = hpitch - lastHudPitch
	end
	lastHudYaw, lastHudPitch = hyaw, hpitch
	local hsf = math.clamp(sp / HUD_SPEED_REF, 0, 1)
	local htX = math.clamp(-(dyaw / hfdt) * HUD_YAW_GAIN, -HUD_MAX_X, HUD_MAX_X) * hsf
	local htY = math.clamp((dpitch / hfdt) * HUD_PITCH_GAIN, -HUD_MAX_Y, HUD_MAX_Y) * hsf
	local ha = 1 - math.exp(-HUD_INERTIA_RESP * hfdt)
	hudSwayX = hudSwayX + (htX - hudSwayX) * ha
	hudSwayY = hudSwayY + (htY - hudSwayY) * ha
	comboHolder.Position = UDim2.fromOffset(hudSwayX, hudSwayY)

	local sway = math.sin(os.clock() * 2.3) * spd * math.rad(2)
	local roll = camRoll * CFG.CAM_ROLL_MAX + sway
	local jr = math.rad(2.6) * sh
	local pitchJ = (math.random() - 0.5) * jr
	local yawJ = (math.random() - 0.5) * jr
	local rollJ = (math.random() - 0.5) * jr
	local posJ = Vector3.new((math.random() - 0.5), (math.random() - 0.5), (math.random() - 0.5)) * sh * 0.55

	local cf = camera.CFrame
	local p = cf.Position
	if p.Y < CFG.CAM_MIN_Y then
		cf = cf + Vector3.new(0, CFG.CAM_MIN_Y - p.Y, 0)
	end
	camera.CFrame = cf * CFrame.new(posJ) * CFrame.Angles(pitchJ, yawJ, roll + rollJ)
end)
end

local GROW_TIME = 0.9
local GROW_FROM = 0.04
local worldReadyAt = os.clock() + 3
local growing = {}
local growSeen = {}
RunService.Heartbeat:Connect(function()
	if #growing == 0 then return end
	local now = os.clock()
	for i = #growing, 1, -1 do
		local g = growing[i]
		if not g.model.Parent then
			table.remove(growing, i)
		else
			local a = math.clamp((now - g.t0) / g.dur, 0, 1)
			local e = 1 - (1 - a) ^ 3
			g.model:ScaleTo(g.from + (1 - g.from) * e)
			for _, rec in ipairs(g.parts) do
				if rec.part.Parent then
					rec.part.Transparency = rec.t + (1 - rec.t) * (1 - e)
				end
			end
			if a >= 1 then
				g.model:ScaleTo(1)
				for _, rec in ipairs(g.parts) do
					if rec.part.Parent then rec.part.Transparency = rec.t end
				end
				table.remove(growing, i)
			end
		end
	end
end)
local function startGrow(model)
	if growSeen[model] then return end
	growSeen[model] = true
	task.spawn(function()
		local parts = {}
		local tries = 0
		while model.Parent and tries < 240 do
			parts = {}
			for _, p in ipairs(model:GetDescendants()) do
				if p:IsA("BasePart") then
					parts[#parts + 1] = { part = p, t = p.Transparency }
				end
			end
			if #parts > 0 then break end
			task.wait()
			tries += 1
		end
		if #parts == 0 or not model.Parent then return end
		for _, rec in ipairs(parts) do
			rec.part.Transparency = 1
		end
		model:ScaleTo(GROW_FROM)
		growing[#growing + 1] = { model = model, parts = parts, t0 = os.clock(), dur = GROW_TIME, from = GROW_FROM }
	end)
end
local function growChunk(chunk)
	if os.clock() < worldReadyAt then return end
	for _, folder in ipairs(chunk:GetChildren()) do
		if folder:IsA("Folder") then
			for _, m in ipairs(folder:GetChildren()) do
				if m:IsA("Model") then startGrow(m) end
			end
			folder.ChildAdded:Connect(function(c)
				if c:IsA("Model") and os.clock() >= worldReadyAt then
					startGrow(c)
				end
			end)
		end
	end
end
local function hookWorld(w)
	for _, chunk in ipairs(w:GetChildren()) do
		if chunk:IsA("Folder") then growChunk(chunk) end
	end
	w.ChildAdded:Connect(function(c)
		if c:IsA("Folder") then growChunk(c) end
	end)
end
local startWorld = Workspace:FindFirstChild("World")
if startWorld then hookWorld(startWorld) end
Workspace.ChildAdded:Connect(function(c)
	if c.Name == "World" and c:IsA("Folder") then
		hookWorld(c)
	end
end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TrailState = ReplicatedStorage:WaitForChild("SkiTrailState")

local SkiTeleport = ReplicatedStorage:WaitForChild("SkiTeleport")
SkiTeleport.Event:Connect(function(cf)
	if not root then return end
	root.CFrame = cf
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	vel = Vector3.zero
	airborne = false
	gliding = false
	aiming = false
	smoothUp = Vector3.yAxis
end)

local IDLE_ID = "rbxassetid://137036077351840"
local WALK_IDLE_ID = "rbxassetid://115156552681505"
local WALK_LOOP_ID = "rbxassetid://122632349806132"
local WALK_SPEED = 12
local CHARGE_ID = "rbxassetid://85237052037605"
local RELEASE_ID = "rbxassetid://107837120255979"
local GRAB_ID = "rbxassetid://137978540377724"
local CHARGE_LENGTH = 2
local GLIDE_SOUND_ID = "rbxassetid://79402565472282"
local GLIDE_VOLUME = 0.6
local GLIDE_LOOP_FADE = 0.3

local anim = { state = "idle", tracks = nil, releaseToken = 0 }

local function newTrack(animator, id, looped)
	local a = Instance.new("Animation")
	a.AnimationId = id
	local ok, t = pcall(function()
		return animator:LoadAnimation(a)
	end)
	if ok and t then
		t.Looped = looped
		t.Priority = Enum.AnimationPriority.Action
		return t
	end
	return nil
end

local function playIdle(fade)
	local t = anim.tracks
	if t and t.idle then
		t.idle:Play(fade or 0.1)
		t.idle:AdjustSpeed(0.5)
	end
end

local function setupAnims(char)
	local hum = char:WaitForChild("Humanoid", 10)
	local r = char:WaitForChild("HumanoidRootPart", 10)
	if not hum or not r then return end
	local animateScript = char:FindFirstChild("Animate")
	if animateScript then animateScript.Disabled = true end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
		tr:Stop(0)
	end

	local soundAtt = r:FindFirstChild("SkiSoundAtt")
	if not soundAtt then
		soundAtt = Instance.new("Attachment")
		soundAtt.Name = "SkiSoundAtt"
		soundAtt.Position = Vector3.new(0, -2.5, 0)
		soundAtt.Parent = r
	end
	local sound = soundAtt:FindFirstChild("SkiGlideSound")
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "SkiGlideSound"
		sound.SoundId = GLIDE_SOUND_ID
		sound.Looped = true
		sound.Volume = 0
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 6
		sound.RollOffMaxDistance = 120
		sound.Parent = soundAtt
	end

	anim.tracks = {
		animator = animator,
		idle = newTrack(animator, IDLE_ID, true),
		charge = newTrack(animator, CHARGE_ID, true),
		release = newTrack(animator, RELEASE_ID, false),
		grab = newTrack(animator, GRAB_ID, false),
		walkIdle = newTrack(animator, WALK_IDLE_ID, true),
		walkLoop = newTrack(animator, WALK_LOOP_ID, true),
		sound = sound,
	}
	if anim.tracks.grab then
		anim.tracks.grab.Priority = Enum.AnimationPriority.Action4
	end
	anim.state = "idle"
	playIdle(0)
end

local grabStopToken = 0
setGrab = function(on)
	if on == grabbing then return end
	grabbing = on
	local t = anim.tracks
	if not (t and t.grab) then return end
	grabStopToken += 1
	local my = grabStopToken
	if on then
		t.grab.Looped = true
		t.grab.TimePosition = 0
		t.grab:Play(0.08)
		t.grab:AdjustSpeed(1)
		task.spawn(function()
			local t0 = os.clock()
			while t.grab.Length <= 0 and os.clock() - t0 < 2 do task.wait() end
			local len = t.grab.Length
			if len <= 0 then return end
			while grabStopToken == my and grabbing do
				if t.grab.TimePosition >= len - 0.05 then
					t.grab:AdjustSpeed(0)
					t.grab.TimePosition = len - 0.01
					break
				end
				task.wait()
			end
		end)
	else
		t.grab.Looped = false
		t.grab:AdjustSpeed(-1.6)
		task.delay(0.6, function()
			if grabStopToken == my and not grabbing then
				t.grab:Stop(0.12)
			end
		end)
	end
end

player.CharacterAdded:Connect(setupAnims)
if player.Character then
	task.defer(setupAnims, player.Character)
end

local walkAnimState = "idle"

local function enterWalkMode()
	if walkMode then return end
	if not humanoid or not root then return end
	walkMode = true
	walkAnimState = "idle"
	aiming = false
	gliding = false
	airborne = false
	grabHeld = false
	grabbing = false
	steerLeft = false
	steerRight = false
	keyFwd = false
	keyBack = false
	keyRollL = false
	keyRollR = false
	jumpQueued = false
	arrowAlpha = 0
	hideArrow()
	powerBillboard.Enabled = false
	trickBillboard.Enabled = false
	local t = anim.tracks
	if t then
		if t.idle then t.idle:Stop(0.12) end
		if t.charge then t.charge:Stop(0) end
		if t.release then t.release:Stop(0) end
		if t.grab then t.grab:Stop(0) end
		if t.sound then t.sound:Stop(); t.sound.Volume = 0 end
	end
	if align then align.Enabled = false end
	humanoid.PlatformStand = false
	humanoid.AutoRotate = true
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Landed, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Running, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.RunningNoPhysics, true)
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	humanoid.WalkSpeed = WALK_SPEED
	if controls then controls:Enable() end
	if t and t.idle then t.idle:Stop(0) end
	if t and t.walkIdle then
		t.walkIdle.Priority = Enum.AnimationPriority.Action
		t.walkIdle:Play(0.2)
	end
	if t and t.walkLoop then
		t.walkLoop.Priority = Enum.AnimationPriority.Action
	end
end

local function exitWalkMode()
	if not walkMode then return end
	walkMode = false
	local t = anim.tracks
	if t then
		if t.walkIdle then t.walkIdle:Stop(0.12) end
		if t.walkLoop then t.walkLoop:Stop(0.12) end
	end
	local rp = humanoid and humanoid.RootPart
	local rsnd = rp and rp:FindFirstChild("Running")
	if rsnd and rsnd:IsA("Sound") and walkMutedRunningId then rsnd.SoundId = walkMutedRunningId end
	walkMutedRunningId = nil
	if not humanoid or not root then return end
	if controls then controls:Disable() end
	humanoid.AutoRotate = false
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid.PlatformStand = true
	if align then align.Enabled = true end
	facing = root.CFrame.LookVector
	anim.state = "idle"
	playIdle(0.2)
end

player:GetAttributeChangedSignal("WalkMode"):Connect(function()
	local want = player:GetAttribute("WalkMode") == true
	if want and not walkMode then
		enterWalkMode()
	elseif (not want) and walkMode then
		exitWalkMode()
	end
end)

RunService.Heartbeat:Connect(function()
	if not walkMode then return end
	local t = anim.tracks
	if not (t and t.walkIdle and t.walkLoop) or not humanoid then return end
	local rp = humanoid.RootPart
	local rsnd = rp and rp:FindFirstChild("Running")
	if rsnd and rsnd:IsA("Sound") and rsnd.SoundId ~= "" then
		walkMutedRunningId = rsnd.SoundId
		rsnd.SoundId = ""
	end
	if t.idle and t.idle.IsPlaying then t.idle:Stop(0) end
	if t.charge and t.charge.IsPlaying then t.charge:Stop(0) end
	if t.release and t.release.IsPlaying then t.release:Stop(0) end
	if t.grab and t.grab.IsPlaying then t.grab:Stop(0) end
	t.walkIdle.Priority = Enum.AnimationPriority.Action
	t.walkLoop.Priority = Enum.AnimationPriority.Action
	local moving = humanoid.WalkSpeed > 0 and humanoid.MoveDirection.Magnitude > 0.05
	if moving then
		if not t.walkLoop.IsPlaying then t.walkLoop:Play(0.15) end
		t.walkLoop:AdjustSpeed(humanoid.WalkSpeed / 16)
		if t.walkIdle.IsPlaying then t.walkIdle:Stop(0.15) end
	else
		if not t.walkIdle.IsPlaying then t.walkIdle:Play(0.15) end
		if t.walkLoop.IsPlaying then t.walkLoop:Stop(0.15) end
	end
end)

local SkiCinematic = ReplicatedStorage:WaitForChild("SkiCinematic")
SkiCinematic.Event:Connect(function(on)
	cinematic = on
	if on then
		if walkMode then player:SetAttribute("WalkBeforeMemory", true) end
		exitWalkMode()
		player:SetAttribute("WalkMode", false)
		aiming = false
		steerLeft = false
		steerRight = false
		keyFwd = false
		keyBack = false
		keyRollL = false
		keyRollR = false
		grabHeld = false
		grabbing = false
		jumpQueued = false
		gliding = false
		airborne = false
		arrowAlpha = 0
		hideArrow()
		local ch = player.Character
		if ch then
			for _, d in ipairs(ch:GetDescendants()) do
				if d:IsA("Trail") and d.Name == "SkiTrail" then
					d.Enabled = false
				end
			end
		end
		TrailState:FireServer(false)
		powerBillboard.Enabled = false
		trickBillboard.Enabled = false
		blurAmt = 0
		skiDOF.FarIntensity = baseFar
		skiDOF.InFocusRadius = baseRadius
		skiDOF.FocusDistance = baseFocus
		local t = anim.tracks
		if t then
			if t.idle then t.idle:Stop(0.15) end
			if t.charge then t.charge:Stop(0.05) end
			if t.release then t.release:Stop(0.05) end
			if t.grab then t.grab:Stop(0.05) end
		end
	else
		if player:GetAttribute("WalkBeforeMemory") then
			player:SetAttribute("WalkMode", true)
		else
			anim.state = "idle"
			playIdle(0.2)
		end
	end
end)

local prevAiming = false
RunService.RenderStepped:Connect(function()
	local t = anim.tracks
	if not t then return end

	if aiming and not prevAiming then
		anim.state = "charge"
		if t.idle then t.idle:Stop(0.1) end
		if t.release then t.release:Stop(0) end
		if t.charge then
			t.charge:Play(0)
			t.charge:AdjustSpeed(0)
		end
	end

	if aiming and anim.state == "charge" and t.charge then
		local frac = 0
		if aimVec.Magnitude > 0.5 then
			frac = math.min(aimVec.Magnitude, CFG.MAX_DRAG) / CFG.MAX_DRAG
		end
		local len = t.charge.Length
		if len <= 0 then len = CHARGE_LENGTH end
		t.charge.TimePosition = math.min(math.clamp(frac, 0, 1) * len, len - 0.05)
	end

	if (not aiming) and prevAiming then
		if gliding then
			anim.state = "release"
			if t.charge then t.charge:Stop(0.05) end
			anim.releaseToken += 1
			local token = anim.releaseToken
			if t.release then
				t.release.TimePosition = 0
				t.release:Play(0.05)
				t.release:AdjustSpeed(1)
				local conn
				conn = t.release.Stopped:Connect(function()
					if conn then conn:Disconnect() end
					if anim.releaseToken == token and anim.state == "release" then
						anim.state = "idle"
						playIdle(0.12)
					end
				end)
			else
				anim.state = "idle"
				playIdle(0.12)
			end
		else
			anim.state = "idle"
			if t.charge then t.charge:Stop(0.1) end
			playIdle(0.12)
		end
	end

	prevAiming = aiming
end)

local function setLocalTrails(en)
	local char = player.Character
	if not char then return end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("Trail") and d.Name == "SkiTrail" then
			d.Enabled = en
		end
	end
end

local trailAtts = {}
local function refreshTrailAtts()
	table.clear(trailAtts)
	local char = player.Character
	if not char then return end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("Attachment") and (d.Name == "SkiTrailA0" or d.Name == "SkiTrailA1") then
			trailAtts[#trailAtts + 1] = { att = d, ski = d.Parent, side = (d.Name == "SkiTrailA0") and 1 or -1 }
		end
	end
end

local function updateTrailFlat()
	if #trailAtts == 0 or not trailAtts[1].att.Parent then
		refreshTrailAtts()
		if #trailAtts == 0 then return end
	end
	local up = lastNormal
	if up.Magnitude < 0.001 then up = Vector3.yAxis end
	local right = facing:Cross(up)
	if right.Magnitude < 0.01 then return end
	right = right.Unit
	for _, e in ipairs(trailAtts) do
		if e.att.Parent and e.ski.Parent then
			e.att.WorldPosition = e.ski.Position + right * (0.35 * e.side)
		end
	end
end

local prevGliding = false
RunService.Heartbeat:Connect(function()
	local g = gliding and not airborne
	if g ~= prevGliding then
		prevGliding = g
		setLocalTrails(g)
		TrailState:FireServer(g)
	end
	if g then updateTrailFlat() end

	local t = anim.tracks
	if t and t.sound then
		local s = t.sound
		if g then
			if not s.IsPlaying then
				s.TimePosition = 0
				s:Play()
			end
			local target = GLIDE_VOLUME
			local len = s.TimeLength
			if len and len > GLIDE_LOOP_FADE * 2 then
				local pos = s.TimePosition
				local fin = math.clamp(pos / GLIDE_LOOP_FADE, 0, 1)
				local fout = math.clamp((len - pos) / GLIDE_LOOP_FADE, 0, 1)
				target = GLIDE_VOLUME * math.min(fin, fout)
			end
			s.Volume = s.Volume + (target - s.Volume) * 0.35
		else
			s.Volume = s.Volume + (0 - s.Volume) * 0.07
			if s.IsPlaying and s.Volume < 0.01 then
				s:Stop()
				s.Volume = 0
			end
		end
	end
end)
