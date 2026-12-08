--// =========================================================
--// YUI FISH IT ONLY LOADER — slim futuristic HUD (red theme)
--// =========================================================

local ALLOWED_PLACE_ID = 121864768012064

if game.PlaceId ~= ALLOWED_PLACE_ID then
	return
end

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then
	return
end

local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then
	return
end

local camera = Workspace.CurrentCamera
if not camera then
	return
end

local VERSION_URLS = {
	NEW = "https://webhook.fadel.web.id/update",
	OLD = "https://raw.githubusercontent.com/newfadel/yuiwebhook/refs/heads/master/webhook_old.lua",
}

local AUTO_SELECT_SECONDS = 6

-- Appends a unique timestamp query so CDNs / executor caches never serve an old copy.
local function withCacheBuster(url)
	local separator = string.find(url, "?", 1, true) and "&" or "?"
	local stamp = tostring(os.time()) .. tostring(math.floor((os.clock() % 1) * 1e6)) .. tostring(math.random(1000, 9999))
	return url .. separator .. "t=" .. stamp
end

-- =========================================================
-- LICENSE MONITOR BRIDGE
-- =========================================================
local function resolveLicenseMonitor()
	local candidates = {}

	local okGenv, genv = pcall(function()
		return getgenv and getgenv()
	end)
	if okGenv and type(genv) == "table" then
		table.insert(candidates, genv)
	end

	local okFenv, fenv = pcall(function()
		return getfenv and getfenv(0)
	end)
	if okFenv and type(fenv) == "table" then
		table.insert(candidates, fenv)
	end

	local okG, gtbl = pcall(function()
		return _G
	end)
	if okG and type(gtbl) == "table" then
		table.insert(candidates, gtbl)
	end

	for _, env in ipairs(candidates) do
		if env.yui_license_monitor ~= nil then
			return env.yui_license_monitor
		end
	end

	return nil
end

local yui_license_monitor = resolveLicenseMonitor()

-- =========================================================
-- THEME
-- =========================================================
local T = {
	canvas = Color3.fromRGB(8, 3, 4),
	surface = Color3.fromRGB(18, 7, 8),
	surfaceHover = Color3.fromRGB(30, 11, 13),
	control = Color3.fromRGB(34, 13, 15),
	border = Color3.fromRGB(58, 21, 23),
	borderStrong = Color3.fromRGB(138, 26, 30),
	text = Color3.fromRGB(246, 236, 234),
	muted = Color3.fromRGB(184, 148, 146),
	faint = Color3.fromRGB(112, 78, 78),
	accent = Color3.fromRGB(190, 28, 40),
	accentSoft = Color3.fromRGB(50, 11, 15),
	accentGlow = Color3.fromRGB(255, 88, 80),
	blood = Color3.fromRGB(110, 6, 16),
	success = Color3.fromRGB(62, 214, 150),
	danger = Color3.fromRGB(255, 108, 56),
	white = Color3.fromRGB(255, 255, 255),
}

local FONT_HEAVY = Enum.Font.GothamBlack
local FONT_BOLD = Enum.Font.GothamBold
local FONT_REGULAR = Enum.Font.Gotham
local FONT_MONO = Enum.Font.RobotoMono

-- =========================================================
-- UI HELPERS
-- =========================================================
local function create(className, props)
	local inst = Instance.new(className)
	for key, value in pairs(props or {}) do
		if key ~= "Parent" then
			inst[key] = value
		end
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(parent, radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius or 4), Parent = parent })
end

local function stroke(parent, color, thickness, transparency)
	return create("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = color or T.border,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		Parent = parent,
	})
end

local function gradient(parent, colorA, colorB, rotation)
	return create("UIGradient", {
		Color = ColorSequence.new(colorA, colorB or colorA),
		Rotation = rotation or 0,
		Parent = parent,
	})
end

-- Makes a gradient transparent at both ends (glow-line look).
local function fadeEdges(g)
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	return g
end

local function label(parent, text, size, color, font, props)
	local l = create("TextLabel", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = tostring(text or ""),
		TextSize = size or 12,
		TextColor3 = color or T.text,
		Font = font or FONT_REGULAR,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Parent = parent,
	})
	for key, value in pairs(props or {}) do
		l[key] = value
	end
	return l
end

local function line(parent, size, position, color, transparency)
	return create("Frame", {
		Size = size,
		Position = position,
		BackgroundColor3 = color or T.border,
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		Parent = parent,
	})
end

-- HUD corner brackets: an L-shape on each corner of the parent.
local function brackets(parent, color, len, thickness)
	len = len or 8
	thickness = thickness or 1
	local parts = {}
	for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
		local sx, sy = c[1], c[2]
		local hx = sx == 0 and 0 or -len
		local hy = sy == 0 and 0 or -thickness
		parts[#parts + 1] = line(parent, UDim2.fromOffset(len, thickness), UDim2.new(sx, hx, sy, hy), color)
		local vx = sx == 0 and 0 or -thickness
		local vy = sy == 0 and 0 or -len
		parts[#parts + 1] = line(parent, UDim2.fromOffset(thickness, len), UDim2.new(sx, vx, sy, vy), color)
	end
	for _, p in ipairs(parts) do
		p.ZIndex = 5
	end
	return parts
end

local function tween(inst, duration, goal, style, direction)
	local t = TweenService:Create(
		inst,
		TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		goal
	)
	t:Play()
	return t
end

local function loop(inst, duration, goal, style)
	local t = TweenService:Create(
		inst,
		TweenInfo.new(duration, style or Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
		goal
	)
	t:Play()
	return t
end

-- Fades a container and its descendants to invisible.
local function fadeOut(container, duration)
	duration = duration or 0.25
	local info = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local function fade(inst)
		local goal = {}
		if inst:IsA("GuiObject") then goal.BackgroundTransparency = 1 end
		if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then goal.TextTransparency = 1 end
		if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then goal.ImageTransparency = 1 end
		if inst:IsA("UIStroke") then goal.Transparency = 1 end
		if next(goal) then TweenService:Create(inst, info, goal):Play() end
	end
	fade(container)
	for _, descendant in ipairs(container:GetDescendants()) do
		fade(descendant)
	end
	task.wait(duration)
end

-- Text "decode" effect: random glyphs resolve left-to-right into the final text.
local GLYPHS = "ABCDEFGHJKLMNPQRSTUVWXYZ0123456789#/<>_+"
local decodeTokens = setmetatable({}, { __mode = "k" })

local function decode(lbl, finalText, duration)
	finalText = tostring(finalText or "")
	duration = duration or 0.35
	local token = {}
	decodeTokens[lbl] = token
	task.spawn(function()
		local steps = math.max(1, math.floor(duration / 0.03))
		for i = 1, steps do
			if decodeTokens[lbl] ~= token or not lbl.Parent then
				return
			end
			local revealed = math.floor(#finalText * i / steps)
			local out = { finalText:sub(1, revealed) }
			for j = revealed + 1, #finalText do
				if finalText:sub(j, j) == " " then
					out[#out + 1] = " "
				else
					local r = math.random(1, #GLYPHS)
					out[#out + 1] = GLYPHS:sub(r, r)
				end
			end
			lbl.Text = table.concat(out)
			task.wait(0.03)
		end
		if decodeTokens[lbl] == token and lbl.Parent then
			lbl.Text = finalText
		end
	end)
end

-- Diamond mark (rotated square) used as the brand logo.
local function diamond(parent, size, position)
	local d = create("Frame", {
		Size = UDim2.fromOffset(size, size),
		Position = position,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = 45,
		BackgroundColor3 = T.white,
		BorderSizePixel = 0,
		Parent = parent,
	})
	corner(d, 2)
	gradient(d, T.accentGlow, T.blood, 90)
	return d
end

-- Thin outlined tag.
local function tag(parent, text, color, layoutOrder)
	local t = label(parent, text, 9, color, FONT_MONO, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 15),
		TextXAlignment = Enum.TextXAlignment.Center,
		LayoutOrder = layoutOrder or 0,
	})
	corner(t, 3)
	stroke(t, color, 1, 0.55)
	create("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), Parent = t })
	return t
end

-- =========================================================
-- UI ROOT
-- =========================================================
local screenGui = create("ScreenGui", {
	Name = "YuiMiniLoader",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = playerGui,
})

-- =========================================================
-- LOADER HUD (slim)
-- =========================================================
local ROOT_W, ROOT_H = 250, 44
local CORE_X = 22
local CONTENT_X = 42
local RIGHT_PAD = 10
local SEG_COUNT = 24
local SEG_GAP = 2
local segAreaW = ROOT_W - CONTENT_X - RIGHT_PAD

local root = create("Frame", {
	Name = "Root",
	Size = UDim2.fromOffset(ROOT_W, ROOT_H),
	Position = UDim2.new(0, 12, 0.5, 0),
	AnchorPoint = Vector2.new(0, 0.5),
	BackgroundColor3 = T.canvas,
	BackgroundTransparency = 0.06,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	Parent = screenGui,
})
corner(root, 4)
stroke(root, T.border, 1, 0.2)
local rootBrackets = brackets(root, T.accent, 7, 1)

-- Left accent rail.
local rail = line(root, UDim2.fromOffset(2, ROOT_H - 16), UDim2.fromOffset(0, 8), T.white)
gradient(rail, T.accentGlow, T.blood, 90)

-- Sweeping scanline.
local scan = line(root, UDim2.new(0, 40, 1, 0), UDim2.new(0, -40, 0, 0), T.accentGlow, 0.86)
fadeEdges(gradient(scan, T.white, T.white, 0))
scan.ZIndex = 4

-- Reactor core: spinning outlined diamond around a pulsing solid diamond.
local coreRing = create("Frame", {
	Size = UDim2.fromOffset(20, 20),
	Position = UDim2.fromOffset(CORE_X, ROOT_H / 2),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Rotation = 45,
	BackgroundTransparency = 1,
	Parent = root,
})
local coreRingStroke = stroke(coreRing, T.accentGlow, 1, 0.2)
local core = diamond(root, 9, UDim2.fromOffset(CORE_X, ROOT_H / 2))

local title = label(root, "YUI // WEBHOOK", 11, T.text, FONT_HEAVY, {
	Name = "Title",
	Size = UDim2.fromOffset(segAreaW - 44, 13),
	Position = UDim2.fromOffset(CONTENT_X, 6),
})

local percent = label(root, "000%", 10, T.accentGlow, FONT_MONO, {
	Name = "Percent",
	Size = UDim2.fromOffset(44, 13),
	Position = UDim2.fromOffset(ROOT_W - RIGHT_PAD - 44, 6),
	TextXAlignment = Enum.TextXAlignment.Right,
})

local status = label(root, "> STANDBY", 9, T.muted, FONT_MONO, {
	Name = "Status",
	Size = UDim2.fromOffset(segAreaW, 11),
	Position = UDim2.fromOffset(CONTENT_X, 19),
	TextTruncate = Enum.TextTruncate.AtEnd,
})

-- Segmented progress bar.
local segHolder = create("Frame", {
	Name = "Segments",
	Size = UDim2.fromOffset(segAreaW, 4),
	Position = UDim2.fromOffset(CONTENT_X, 33),
	BackgroundTransparency = 1,
	Parent = root,
})
create("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, SEG_GAP),
	Parent = segHolder,
})
local segW = (segAreaW - (SEG_COUNT - 1) * SEG_GAP) / SEG_COUNT
local segments = {}
for i = 1, SEG_COUNT do
	local seg = create("Frame", {
		Size = UDim2.new(0, segW, 1, 0),
		BackgroundColor3 = T.control,
		BorderSizePixel = 0,
		LayoutOrder = i,
		Parent = segHolder,
	})
	corner(seg, 1)
	segments[i] = seg
end

local litColor = T.accent
local headColor = T.accentGlow
local lastLit = -1

local function renderSegments(v, force)
	local lit = math.floor(math.clamp(v, 0, 1) * SEG_COUNT + 0.0001)
	if lit == lastLit and not force then
		return
	end
	lastLit = lit
	for i, seg in ipairs(segments) do
		if i < lit then
			seg.BackgroundColor3 = litColor
		elseif i == lit then
			seg.BackgroundColor3 = headColor
		else
			seg.BackgroundColor3 = T.control
		end
	end
end

local function setStatus(text, color)
	status.TextColor3 = color or T.muted
	decode(status, "> " .. text, 0.3)
end

-- =========================================================
-- CHOOSER (slim)
-- =========================================================
local PANEL_W = 400
local ROW_H = 62
local ROW_GAP = 6
local HEADER_H = 52
local PANEL_H = HEADER_H + 4 + ROW_H * 2 + ROW_GAP + 28

local chooserOverlay = create("Frame", {
	Name = "ChooserOverlay",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(4, 1, 2),
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	Parent = screenGui,
})

local chooserHolder = create("Frame", {
	Name = "ChooserHolder",
	Size = UDim2.fromOffset(PANEL_W, PANEL_H),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Parent = chooserOverlay,
})
local chooserScale = create("UIScale", { Scale = 1, Parent = chooserHolder })

local chooserPanel = create("Frame", {
	Name = "ChooserPanel",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = T.canvas,
	BackgroundTransparency = 0.02,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = chooserHolder,
})
corner(chooserPanel, 5)
stroke(chooserPanel, T.border, 1, 0)
brackets(chooserPanel, T.accent, 12, 2)
local introScale = create("UIScale", { Scale = 0.96, Parent = chooserPanel })

-- Top glow strip.
local topStrip = line(chooserPanel, UDim2.new(1, 0, 0, 1), UDim2.fromOffset(0, 0), T.accentGlow)
fadeEdges(gradient(topStrip, T.white, T.white, 0))

-- Scan band sweeping down the panel.
local panelScan = line(chooserPanel, UDim2.new(1, 0, 0, 36), UDim2.new(0, 0, 0, -36), T.accentGlow, 0.93)
fadeEdges(gradient(panelScan, T.white, T.white, 90))
panelScan.ZIndex = 4

-- Header.
diamond(chooserPanel, 10, UDim2.fromOffset(20, 18))

local chooserTitle = label(chooserPanel, "SELECT BUILD", 13, T.text, FONT_HEAVY, {
	Size = UDim2.new(1, -140, 0, 16),
	Position = UDim2.fromOffset(34, 10),
})

local chooserTag = label(chooserPanel, "YUI//LOADER", 9, T.faint, FONT_MONO, {
	Size = UDim2.fromOffset(80, 16),
	Position = UDim2.new(1, -116, 0, 10),
	TextXAlignment = Enum.TextXAlignment.Right,
})

local chooserDesc = label(chooserPanel, "", 9, T.muted, FONT_MONO, {
	Size = UDim2.new(1, -48, 0, 12),
	Position = UDim2.fromOffset(34, 29),
	TextTruncate = Enum.TextTruncate.AtEnd,
})

local closeButton = create("TextButton", {
	Name = "CloseButton",
	Size = UDim2.fromOffset(22, 22),
	Position = UDim2.new(1, -32, 0, 7),
	BackgroundColor3 = T.surface,
	Text = "×",
	TextColor3 = T.muted,
	Font = FONT_BOLD,
	TextSize = 15,
	AutoButtonColor = false,
	Parent = chooserPanel,
})
corner(closeButton, 3)
local closeStroke = stroke(closeButton, T.border, 1, 0)

local divider = line(chooserPanel, UDim2.new(1, -24, 0, 1), UDim2.fromOffset(12, HEADER_H - 4), T.borderStrong)
fadeEdges(gradient(divider, T.white, T.white, 0))

local rowsHolder = create("Frame", {
	Name = "Rows",
	Size = UDim2.new(1, -24, 0, ROW_H * 2 + ROW_GAP),
	Position = UDim2.fromOffset(12, HEADER_H + 4),
	BackgroundTransparency = 1,
	Parent = chooserPanel,
})
create("UIListLayout", {
	FillDirection = Enum.FillDirection.Vertical,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, ROW_GAP),
	Parent = rowsHolder,
})

label(chooserPanel, "SYS.READY  ·  PLACE " .. tostring(ALLOWED_PLACE_ID) .. "  ·  CLICK A BUILD TO INIT", 8, T.faint, FONT_MONO, {
	Size = UDim2.new(1, -24, 0, 12),
	Position = UDim2.new(0, 12, 1, -18),
	TextTruncate = Enum.TextTruncate.AtEnd,
})

local function createVersionRow(data)
	local restStroke = data.Recommended and T.borderStrong or T.border
	local restRail = data.Recommended and T.accent or T.border
	local restIndex = data.Recommended and T.accentGlow or T.faint

	local row = create("TextButton", {
		Name = data.Name,
		Size = UDim2.new(1, 0, 0, ROW_H),
		BackgroundColor3 = T.surface,
		AutoButtonColor = false,
		Text = "",
		LayoutOrder = data.Order or 0,
		ClipsDescendants = true,
		Parent = rowsHolder,
	})
	corner(row, 4)
	local rowStroke = stroke(row, restStroke, 1, 0)

	local rowRail = line(row, UDim2.fromOffset(2, ROW_H - 20), UDim2.fromOffset(0, 10), restRail)

	local index = label(row, data.Index, 18, restIndex, FONT_MONO, {
		Size = UDim2.fromOffset(30, 22),
		Position = UDim2.fromOffset(10, 8),
	})

	local rowTitle = label(row, data.Title, 12, T.text, FONT_HEAVY, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 15),
		Position = UDim2.fromOffset(44, 9),
	})

	local tags = create("Frame", {
		Size = UDim2.fromOffset(120, 15),
		Position = UDim2.fromOffset(130, 9),
		BackgroundTransparency = 1,
		Parent = row,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
		Parent = tags,
	})
	-- Keep the tags right after the title text.
	local function placeTags()
		tags.Position = UDim2.fromOffset(44 + rowTitle.AbsoluteSize.X + 8, 9)
	end
	rowTitle:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeTags)
	task.defer(placeTags)

	tag(tags, data.BadgeText, T.success, 1)
	if data.Recommended then
		tag(tags, "REC", T.accentGlow, 2)
	end

	label(row, "UPD " .. data.LastUpdate, 9, T.faint, FONT_MONO, {
		Size = UDim2.fromOffset(90, 15),
		Position = UDim2.new(1, -116, 0, 9),
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	label(row, data.Note, 10, T.muted, FONT_REGULAR, {
		Size = UDim2.new(1, -74, 0, 26),
		Position = UDim2.fromOffset(44, 27),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})

	local arrow = label(row, ">", 13, T.faint, FONT_MONO, {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.new(1, -24, 0.5, -8),
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	row.MouseEnter:Connect(function()
		tween(row, 0.14, { BackgroundColor3 = T.surfaceHover })
		tween(rowStroke, 0.14, { Color = T.accent })
		tween(rowRail, 0.14, { BackgroundColor3 = T.accentGlow, Size = UDim2.fromOffset(2, ROW_H - 8), Position = UDim2.fromOffset(0, 4) })
		tween(index, 0.14, { TextColor3 = T.accentGlow })
		tween(arrow, 0.14, { TextColor3 = T.accentGlow, Position = UDim2.new(1, -20, 0.5, -8) })
	end)
	row.MouseLeave:Connect(function()
		tween(row, 0.14, { BackgroundColor3 = T.surface })
		tween(rowStroke, 0.14, { Color = restStroke })
		tween(rowRail, 0.14, { BackgroundColor3 = restRail, Size = UDim2.fromOffset(2, ROW_H - 20), Position = UDim2.fromOffset(0, 10) })
		tween(index, 0.14, { TextColor3 = restIndex })
		tween(arrow, 0.14, { TextColor3 = T.faint, Position = UDim2.new(1, -24, 0.5, -8) })
	end)

	return row
end

local selectedUrl = nil
local selectedKey = nil
local hasSelected = false
local isClosed = false

local function updateChooserScale()
	local vp = camera.ViewportSize
	local scale = math.min(vp.X / (PANEL_W + 40), vp.Y / (PANEL_H + 40))
	chooserScale.Scale = math.clamp(scale, 0.6, 1.15)
end

updateChooserScale()
local viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateChooserScale)

local panelScanTween = loop(panelScan, 2.6, { Position = UDim2.new(0, 0, 1, 0) })

local function stopChooserAnimations()
	if panelScanTween then panelScanTween:Cancel() end
	if viewportConnection then viewportConnection:Disconnect() end
end

local function closeChooserAndExit()
	if isClosed then
		return
	end
	isClosed = true
	stopChooserAnimations()
	screenGui:Destroy()
end

local function closeChooserForLoading()
	stopChooserAnimations()
	tween(introScale, 0.18, { Scale = 0.97 })
	fadeOut(chooserOverlay, 0.18)
	if chooserOverlay and chooserOverlay.Parent then
		chooserOverlay:Destroy()
	end
end

local newRow = createVersionRow({
	Name = "NewVersionRow",
	Order = 1,
	Index = "01",
	Title = "NEW BUILD",
	BadgeText = "STABLE",
	Recommended = true,
	Note = "Notes : Sudah Stable diuji disemua RF > 24h",
	LastUpdate = "01.08.26",
})

local oldRow = createVersionRow({
	Name = "OldVersionRow",
	Order = 2,
	Index = "02",
	Title = "OLD BUILD",
	BadgeText = "STABLE",
	Note = "Issue : Stable namun sudah tidak ada update, dan cepat atau lambat akan mati.",
	LastUpdate = "24.06.26",
})

-- Auto-select drain line along the bottom of the NEW row.
local autoFill = line(newRow, UDim2.new(1, 0, 0, 2), UDim2.new(0, 0, 1, -2), T.white)
gradient(autoFill, T.accent, T.accentGlow, 0)
local autoFillTween = TweenService:Create(
	autoFill,
	TweenInfo.new(AUTO_SELECT_SECONDS, Enum.EasingStyle.Linear),
	{ Size = UDim2.new(0, 0, 0, 2) }
)
autoFillTween:Play()

local function selectVersion(key)
	if hasSelected or isClosed then
		return
	end

	hasSelected = true
	selectedKey = key
	selectedUrl = VERSION_URLS[key]
	autoFillTween:Cancel()
	closeChooserForLoading()
	root.Visible = true
end

newRow.MouseButton1Click:Connect(function()
	selectVersion("NEW")
end)

oldRow.MouseButton1Click:Connect(function()
	selectVersion("OLD")
end)

closeButton.MouseEnter:Connect(function()
	tween(closeButton, 0.14, { BackgroundColor3 = T.accentSoft, TextColor3 = T.accentGlow })
	tween(closeStroke, 0.14, { Color = T.accent })
end)

closeButton.MouseLeave:Connect(function()
	tween(closeButton, 0.14, { BackgroundColor3 = T.surface, TextColor3 = T.muted })
	tween(closeStroke, 0.14, { Color = T.border })
end)

closeButton.MouseButton1Click:Connect(function()
	closeChooserAndExit()
end)

-- Intro.
tween(introScale, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
decode(chooserTitle, "SELECT BUILD", 0.45)
decode(chooserTag, "YUI//LOADER", 0.5)

-- =========================================================
-- AUTO-SELECT COUNTDOWN
-- =========================================================
local function setDescCountdown(sec)
	chooserDesc.Text = string.format("> AUTO-INIT NEW BUILD IN %02ds", sec)
end

setDescCountdown(AUTO_SELECT_SECONDS)

task.spawn(function()
	local startTime = tick()
	local remaining = AUTO_SELECT_SECONDS

	while remaining > 0 do
		if hasSelected or isClosed then
			return
		end

		local elapsed = tick() - startTime
		remaining = math.max(0, AUTO_SELECT_SECONDS - math.floor(elapsed))

		if chooserDesc and chooserDesc.Parent then
			setDescCountdown(remaining)
		end

		task.wait(0.1)
	end

	if not hasSelected and not isClosed then
		if chooserDesc and chooserDesc.Parent then
			chooserDesc.Text = "> AUTO-SELECTING NEW BUILD..."
		end
		selectVersion("NEW")
	end
end)

-- =========================================================
-- ERROR POPUP (slim)
-- =========================================================
local function showErrorPopup(code)
	code = tostring(code or "UNKNOWN")

	local overlay = create("Frame", {
		Name = "ErrorOverlay",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(4, 1, 2),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Parent = screenGui,
	})

	local modal = create("Frame", {
		Name = "Modal",
		Size = UDim2.fromOffset(320, 146),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = T.canvas,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = overlay,
	})
	corner(modal, 5)
	stroke(modal, T.border, 1, 0)
	brackets(modal, T.danger, 12, 2)
	local modalScale = create("UIScale", { Scale = 0.95, Parent = modal })

	local strip = line(modal, UDim2.new(1, 0, 0, 1), UDim2.fromOffset(0, 0), T.danger)
	fadeEdges(gradient(strip, T.white, T.white, 0))

	local warnMark = create("Frame", {
		Size = UDim2.fromOffset(13, 13),
		Position = UDim2.fromOffset(20, 20),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = 45,
		BackgroundColor3 = T.danger,
		BorderSizePixel = 0,
		Parent = modal,
	})
	corner(warnMark, 2)
	label(warnMark, "!", 10, T.canvas, FONT_HEAVY, {
		Size = UDim2.fromScale(1, 1),
		Rotation = -45,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local errTitle = label(modal, "", 13, T.danger, FONT_HEAVY, {
		Size = UDim2.new(1, -60, 0, 16),
		Position = UDim2.fromOffset(36, 12),
	})
	decode(errTitle, "KODE ERROR {" .. code .. "}", 0.4)

	label(modal, "> SYS.FAULT  ·  LOAD ABORTED", 9, T.faint, FONT_MONO, {
		Size = UDim2.new(1, -60, 0, 11),
		Position = UDim2.fromOffset(36, 29),
	})

	line(modal, UDim2.new(1, -24, 0, 1), UDim2.fromOffset(12, 46), T.border)

	label(modal, "Mohon maaf saya saat ini koneksi kamu bermasalah atau server lisensi tidak dapat terhubung.. silahkan ulangi atau tanya admin di whatsapp", 11, T.text, FONT_REGULAR, {
		Size = UDim2.new(1, -24, 0, 46),
		Position = UDim2.fromOffset(12, 54),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})

	local okButton = create("TextButton", {
		Size = UDim2.fromOffset(84, 24),
		Position = UDim2.new(1, -96, 1, -34),
		BackgroundColor3 = T.accentSoft,
		Text = "TUTUP",
		TextColor3 = T.accentGlow,
		Font = FONT_MONO,
		TextSize = 11,
		AutoButtonColor = false,
		Parent = modal,
	})
	corner(okButton, 3)
	local okStroke = stroke(okButton, T.accent, 1, 0)

	okButton.MouseEnter:Connect(function()
		tween(okButton, 0.14, { BackgroundColor3 = T.accent, TextColor3 = T.white })
		tween(okStroke, 0.14, { Color = T.accentGlow })
	end)
	okButton.MouseLeave:Connect(function()
		tween(okButton, 0.14, { BackgroundColor3 = T.accentSoft, TextColor3 = T.accentGlow })
		tween(okStroke, 0.14, { Color = T.accent })
	end)
	okButton.MouseButton1Click:Connect(function()
		overlay:Destroy()
	end)

	tween(modalScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
end

local function extractHttpCode(err)
	if typeof(err) ~= "string" then
		return "UNKNOWN"
	end

	local code = err:match("(%d%d%d)")
	if code then
		return code
	end

	if err:find("ConnectFail") or err:find("Timedout") or err:find("Timeout") or err:find("SslConnectFail") then
		return "CONNECTION"
	end

	return "UNKNOWN"
end

-- =========================================================
-- LOADER ANIMATION
-- =========================================================
local hudTweens = {}

local function startHudAnimations()
	hudTweens[#hudTweens + 1] = loop(coreRing, 1.2, { Rotation = 405 })
	hudTweens[#hudTweens + 1] = loop(scan, 1.6, { Position = UDim2.new(1, 0, 0, 0) })
	local pulse = TweenService:Create(
		core,
		TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Size = UDim2.fromOffset(6, 6) }
	)
	pulse:Play()
	hudTweens[#hudTweens + 1] = pulse
end

local function stopHudAnimations()
	for _, t in ipairs(hudTweens) do
		t:Cancel()
	end
	table.clear(hudTweens)
end

-- Recolors the whole HUD (used for ONLINE / FAULT states).
local function setHudColor(color)
	litColor = color
	headColor = color
	coreRingStroke.Color = color
	percent.TextColor3 = color
	for _, p in ipairs(rootBrackets) do
		p.BackgroundColor3 = color
	end
	rail.BackgroundColor3 = color
	core.BackgroundColor3 = color
	scan.BackgroundColor3 = color
	renderSegments(lastLit / SEG_COUNT, true)
end

local isDone = false
local hasError = false

local function updateProgress(v)
	v = math.clamp(v, 0, 1)
	renderSegments(v)
	percent.Text = string.format("%03d%%", math.floor(v * 100))
end

task.spawn(function()
	local displayed = 0

	while not hasSelected and not isClosed do
		task.wait()
	end

	if isClosed then
		return
	end

	decode(title, "YUI // WEBHOOK", 0.4)
	startHudAnimations()

	while not isDone and not isClosed do
		local target = 0.94
		displayed = displayed + (target - displayed) * 0.04
		updateProgress(displayed)
		task.wait()
	end

	if not hasError and not isClosed then
		setStatus("ONLINE  ·  " .. tostring(selectedKey or "NEW") .. " BUILD", T.success)
		updateProgress(1)
		setHudColor(T.success)
	end
end)

-- =========================================================
-- MAIN EXECUTION
-- =========================================================
task.spawn(function()
	while not selectedUrl and not isClosed do
		task.wait()
	end

	if isClosed or not selectedUrl then
		return
	end

	setStatus("LINKING " .. tostring(selectedKey) .. " BUILD", T.muted)

	local success, err = pcall(function()
		local source = game:HttpGet(withCacheBuster(selectedUrl), true)

		setStatus("COMPILING", T.muted)
		local chunk = loadstring(source)

		if not chunk then
			error("LOADSTRING_FAILED")
		end

		local baseEnv = getfenv(chunk)
		local customEnv = setmetatable({
			yui_license_monitor = yui_license_monitor
		}, {
			__index = baseEnv
		})

		setfenv(chunk, customEnv)
		setStatus("EXECUTING", T.accentGlow)
		chunk()
	end)

	if not success then
		hasError = true

		local code = extractHttpCode(err)

		setStatus("FAULT  ·  " .. code, T.danger)
		setHudColor(T.danger)

		warn("[YUI Loader] Error:", err)

		task.wait(0.8)
		isDone = true
		stopHudAnimations()
		fadeOut(root, 0.25)
		root.Visible = false
		showErrorPopup(code)
		return
	end

	isDone = true
	task.wait(0.6)

	stopHudAnimations()
	fadeOut(root, 0.25)
	screenGui:Destroy()
end)
