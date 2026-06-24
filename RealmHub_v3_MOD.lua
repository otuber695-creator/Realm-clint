--[[
	================================================================
	  REALM HUB v3 — DARK EDITION (MODIFICADO)
	  StarterPlayer > StarterPlayerScripts > LocalScript
	================================================================
	MUDANCAS:
	- Config: apenas ajuste de posicao e tamanho da bolinha + interface
	- Fonte padrao: GothamBold
	- Aba Player: busca por nome, avatar ao lado, opcoes Teleportar/Visualizar
	- Visualizar: câmera ORBITAL — segue o alvo, rotaciona com botao direito,
	              zoom com scroll, sem travar atras do personagem
	- Barra lateral de jogadores: abre/fecha com botao fixo na tela
	- Aba Credito preenchida
	================================================================
]]

local Players          = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera    = workspace.CurrentCamera

local DONO_USERNAME = "Xxjames_hosxX"

local PanelConfig = {
	NomePainel  = "Realm Hub",
	Fonte       = Enum.Font.GothamBold,
	SomClique   = "rbxassetid://876939830",
	BoasVindas  = true,
	MsgBoas     = "Seja bem-vindo na Realm Studio!",
}

local BOLINHA_ID = "rbxassetid://82875007698553"
local FUNDO_ID   = "rbxassetid://95752772849086"

-- Paleta dark
local C = {
	bg0        = Color3.fromRGB(10, 9, 16),
	bg1        = Color3.fromRGB(15, 13, 24),
	bg2        = Color3.fromRGB(20, 18, 32),
	bg3        = Color3.fromRGB(26, 22, 42),
	accent     = Color3.fromRGB(120, 80, 240),
	accentDim  = Color3.fromRGB(80, 50, 180),
	accentGlow = Color3.fromRGB(160, 120, 255),
	text       = Color3.fromRGB(230, 225, 245),
	textDim    = Color3.fromRGB(150, 140, 175),
	textMuted  = Color3.fromRGB(90,  84, 120),
	green      = Color3.fromRGB(70, 200, 120),
	red        = Color3.fromRGB(200, 70, 80),
	border     = Color3.fromRGB(50, 40, 80),
}

-- ================================================================
-- FONTE GLOBAL
-- ================================================================
local allText = {}
local function reg(obj)
	obj.Font = PanelConfig.Fonte
	table.insert(allText, obj)
	return obj
end

-- Som
local snd = Instance.new("Sound")
snd.SoundId = PanelConfig.SomClique
snd.Volume  = 0.4
snd.Parent  = playerGui
local function click() snd:Play() end

-- ScreenGui
local sg = Instance.new("ScreenGui")
sg.Name           = "RealmHubGui"
sg.ResetOnSpawn   = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.IgnoreGuiInset = true
sg.Parent         = playerGui

-- ================================================================
-- ARRASTAR
-- ================================================================
local function drag(frame, handle, cb)
	local on, s0, p0, moved = false, nil, nil, false
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1
			or i.UserInputType == Enum.UserInputType.Touch then
			on, moved = true, false
			s0 = i.Position; p0 = frame.Position
			local c; c = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					on = false; c:Disconnect()
					if cb then cb(moved) end
				end
			end)
		end
	end)
	handle.InputChanged:Connect(function(i)
		if on and (i.UserInputType == Enum.UserInputType.MouseMovement
			or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - s0
			if d.Magnitude > 3 then moved = true end
			frame.Position = UDim2.new(p0.X.Scale, p0.X.Offset+d.X, p0.Y.Scale, p0.Y.Offset+d.Y)
		end
	end)
end

-- Helpers
local function mkFrame(parent, x, y, w, h, col, tr)
	local f = Instance.new("Frame", parent)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = col or C.bg2
	f.BackgroundTransparency = tr or 0
	f.ZIndex = (parent.ZIndex or 5) + 1
	return f
end

local function corner(obj, r)
	Instance.new("UICorner", obj).CornerRadius = UDim.new(0, r or 12)
end

local function stroke(obj, col, th, tr)
	local s = Instance.new("UIStroke", obj)
	s.Color = col or C.border
	s.Thickness = th or 1
	s.Transparency = tr or 0
	return s
end

local function mkLabel(parent, props)
	local l = Instance.new("TextLabel", parent)
	l.BackgroundTransparency = 1
	l.ZIndex = (parent.ZIndex or 5) + 1
	for k,v in pairs(props) do l[k]=v end
	return reg(l)
end

local function mkButton(parent, props)
	local b = Instance.new("TextButton", parent)
	b.BackgroundTransparency = 0
	b.AutoButtonColor = false
	b.ZIndex = (parent.ZIndex or 5) + 1
	for k,v in pairs(props) do b[k]=v end
	return reg(b)
end

local function hoverBtn(b, col, hov)
	b.MouseEnter:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12), {BackgroundColor3=hov}):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.12), {BackgroundColor3=col}):Play()
	end)
end

-- ================================================================
-- BOLINHA
-- ================================================================
local bolinhaSize   = 58
local bolinhaX      = 24
local bolinhaY      = -29

local bolinha = Instance.new("ImageButton")
bolinha.Name  = "Bolinha"
bolinha.Size  = UDim2.fromOffset(bolinhaSize, bolinhaSize)
bolinha.Position = UDim2.new(0, bolinhaX, 0.5, bolinhaY)
bolinha.Image = BOLINHA_ID
bolinha.BackgroundTransparency = 1
bolinha.ZIndex = 10
bolinha.Parent = sg
corner(bolinha, 999)
local bStroke = stroke(bolinha, C.accentGlow, 2, 0.2)

bolinha.MouseEnter:Connect(function()
	TweenService:Create(bolinha, TweenInfo.new(0.15), {
		Size = UDim2.fromOffset(bolinhaSize+6, bolinhaSize+6),
	}):Play()
end)
bolinha.MouseLeave:Connect(function()
	TweenService:Create(bolinha, TweenInfo.new(0.15), {
		Size = UDim2.fromOffset(bolinhaSize, bolinhaSize),
	}):Play()
end)

-- ================================================================
-- MENU PRINCIPAL
-- ================================================================
local MW, MH   = 600, 440
local MW_MIN   = Vector2.new(400, 280)
local MW_MAX   = Vector2.new(940, 700)
local minimized = false
local prevH     = MH

local menu = Instance.new("Frame")
menu.Name   = "Menu"
menu.Size   = UDim2.fromOffset(MW, MH)
menu.Position = UDim2.new(0, 100, 0.5, -MH/2)
menu.BackgroundColor3 = C.bg1
menu.BackgroundTransparency = 0
menu.Visible = false
menu.ZIndex  = 5
menu.ClipsDescendants = true
menu.Parent  = sg
corner(menu, 16)
local mStroke = stroke(menu, C.accent, 1.5, 0.5)

local fundo = Instance.new("ImageLabel", menu)
fundo.Size  = UDim2.fromScale(1,1)
fundo.Image = FUNDO_ID
fundo.ImageTransparency = 0.93
fundo.ImageColor3 = C.accent
fundo.ScaleType   = Enum.ScaleType.Crop
fundo.BackgroundTransparency = 1
fundo.ZIndex = 5
corner(fundo, 16)

-- ================================================================
-- TOP BAR
-- ================================================================
local TB_H = 42
local topBar = Instance.new("Frame", menu)
topBar.Size  = UDim2.new(1, 0, 0, TB_H)
topBar.BackgroundColor3 = C.bg0
topBar.BackgroundTransparency = 0
topBar.ZIndex = 7
corner(topBar, 16)

local tbFill = Instance.new("Frame", topBar)
tbFill.Size = UDim2.new(1, 0, 0, 16)
tbFill.Position = UDim2.new(0, 0, 1, -16)
tbFill.BackgroundColor3 = C.bg0
tbFill.BackgroundTransparency = 0
tbFill.BorderSizePixel = 0
tbFill.ZIndex = 7

local tbLine = Instance.new("Frame", menu)
tbLine.Size = UDim2.new(1, 0, 0, 1)
tbLine.Position = UDim2.fromOffset(0, TB_H)
tbLine.BackgroundColor3 = C.accent
tbLine.BackgroundTransparency = 0.7
tbLine.ZIndex = 8

local titulo = mkLabel(topBar, {
	Size = UDim2.new(1, -120, 1, 0),
	Position = UDim2.fromOffset(18, 0),
	Text = PanelConfig.NomePainel,
	TextColor3 = C.text,
	TextSize = 17,
	TextXAlignment = Enum.TextXAlignment.Left,
	Font = Enum.Font.GothamBold,
	ZIndex = 8,
})

local versaoLbl = mkLabel(topBar, {
	Size = UDim2.fromOffset(50, TB_H),
	Position = UDim2.new(0, 105, 0, 0),
	Text = "v3.0",
	TextColor3 = C.textMuted,
	TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 8,
})

local btnMin = mkButton(topBar, {
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.new(1, -68, 0.5, -14),
	BackgroundColor3 = C.bg3,
	Text = "—",
	TextColor3 = C.textDim,
	TextSize = 15,
	Font = Enum.Font.GothamBold,
	ZIndex = 9,
})
corner(btnMin, 8)
hoverBtn(btnMin, C.bg3, C.accentDim)

local btnX = mkButton(topBar, {
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.new(1, -36, 0.5, -14),
	BackgroundColor3 = C.bg3,
	Text = "x",
	TextColor3 = C.textDim,
	TextSize = 14,
	Font = Enum.Font.GothamBold,
	ZIndex = 9,
})
corner(btnX, 8)
hoverBtn(btnX, C.bg3, Color3.fromRGB(160, 50, 60))

btnX.MouseButton1Click:Connect(function()
	click()
	TweenService:Create(menu, TweenInfo.new(0.16, Enum.EasingStyle.Quad),
		{Size = UDim2.fromOffset(MW, 0)}):Play()
	task.delay(0.16, function() menu.Visible = false; menu.Size = UDim2.fromOffset(MW, MH) end)
end)

btnMin.MouseButton1Click:Connect(function()
	click()
	if minimized then
		TweenService:Create(menu, TweenInfo.new(0.22, Enum.EasingStyle.Quad),
			{Size = UDim2.fromOffset(menu.Size.X.Offset, prevH)}):Play()
		minimized = false
	else
		prevH = menu.Size.Y.Offset
		TweenService:Create(menu, TweenInfo.new(0.22, Enum.EasingStyle.Quad),
			{Size = UDim2.fromOffset(menu.Size.X.Offset, TB_H)}):Play()
		minimized = true
	end
end)

drag(menu, topBar, nil)

-- ================================================================
-- SIDEBAR
-- ================================================================
local SB_W = 120
local CONTENT_Y = TB_H + 1

local sideBar = Instance.new("Frame", menu)
sideBar.Size = UDim2.new(0, SB_W, 1, -CONTENT_Y)
sideBar.Position = UDim2.fromOffset(0, CONTENT_Y)
sideBar.BackgroundColor3 = C.bg0
sideBar.BackgroundTransparency = 0
sideBar.ZIndex = 6

local sbSep = Instance.new("Frame", menu)
sbSep.Size = UDim2.new(0, 1, 1, -CONTENT_Y)
sbSep.Position = UDim2.fromOffset(SB_W, CONTENT_Y)
sbSep.BackgroundColor3 = C.border
sbSep.ZIndex = 7

local sbList = Instance.new("UIListLayout", sideBar)
sbList.Padding = UDim.new(0, 3)
sbList.SortOrder = Enum.SortOrder.LayoutOrder
local sbPad = Instance.new("UIPadding", sideBar)
sbPad.PaddingTop = UDim.new(0, 10)
sbPad.PaddingLeft = UDim.new(0, 8)
sbPad.PaddingRight = UDim.new(0, 8)

local sbIndicator = Instance.new("Frame", sideBar)
sbIndicator.Size = UDim2.fromOffset(3, 30)
sbIndicator.BackgroundColor3 = C.accent
sbIndicator.ZIndex = 8
corner(sbIndicator, 999)

local contentArea = Instance.new("Frame", menu)
contentArea.Size = UDim2.new(1, -SB_W, 1, -CONTENT_Y)
contentArea.Position = UDim2.fromOffset(SB_W+1, CONTENT_Y)
contentArea.BackgroundTransparency = 1
contentArea.ClipsDescendants = true
contentArea.ZIndex = 6

local abas = {
	{key="Info",    label="Info"},
	{key="Player",  label="Jogador"},
	{key="Skin",    label="Skin"},
	{key="Poder",   label="Poder"},
	{key="Musica",  label="Musica"},
	{key="Prot",    label="Protecao"},
	{key="Config",  label="Config"},
	{key="Credito", label="Credito"},
}

local abaFrames = {}
local abaBtns   = {}

local function selecionarAba(key)
	for k, f in pairs(abaFrames) do f.Visible = (k == key) end
	for k, b in pairs(abaBtns) do
		if k == key then
			TweenService:Create(b, TweenInfo.new(0.15), {
				BackgroundColor3 = C.bg3,
				TextColor3 = C.text,
			}):Play()
			local pos = b.Position
			TweenService:Create(sbIndicator, TweenInfo.new(0.18, Enum.EasingStyle.Quad),
				{Position = UDim2.fromOffset(-4, pos.Y.Offset + 3)}):Play()
		else
			TweenService:Create(b, TweenInfo.new(0.15), {
				BackgroundColor3 = Color3.fromRGB(0,0,0),
				TextColor3 = C.textMuted,
			}):Play()
		end
	end
end

for i, info in ipairs(abas) do
	local btn = mkButton(sideBar, {
		Name = "Aba_"..info.key,
		Size = UDim2.new(1, 0, 0, 34),
		LayoutOrder = i,
		BackgroundColor3 = Color3.fromRGB(0,0,0),
		BackgroundTransparency = 0,
		Text = info.label,
		TextColor3 = C.textMuted,
		TextSize = 11,
		ZIndex = 7,
	})
	corner(btn, 8)
	btn.MouseButton1Click:Connect(function() click(); selecionarAba(info.key) end)
	abaBtns[info.key] = btn

	local fr = Instance.new("Frame", contentArea)
	fr.Size = UDim2.fromScale(1,1)
	fr.BackgroundTransparency = 1
	fr.Visible = false
	fr.ZIndex = 6
	abaFrames[info.key] = fr

	-- placeholder para abas ainda sem conteudo
	if info.key == "Musica" then
		mkLabel(fr, {
			Size = UDim2.fromScale(1,1),
			Text = info.label .. "\n\nem breve",
			TextColor3 = C.textMuted,
			TextSize = 13,
			ZIndex = 6,
		})
	end
end

-- ================================================================
-- ABA INFO
-- ================================================================
do
	local frame = abaFrames["Info"]
	local pad = Instance.new("UIPadding", frame)
	pad.PaddingTop = UDim.new(0, 14)
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)

	local vlist = Instance.new("UIListLayout", frame)
	vlist.Padding = UDim.new(0, 12)
	vlist.SortOrder = Enum.SortOrder.LayoutOrder
	vlist.HorizontalAlignment = Enum.HorizontalAlignment.Center

	-- CARD PERFIL
	local profileCard = Instance.new("Frame", frame)
	profileCard.Name = "ProfileCard"
	profileCard.Size = UDim2.new(1, 0, 0, 116)
	profileCard.BackgroundColor3 = C.bg2
	profileCard.LayoutOrder = 1
	profileCard.ZIndex = 7
	corner(profileCard, 14)
	stroke(profileCard, C.border, 1, 0.5)

	local avFrame = Instance.new("Frame", profileCard)
	avFrame.Size = UDim2.fromOffset(62, 62)
	avFrame.Position = UDim2.fromOffset(14, 14)
	avFrame.BackgroundColor3 = C.bg3
	avFrame.ZIndex = 8
	corner(avFrame, 999)
	stroke(avFrame, C.accent, 2, 0.3)

	local avImg = Instance.new("ImageLabel", avFrame)
	avImg.Size = UDim2.fromScale(1,1)
	avImg.BackgroundTransparency = 1
	avImg.Image = BOLINHA_ID
	avImg.ZIndex = 9
	corner(avImg, 999)

	task.spawn(function()
		local ok, thumb = pcall(function()
			return Players:GetUserThumbnailAsync(
				player.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size420x420
			)
		end)
		if ok and thumb then avImg.Image = thumb end
	end)

	local onDot = Instance.new("Frame", profileCard)
	onDot.Size = UDim2.fromOffset(14, 14)
	onDot.Position = UDim2.fromOffset(56, 62)
	onDot.BackgroundColor3 = C.green
	onDot.ZIndex = 10
	corner(onDot, 999)
	stroke(onDot, C.bg2, 2, 0)

	task.spawn(function()
		while onDot.Parent do
			TweenService:Create(onDot, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{BackgroundTransparency=0.5}):Play()
			task.wait(1)
			TweenService:Create(onDot, TweenInfo.new(1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{BackgroundTransparency=0}):Play()
			task.wait(1)
		end
	end)

	mkLabel(profileCard, {
		Size = UDim2.new(1, -92, 0, 24),
		Position = UDim2.fromOffset(84, 18),
		Text = player.DisplayName,
		TextColor3 = C.text,
		TextSize = 16,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 8,
	})
	mkLabel(profileCard, {
		Size = UDim2.new(1, -92, 0, 16),
		Position = UDim2.fromOffset(84, 42),
		Text = "@" .. player.Name,
		TextColor3 = C.textMuted,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 8,
	})
	mkLabel(profileCard, {
		Size = UDim2.new(1, -92, 0, 16),
		Position = UDim2.fromOffset(84, 60),
		Text = "Bem-vindo ao Realm Hub",
		TextColor3 = C.accentGlow,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 8,
	})
	mkLabel(profileCard, {
		Size = UDim2.new(1, -16, 0, 16),
		Position = UDim2.fromOffset(14, 90),
		Text = "ID: " .. tostring(player.UserId),
		TextColor3 = C.textMuted,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 8,
	})

	-- CARD STATUS
	local statusCard = Instance.new("Frame", frame)
	statusCard.Size = UDim2.new(1, 0, 0, 148)
	statusCard.BackgroundColor3 = C.bg2
	statusCard.LayoutOrder = 2
	statusCard.ZIndex = 7
	corner(statusCard, 14)
	stroke(statusCard, C.border, 1, 0.5)

	mkLabel(statusCard, {
		Size = UDim2.new(1, -14, 0, 24),
		Position = UDim2.fromOffset(14, 10),
		Text = "Status da sessao",
		TextColor3 = C.textDim,
		TextSize = 11,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 8,
	})

	local stDiv = Instance.new("Frame", statusCard)
	stDiv.Size = UDim2.new(1, -28, 0, 1)
	stDiv.Position = UDim2.fromOffset(14, 34)
	stDiv.BackgroundColor3 = C.border
	stDiv.ZIndex = 8

	local function mkRow(lbl, y)
		mkLabel(statusCard, {
			Size = UDim2.fromOffset(80, 22),
			Position = UDim2.fromOffset(14, y),
			Text = lbl,
			TextColor3 = C.textMuted,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 8,
		})
		local val = mkLabel(statusCard, {
			Size = UDim2.new(1, -100, 0, 22),
			Position = UDim2.fromOffset(96, y),
			Text = "--",
			TextColor3 = C.text,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 8,
		})
		return val
	end

	local vFps    = mkRow("FPS",      42)
	local vTempo  = mkRow("Sessao",   66)
	local vPing   = mkRow("Ping",     90)
	local vServer = mkRow("Servidor", 114)
	vServer.Text = tostring(game.PlaceId)

	local t0 = os.time()
	local buf = {}
	RunService.Heartbeat:Connect(function(dt)
		table.insert(buf, 1/dt)
		if #buf > 15 then table.remove(buf, 1) end
		if not menu.Visible then return end
		local sum = 0
		for _,v in ipairs(buf) do sum=sum+v end
		vFps.Text = math.floor(sum/#buf) .. " fps"
		local s = os.time()-t0
		vTempo.Text = string.format("%02d:%02d:%02d", s//3600, (s%3600)//60, s%60)
	end)

	task.spawn(function()
		while vPing.Parent do
			local c0 = os.clock(); task.wait()
			vPing.Text = math.floor((os.clock()-c0)*1000) .. " ms"
			task.wait(3)
		end
	end)
end

-- ================================================================
-- ABA SKIN — COPIA AVATAR LOCAL
-- ================================================================
do
	local frame = abaFrames["Skin"]

	local pad = Instance.new("UIPadding", frame)
	pad.PaddingTop    = UDim.new(0, 12)
	pad.PaddingLeft   = UDim.new(0, 12)
	pad.PaddingRight  = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 12)

	local leftP = Instance.new("Frame", frame)
	leftP.Size = UDim2.new(0.48, -4, 1, 0)
	leftP.BackgroundTransparency = 1
	leftP.ZIndex = 7

	local div = Instance.new("Frame", frame)
	div.Size = UDim2.new(0, 1, 1, -10)
	div.Position = UDim2.new(0.48, 2, 0, 5)
	div.BackgroundColor3 = C.border
	div.ZIndex = 7

	local rightP = Instance.new("Frame", frame)
	rightP.Size = UDim2.new(0.52, -4, 1, 0)
	rightP.Position = UDim2.new(0.48, 8, 0, 0)
	rightP.BackgroundTransparency = 1
	rightP.ZIndex = 7

	local padL = Instance.new("UIPadding", leftP)
	padL.PaddingRight = UDim.new(0, 4)

	mkLabel(leftP, {
		Size = UDim2.new(1, 0, 0, 16),
		Text = "Jogadores online",
		TextColor3 = C.textMuted,
		TextSize = 10,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 8,
	})

	local skinScroll = Instance.new("ScrollingFrame", leftP)
	skinScroll.Size = UDim2.new(1, 0, 1, -22)
	skinScroll.Position = UDim2.fromOffset(0, 20)
	skinScroll.BackgroundTransparency = 1
	skinScroll.ScrollBarThickness = 3
	skinScroll.ScrollBarImageColor3 = C.accent
	skinScroll.ZIndex = 8
	skinScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	skinScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	skinScroll.CanvasSize = UDim2.fromOffset(0, 0)

	local skinListLayout = Instance.new("UIListLayout", skinScroll)
	skinListLayout.Padding = UDim.new(0, 4)
	skinListLayout.SortOrder = Enum.SortOrder.Name

	local padR = Instance.new("UIPadding", rightP)
	padR.PaddingLeft = UDim.new(0, 4)

	local previewCard = Instance.new("Frame", rightP)
	previewCard.Size = UDim2.new(1, 0, 0, 160)
	previewCard.BackgroundColor3 = C.bg2
	previewCard.Visible = false
	previewCard.ZIndex = 8
	corner(previewCard, 12)
	stroke(previewCard, C.border, 1, 0.4)

	local prevAvFrame = Instance.new("Frame", previewCard)
	prevAvFrame.Size = UDim2.fromOffset(80, 80)
	prevAvFrame.Position = UDim2.new(0.5, -40, 0, 10)
	prevAvFrame.BackgroundColor3 = C.bg3
	prevAvFrame.ZIndex = 9
	corner(prevAvFrame, 999)
	stroke(prevAvFrame, C.accent, 2, 0.2)

	local prevAvImg = Instance.new("ImageLabel", prevAvFrame)
	prevAvImg.Size = UDim2.fromScale(1,1)
	prevAvImg.BackgroundTransparency = 1
	prevAvImg.Image = BOLINHA_ID
	prevAvImg.ZIndex = 10
	corner(prevAvImg, 999)

	local prevName = mkLabel(previewCard, {
		Size = UDim2.new(1, -10, 0, 18),
		Position = UDim2.fromOffset(5, 96),
		Text = "---",
		TextColor3 = C.text,
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		ZIndex = 9,
	})
	local prevUser = mkLabel(previewCard, {
		Size = UDim2.new(1, -10, 0, 14),
		Position = UDim2.fromOffset(5, 114),
		Text = "@---",
		TextColor3 = C.textMuted,
		TextSize = 10,
		ZIndex = 9,
	})

	local prevDiv = Instance.new("Frame", previewCard)
	prevDiv.Size = UDim2.new(1, -20, 0, 1)
	prevDiv.Position = UDim2.fromOffset(10, 132)
	prevDiv.BackgroundColor3 = C.border
	prevDiv.ZIndex = 9

	local prevTipo = mkLabel(previewCard, {
		Size = UDim2.new(1, -10, 0, 18),
		Position = UDim2.fromOffset(5, 136),
		Text = "Avatar: --",
		TextColor3 = C.accentGlow,
		TextSize = 10,
		ZIndex = 9,
	})

	local btnCopiar = mkButton(rightP, {
		Size = UDim2.new(1, 0, 0, 34),
		Position = UDim2.fromOffset(0, 168),
		BackgroundColor3 = C.accent,
		Text = "Copiar Skin",
		TextColor3 = C.text,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		ZIndex = 8,
	})
	btnCopiar.Visible = false
	corner(btnCopiar, 9)
	hoverBtn(btnCopiar, C.accent, C.accentGlow)

	local btnRestaurar = mkButton(rightP, {
		Size = UDim2.new(1, 0, 0, 28),
		Position = UDim2.fromOffset(0, 208),
		BackgroundColor3 = C.bg3,
		Text = "Restaurar minha skin",
		TextColor3 = C.textDim,
		TextSize = 10,
		Font = Enum.Font.GothamBold,
		ZIndex = 8,
	})
	btnRestaurar.Visible = false
	corner(btnRestaurar, 8)
	hoverBtn(btnRestaurar, C.bg3, C.accentDim)

	local skinStatus = mkLabel(rightP, {
		Size = UDim2.new(1, 0, 0, 18),
		Position = UDim2.fromOffset(0, 242),
		Text = "",
		TextColor3 = C.green,
		TextSize = 10,
		ZIndex = 8,
	})

	local skinPlaceholder = mkLabel(rightP, {
		Size = UDim2.new(1, 0, 0, 60),
		Position = UDim2.fromOffset(0, 50),
		Text = "Selecione um\njogador ao lado",
		TextColor3 = C.textMuted,
		TextSize = 12,
		ZIndex = 8,
	})

	local function setSkinStatus(msg, isErr)
		skinStatus.Text = msg
		skinStatus.TextColor3 = isErr and C.red or C.green
	end

	local skinTargetPlayer = nil
	local backupDescricao   = nil

	local function detectarTipoAvatar(char)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum then return "Desconhecido" end
		if hum.RigType == Enum.HumanoidRigType.R6 then return "R6"
		elseif hum.RigType == Enum.HumanoidRigType.R15 then
			local torso = char:FindFirstChild("UpperTorso")
			if torso and torso.Size.Y > 1.5 then return "R15 / Rthro"
			else return "R15" end
		end
		return "Desconhecido"
	end

	local function loadPreview(userId, imgLabel)
		task.spawn(function()
			local ok, img = pcall(function()
				return Players:GetUserThumbnailAsync(
					userId,
					Enum.ThumbnailType.AvatarBust,
					Enum.ThumbnailSize.Size420x420
				)
			end)
			if ok and img then imgLabel.Image = img end
		end)
	end

	local function selecionarAlvoSkin(p)
		skinTargetPlayer = p
		previewCard.Visible = true
		skinPlaceholder.Visible = false
		btnCopiar.Visible = true
		prevAvImg.Image = BOLINHA_ID
		prevName.Text = p.DisplayName
		prevUser.Text = "@" .. p.Name
		loadPreview(p.UserId, prevAvImg)
		if p.Character then
			prevTipo.Text = "Avatar: " .. detectarTipoAvatar(p.Character)
		else
			prevTipo.Text = "Avatar: --"
		end
		setSkinStatus("")
	end

	local skinItems = {}

	local function limparSkinLista()
		for _, item in pairs(skinItems) do
			if item and item.Parent then item:Destroy() end
		end
		skinItems = {}
	end

	local function construirSkinLista()
		limparSkinLista()
		for _, p in ipairs(Players:GetPlayers()) do
			if p == player then continue end

			local row = Instance.new("Frame", skinScroll)
			row.Name = p.Name
			row.Size = UDim2.new(1, -4, 0, 38)
			row.BackgroundColor3 = C.bg3
			row.BackgroundTransparency = 0.3
			row.ZIndex = 9
			corner(row, 8)

			local miniAv = Instance.new("Frame", row)
			miniAv.Size = UDim2.fromOffset(28, 28)
			miniAv.Position = UDim2.fromOffset(5, 5)
			miniAv.BackgroundColor3 = C.bg2
			miniAv.ZIndex = 10
			corner(miniAv, 999)

			local miniImg = Instance.new("ImageLabel", miniAv)
			miniImg.Size = UDim2.fromScale(1,1)
			miniImg.BackgroundTransparency = 1
			miniImg.Image = BOLINHA_ID
			miniImg.ZIndex = 11
			corner(miniImg, 999)

			task.spawn(function()
				local ok, img = pcall(function()
					return Players:GetUserThumbnailAsync(
						p.UserId,
						Enum.ThumbnailType.HeadShot,
						Enum.ThumbnailSize.Size420x420
					)
				end)
				if ok and img then miniImg.Image = img end
			end)

			mkLabel(row, {
				Size = UDim2.new(1, -40, 0, 16),
				Position = UDim2.fromOffset(38, 4),
				Text = p.DisplayName,
				TextColor3 = C.text,
				TextSize = 11,
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 10,
			})
			mkLabel(row, {
				Size = UDim2.new(1, -40, 0, 14),
				Position = UDim2.fromOffset(38, 21),
				Text = "@" .. p.Name,
				TextColor3 = C.textMuted,
				TextSize = 9,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 10,
			})

			local hitbox = Instance.new("TextButton", row)
			hitbox.Size = UDim2.fromScale(1,1)
			hitbox.BackgroundTransparency = 1
			hitbox.Text = ""
			hitbox.ZIndex = 12

			hitbox.MouseEnter:Connect(function()
				TweenService:Create(row, TweenInfo.new(0.1), {
					BackgroundColor3 = C.bg2,
					BackgroundTransparency = 0,
				}):Play()
			end)
			hitbox.MouseLeave:Connect(function()
				TweenService:Create(row, TweenInfo.new(0.1), {
					BackgroundColor3 = C.bg3,
					BackgroundTransparency = 0.3,
				}):Play()
			end)
			hitbox.MouseButton1Click:Connect(function()
				click()
				selecionarAlvoSkin(p)
			end)

			table.insert(skinItems, row)
		end
	end

	btnCopiar.MouseButton1Click:Connect(function()
		if not skinTargetPlayer then return end
		click()
		local myChar     = player.Character
		local targetChar = skinTargetPlayer.Character
		if not myChar or not targetChar then setSkinStatus("Personagem nao disponivel!", true); return end
		local myHum = myChar:FindFirstChildOfClass("Humanoid")
		if not myHum then setSkinStatus("Humanoid nao encontrado!", true); return end
		if not backupDescricao then
			local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(player.UserId) end)
			if ok then backupDescricao = desc end
		end
		local ok, targetDesc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(skinTargetPlayer.UserId) end)
		if not ok or not targetDesc then setSkinStatus("Falha ao buscar descricao!", true); return end
		local applyOk, applyErr = pcall(function() myHum:ApplyDescription(targetDesc) end)
		if applyOk then
			btnRestaurar.Visible = true
			setSkinStatus("Skin de " .. skinTargetPlayer.DisplayName .. " copiada!", false)
		else
			setSkinStatus("Erro ao aplicar: " .. tostring(applyErr):sub(1,40), true)
		end
		task.delay(4, function() setSkinStatus("") end)
	end)

	btnRestaurar.MouseButton1Click:Connect(function()
		click()
		local myChar = player.Character
		local myHum  = myChar and myChar:FindFirstChildOfClass("Humanoid")
		if not myHum then setSkinStatus("Personagem nao disponivel!", true); return end
		local descToUse = backupDescricao
		if not descToUse then
			local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(player.UserId) end)
			if ok then descToUse = desc end
		end
		if descToUse then
			local ok = pcall(function() myHum:ApplyDescription(descToUse) end)
			if ok then
				setSkinStatus("Skin restaurada!", false)
				btnRestaurar.Visible = false
				backupDescricao = nil
			else
				setSkinStatus("Nao foi possivel restaurar.", true)
			end
		else
			setSkinStatus("Nao foi possivel restaurar.", true)
		end
		task.delay(3, function() setSkinStatus("") end)
	end)

	Players.PlayerAdded:Connect(function() construirSkinLista() end)
	Players.PlayerRemoving:Connect(function(p)
		if skinTargetPlayer == p then
			skinTargetPlayer = nil
			previewCard.Visible = false
			btnCopiar.Visible = false
			skinPlaceholder.Visible = true
			setSkinStatus("Jogador saiu.", true)
		end
		construirSkinLista()
	end)

	local skinAbaInit = false
	abaBtns["Skin"].MouseButton1Click:Connect(function()
		if not skinAbaInit then
			skinAbaInit = true
			construirSkinLista()
		end
	end)
end

-- ================================================================
-- ABA PLAYER
-- ================================================================
do
	local frame = abaFrames["Player"]

	-- ============================================================
	-- ESTADO DA CAMERA ORBITAL
	-- Angulos em radianos: camYaw = horizontal, camPitch = vertical
	-- O usuario arrasta com BOTAO DIREITO para orbitar livremente
	-- ============================================================
	local viewingTarget  = nil
	local viewingConn    = nil
	local origCamType    = nil
	local camYaw         = 0      -- rotacao horizontal (ao redor do Y)
	local camPitch       = 0.35   -- elevacao inicial leve
	local camDist        = 8      -- distancia do alvo

	-- Controle de drag de camera
	local camDragging    = false
	local camLastMouse   = nil
	local camDragConn    = nil
	local camEndConn     = nil
	local camScrollConn  = nil

	local function pararCamConns()
		if camDragConn   then camDragConn:Disconnect();   camDragConn   = nil end
		if camEndConn    then camEndConn:Disconnect();    camEndConn    = nil end
		if camScrollConn then camScrollConn:Disconnect(); camScrollConn = nil end
		camDragging = false
	end

	local function stopViewing()
		if viewingConn then viewingConn:Disconnect(); viewingConn = nil end
		if origCamType then camera.CameraType = origCamType; origCamType = nil end
		viewingTarget = nil
		pararCamConns()
	end

	-- Layout
	local leftPanel = Instance.new("Frame", frame)
	leftPanel.Size = UDim2.new(0.45, -1, 1, 0)
	leftPanel.BackgroundTransparency = 1
	leftPanel.ZIndex = 7

	local divider = Instance.new("Frame", frame)
	divider.Size = UDim2.new(0, 1, 1, -10)
	divider.Position = UDim2.new(0.45, 0, 0, 5)
	divider.BackgroundColor3 = C.border
	divider.ZIndex = 7

	local rightPanel = Instance.new("Frame", frame)
	rightPanel.Size = UDim2.new(0.55, -6, 1, 0)
	rightPanel.Position = UDim2.new(0.45, 6, 0, 0)
	rightPanel.BackgroundTransparency = 1
	rightPanel.ZIndex = 7

	-- ---- ESQUERDO ----
	local padL = Instance.new("UIPadding", leftPanel)
	padL.PaddingTop    = UDim.new(0, 10)
	padL.PaddingLeft   = UDim.new(0, 10)
	padL.PaddingRight  = UDim.new(0, 6)
	padL.PaddingBottom = UDim.new(0, 6)

	local searchBox_bg = Instance.new("Frame", leftPanel)
	searchBox_bg.Size = UDim2.new(1, 0, 0, 30)
	searchBox_bg.BackgroundColor3 = C.bg3
	searchBox_bg.ZIndex = 8
	corner(searchBox_bg, 8)
	stroke(searchBox_bg, C.border, 1, 0.4)

	local searchBox = Instance.new("TextBox", searchBox_bg)
	searchBox.Size = UDim2.new(1, -10, 1, 0)
	searchBox.Position = UDim2.fromOffset(6, 0)
	searchBox.BackgroundTransparency = 1
	searchBox.Text = ""
	searchBox.PlaceholderText = "Buscar jogador..."
	searchBox.PlaceholderColor3 = C.textMuted
	searchBox.TextColor3 = C.text
	searchBox.TextSize = 12
	searchBox.ClearTextOnFocus = false
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.ZIndex = 9
	reg(searchBox)

	local btnAtualizar = mkButton(leftPanel, {
		Size = UDim2.new(1, 0, 0, 26),
		Position = UDim2.fromOffset(0, 36),
		BackgroundColor3 = C.accentDim,
		Text = "Atualizar Lista",
		TextColor3 = C.text,
		TextSize = 11,
		Font = Enum.Font.GothamBold,
		ZIndex = 8,
	})
	corner(btnAtualizar, 7)
	hoverBtn(btnAtualizar, C.accentDim, C.accent)

	local listScroll = Instance.new("ScrollingFrame", leftPanel)
	listScroll.Size = UDim2.new(1, 0, 1, -70)
	listScroll.Position = UDim2.fromOffset(0, 68)
	listScroll.BackgroundTransparency = 1
	listScroll.ScrollBarThickness = 3
	listScroll.ScrollBarImageColor3 = C.accent
	listScroll.ZIndex = 8
	listScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	listScroll.CanvasSize = UDim2.fromOffset(0, 0)
	listScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y

	local listLayout = Instance.new("UIListLayout", listScroll)
	listLayout.Padding = UDim.new(0, 4)
	listLayout.SortOrder = Enum.SortOrder.Name

	-- ---- DIREITO ----
	local padR = Instance.new("UIPadding", rightPanel)
	padR.PaddingTop    = UDim.new(0, 10)
	padR.PaddingLeft   = UDim.new(0, 6)
	padR.PaddingRight  = UDim.new(0, 10)
	padR.PaddingBottom = UDim.new(0, 6)

	local detailCard = Instance.new("Frame", rightPanel)
	detailCard.Size = UDim2.new(1, 0, 0, 130)
	detailCard.BackgroundColor3 = C.bg2
	detailCard.ZIndex = 8
	detailCard.Visible = false
	corner(detailCard, 12)
	stroke(detailCard, C.border, 1, 0.4)

	local selAvFrame = Instance.new("Frame", detailCard)
	selAvFrame.Size = UDim2.fromOffset(56, 56)
	selAvFrame.Position = UDim2.fromOffset(10, 10)
	selAvFrame.BackgroundColor3 = C.bg3
	selAvFrame.ZIndex = 9
	corner(selAvFrame, 999)
	stroke(selAvFrame, C.accent, 2, 0.3)

	local selAvImg = Instance.new("ImageLabel", selAvFrame)
	selAvImg.Size = UDim2.fromScale(1,1)
	selAvImg.BackgroundTransparency = 1
	selAvImg.Image = BOLINHA_ID
	selAvImg.ZIndex = 10
	corner(selAvImg, 999)

	local selName = mkLabel(detailCard, {
		Size = UDim2.new(1, -80, 0, 20),
		Position = UDim2.fromOffset(74, 10),
		Text = "---",
		TextColor3 = C.text,
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 9,
	})
	local selUser = mkLabel(detailCard, {
		Size = UDim2.new(1, -80, 0, 14),
		Position = UDim2.fromOffset(74, 32),
		Text = "@---",
		TextColor3 = C.textMuted,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 9,
	})
	local selId = mkLabel(detailCard, {
		Size = UDim2.new(1, -80, 0, 14),
		Position = UDim2.fromOffset(74, 48),
		Text = "ID: ---",
		TextColor3 = C.textMuted,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 9,
	})

	local detDiv = Instance.new("Frame", detailCard)
	detDiv.Size = UDim2.new(1, -20, 0, 1)
	detDiv.Position = UDim2.fromOffset(10, 74)
	detDiv.BackgroundColor3 = C.border
	detDiv.ZIndex = 9

	local function mkAcaoBtn(text, color, xOff, yOff, w)
		local b = mkButton(detailCard, {
			Size = UDim2.fromOffset(w or 64, 30),
			Position = UDim2.fromOffset(xOff, yOff),
			BackgroundColor3 = color,
			Text = text,
			TextColor3 = C.text,
			TextSize = 10,
			Font = Enum.Font.GothamBold,
			ZIndex = 9,
		})
		corner(b, 7)
		return b
	end

	local btnTeleport   = mkAcaoBtn("Teleportar", C.accent,    8,  82, 80)
	local btnVisualizar = mkAcaoBtn("Visualizar", C.accentDim, 94, 82, 80)

	-- Dica de controles da camera (aparece so quando visualizando)
	local camHint = mkLabel(rightPanel, {
		Size = UDim2.new(1, 0, 0, 34),
		Position = UDim2.fromOffset(0, 136),
		Text = "Botao Direito: orbitar   Scroll: zoom",
		TextColor3 = C.textMuted,
		TextSize = 9,
		ZIndex = 8,
		Visible = false,
	})

	local viewingAtivo = false

	local function setVisualToggle(ativo)
		viewingAtivo = ativo
		camHint.Visible = ativo
		if ativo then
			TweenService:Create(btnVisualizar, TweenInfo.new(0.15), {BackgroundColor3 = C.green}):Play()
			btnVisualizar.Text = "Desativar"
		else
			TweenService:Create(btnVisualizar, TweenInfo.new(0.15), {BackgroundColor3 = C.accentDim}):Play()
			btnVisualizar.Text = "Visualizar"
		end
	end

	btnVisualizar.MouseEnter:Connect(function()
		TweenService:Create(btnVisualizar, TweenInfo.new(0.12), {
			BackgroundColor3 = viewingAtivo
				and C.green:Lerp(Color3.new(1,1,1), 0.2)
				or  C.accent,
		}):Play()
	end)
	btnVisualizar.MouseLeave:Connect(function()
		TweenService:Create(btnVisualizar, TweenInfo.new(0.12), {
			BackgroundColor3 = viewingAtivo and C.green or C.accentDim,
		}):Play()
	end)

	hoverBtn(btnTeleport, C.accent, C.accent:Lerp(Color3.new(1,1,1), 0.15))

	local statusMsg = mkLabel(rightPanel, {
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.fromOffset(0, 172),
		Text = "",
		TextColor3 = C.green,
		TextSize = 10,
		ZIndex = 8,
	})

	local placeholder = mkLabel(rightPanel, {
		Size = UDim2.fromScale(1, 0.6),
		Position = UDim2.fromOffset(0, 60),
		Text = "Selecione um\njogador ao lado",
		TextColor3 = C.textMuted,
		TextSize = 12,
		ZIndex = 8,
	})

	local selectedPlayer = nil

	local function setStatus(msg, isErr)
		statusMsg.Text = msg
		statusMsg.TextColor3 = isErr and C.red or C.green
	end

	local function loadAvatar(userId, imgLabel)
		task.spawn(function()
			local ok, thumb = pcall(function()
				return Players:GetUserThumbnailAsync(
					userId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size420x420
				)
			end)
			if ok and thumb then imgLabel.Image = thumb end
		end)
	end

	local function selecionarJogador(p)
		stopViewing()
		setVisualToggle(false)
		selectedPlayer = p
		detailCard.Visible = true
		placeholder.Visible = false
		selName.Text = p.DisplayName
		selUser.Text = "@" .. p.Name
		selId.Text   = "ID: " .. tostring(p.UserId)
		selAvImg.Image = BOLINHA_ID
		loadAvatar(p.UserId, selAvImg)
		setStatus("")
	end

	local playerItems = {}

	local function limparLista()
		for _, item in pairs(playerItems) do
			if item.frame and item.frame.Parent then item.frame:Destroy() end
		end
		playerItems = {}
	end

	local function construirLista(filtro)
		limparLista()
		for _, p in ipairs(Players:GetPlayers()) do
			if p == player then continue end
			local nome = p.Name:lower()
			if filtro and filtro ~= "" and not nome:find(filtro:lower(), 1, true) then continue end

			local row = Instance.new("Frame", listScroll)
			row.Name = p.Name
			row.Size = UDim2.new(1, -4, 0, 38)
			row.BackgroundColor3 = C.bg3
			row.BackgroundTransparency = 0.3
			row.ZIndex = 9
			corner(row, 8)

			local miniAv = Instance.new("Frame", row)
			miniAv.Size = UDim2.fromOffset(28, 28)
			miniAv.Position = UDim2.fromOffset(5, 5)
			miniAv.BackgroundColor3 = C.bg2
			miniAv.ZIndex = 10
			corner(miniAv, 999)

			local miniImg = Instance.new("ImageLabel", miniAv)
			miniImg.Size = UDim2.fromScale(1,1)
			miniImg.BackgroundTransparency = 1
			miniImg.Image = BOLINHA_ID
			miniImg.ZIndex = 11
			corner(miniImg, 999)
			loadAvatar(p.UserId, miniImg)

			mkLabel(row, {
				Size = UDim2.new(1, -40, 0, 16),
				Position = UDim2.fromOffset(38, 4),
				Text = p.DisplayName,
				TextColor3 = C.text,
				TextSize = 11,
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 10,
			})
			mkLabel(row, {
				Size = UDim2.new(1, -40, 0, 14),
				Position = UDim2.fromOffset(38, 21),
				Text = "@" .. p.Name,
				TextColor3 = C.textMuted,
				TextSize = 9,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 10,
			})

			local function setHighlight(on)
				TweenService:Create(row, TweenInfo.new(0.1), {
					BackgroundColor3 = on and C.bg2 or C.bg3,
					BackgroundTransparency = on and 0 or 0.3,
				}):Play()
			end

			local btn = Instance.new("TextButton", row)
			btn.Size = UDim2.fromScale(1,1)
			btn.BackgroundTransparency = 1
			btn.Text = ""
			btn.ZIndex = 12
			btn.MouseEnter:Connect(function() setHighlight(true) end)
			btn.MouseLeave:Connect(function() setHighlight(false) end)
			btn.MouseButton1Click:Connect(function()
				click()
				selecionarJogador(p)
			end)

			table.insert(playerItems, {frame = row, p = p})
		end
	end

	local function atualizarLista()
		construirLista(searchBox.Text)
		setStatus("Lista atualizada!", false)
		task.delay(2, function() setStatus("") end)
	end

	btnAtualizar.MouseButton1Click:Connect(function() click(); atualizarLista() end)
	searchBox:GetPropertyChangedSignal("Text"):Connect(function() construirLista(searchBox.Text) end)

	Players.PlayerAdded:Connect(function() construirLista(searchBox.Text) end)
	Players.PlayerRemoving:Connect(function(p)
		if selectedPlayer == p then
			selectedPlayer = nil
			detailCard.Visible = false
			placeholder.Visible = true
			stopViewing()
			setVisualToggle(false)
		end
		construirLista(searchBox.Text)
	end)

	-- TELEPORTAR
	btnTeleport.MouseButton1Click:Connect(function()
		if not selectedPlayer then return end
		click()
		local char = player.Character
		local targetChar = selectedPlayer.Character
		if not char or not targetChar then setStatus("Personagem nao encontrado!", true); return end
		local root = char:FindFirstChild("HumanoidRootPart")
		local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
		if root and targetRoot then
			root.CFrame = targetRoot.CFrame + Vector3.new(2, 0, 0)
			setStatus("Teleportado para " .. selectedPlayer.DisplayName, false)
		else
			setStatus("Erro ao teleportar.", true)
		end
		task.delay(3, function() setStatus("") end)
	end)

	-- ============================================================
	-- VISUALIZAR — CAMERA ORBITAL COMPLETA
	-- Botao direito: drag para orbitar (yaw + pitch)
	-- Scroll: aproximar / afastar
	-- Funciona em qualquer angulo, nao fica presa atras do alvo
	-- ============================================================
	local function pararVisualizacao()
		stopViewing()
		setVisualToggle(false)
		setStatus("Visualizacao encerrada.", false)
		task.delay(2, function() setStatus("") end)
	end

	local function iniciarVisualizacao()
		if not selectedPlayer then return end
		local targetChar = selectedPlayer.Character
		if not targetChar then setStatus("Personagem nao encontrado!", true); return end
		local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
		if not targetRoot then setStatus("Personagem sem raiz.", true); return end

		-- Salva camera original e assume controle
		origCamType = camera.CameraType
		camera.CameraType = Enum.CameraType.Scriptable
		viewingTarget = selectedPlayer

		-- Angulos iniciais: posiciona na frente/lateral do alvo
		camYaw   = 0
		camPitch = 0.35
		camDist  = 8

		setVisualToggle(true)
		setStatus("Visualizando " .. selectedPlayer.DisplayName .. "  |  Botao Dir = orbitar", false)

		-- ---- DRAG com botao direito ----
		camDragConn = UserInputService.InputBegan:Connect(function(i, processed)
			-- Ignora se foi capturado pela UI (ex: textbox)
			if processed then return end
			if i.UserInputType == Enum.UserInputType.MouseButton2 then
				camDragging  = true
				camLastMouse = i.Position
			end
		end)

		camEndConn = UserInputService.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton2 then
				camDragging = false
			end
		end)

		-- Mouse move → atualiza angulos da orbita
		-- Usamos InputChanged global para capturar mesmo fora do frame
		local movConn = UserInputService.InputChanged:Connect(function(i)
			if camDragging and i.UserInputType == Enum.UserInputType.MouseMovement then
				if camLastMouse then
					local delta = i.Position - camLastMouse
					-- Yaw  = gira ao redor do eixo Y (esquerda/direita)
					camYaw   = camYaw   - delta.X * 0.005
					-- Pitch = inclina para cima/baixo, limitado para nao girar demais
					camPitch = math.clamp(camPitch + delta.Y * 0.005, -1.4, 1.4)
				end
				camLastMouse = i.Position
			end
			-- Scroll = zoom
			if i.UserInputType == Enum.UserInputType.MouseWheel then
				camDist = math.clamp(camDist - i.Position.Z * 1.5, 2, 35)
			end
		end)

		-- Atualiza a camera a cada frame de render
		viewingConn = RunService.RenderStepped:Connect(function()
			if not viewingTarget or not viewingTarget.Character then
				pararVisualizacao()
				setStatus("Alvo saiu do jogo.", true)
				movConn:Disconnect()
				return
			end
			local vRoot = viewingTarget.Character:FindFirstChild("HumanoidRootPart")
			if not vRoot then return end

			local targetPos = vRoot.Position + Vector3.new(0, 1.5, 0) -- altura do torso

			-- Converte angulos esfericos em offset cartesiano
			-- camYaw  = rotacao horizontal
			-- camPitch = elevacao vertical
			local sinY = math.sin(camYaw)
			local cosY = math.cos(camYaw)
			local sinP = math.sin(camPitch)
			local cosP = math.cos(camPitch)

			local offset = Vector3.new(
				cosP * sinY,
				sinP,
				cosP * cosY
			) * camDist

			local camPos = targetPos + offset
			-- CFrame olhando do ponto da camera para o alvo
			camera.CFrame = CFrame.new(camPos, targetPos)
		end)

		-- Guarda movConn para desconectar ao parar
		-- Sobrescreve viewingConn para incluir ambos
		local origViewConn = viewingConn
		viewingConn = {
			Disconnect = function()
				origViewConn:Disconnect()
				movConn:Disconnect()
			end
		}
	end

	btnVisualizar.MouseButton1Click:Connect(function()
		if not selectedPlayer then return end
		click()
		if viewingAtivo then pararVisualizacao() else iniciarVisualizacao() end
	end)

	local playerAbaInit = false
	abaBtns["Player"].MouseButton1Click:Connect(function()
		if not playerAbaInit then
			playerAbaInit = true
			construirLista("")
		end
	end)
end

-- ================================================================
-- ABA PODER
-- ================================================================
local PODER_PADRAO = {speed=16, jump=50, grav=196.2}

local function getHumanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

do
	local frame = abaFrames["Poder"]
	local pad = Instance.new("UIPadding", frame)
	pad.PaddingTop = UDim.new(0, 14)
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)

	local vlist = Instance.new("UIListLayout", frame)
	vlist.Padding = UDim.new(0, 12)
	vlist.SortOrder = Enum.SortOrder.LayoutOrder

	mkLabel(frame, {
		Size = UDim2.new(1, 0, 0, 16),
		LayoutOrder = 0,
		Text = "Ajustes pessoais — so afeta voce",
		TextColor3 = C.textMuted,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 7,
	})

	local function mkCampo(label, lo, placeholder)
		local row = Instance.new("Frame", frame)
		row.Size = UDim2.new(1, 0, 0, 50)
		row.BackgroundTransparency = 1
		row.LayoutOrder = lo
		row.ZIndex = 7

		mkLabel(row, {
			Size = UDim2.new(1, 0, 0, 16),
			Text = label,
			TextColor3 = C.textDim,
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 7,
		})

		local box = Instance.new("Frame", row)
		box.Size = UDim2.new(1, 0, 0, 30)
		box.Position = UDim2.fromOffset(0, 18)
		box.BackgroundColor3 = C.bg3
		box.ZIndex = 7
		corner(box, 8)
		stroke(box, C.border, 1, 0.4)

		local tb = Instance.new("TextBox", box)
		tb.Size = UDim2.new(1, -16, 1, 0)
		tb.Position = UDim2.fromOffset(8, 0)
		tb.BackgroundTransparency = 1
		tb.Text = ""
		tb.PlaceholderText = placeholder
		tb.PlaceholderColor3 = C.textMuted
		tb.TextColor3 = C.text
		tb.TextSize = 13
		tb.ClearTextOnFocus = false
		tb.TextXAlignment = Enum.TextXAlignment.Left
		tb.ZIndex = 8
		reg(tb)
		return tb
	end

	local tbSpeed = mkCampo("Velocidade (WalkSpeed)", 1, "Ex: 16")
	local tbJump  = mkCampo("Super Pulo (JumpPower)", 2, "Ex: 50")
	local tbGrav  = mkCampo("Gravidade (Workspace)", 3, "Ex: 196.2")

	local function aplicarValor(tb, fn)
		tb.FocusLost:Connect(function(enterPressed)
			if not enterPressed then return end
			local n = tonumber(tb.Text)
			if n then fn(n); click()
			else tb.Text = "" end
		end)
	end

	aplicarValor(tbSpeed, function(n)
		local hum = getHumanoid()
		if hum then hum.WalkSpeed = n end
	end)
	aplicarValor(tbJump, function(n)
		local hum = getHumanoid()
		if hum then hum.UseJumpPower = true; hum.JumpPower = n end
	end)
	aplicarValor(tbGrav, function(n)
		workspace.Gravity = n
	end)

	local btnReset = mkButton(frame, {
		Size = UDim2.new(1, 0, 0, 36),
		LayoutOrder = 4,
		BackgroundColor3 = C.bg3,
		Text = "Resetar (Padrao)",
		TextColor3 = C.textDim,
		TextSize = 12,
		Font = Enum.Font.GothamBold,
		ZIndex = 7,
	})
	corner(btnReset, 8)
	hoverBtn(btnReset, C.bg3, C.accentDim)

	btnReset.MouseButton1Click:Connect(function()
		click()
		local hum = getHumanoid()
		if hum then hum.WalkSpeed = PODER_PADRAO.speed; hum.JumpPower = PODER_PADRAO.jump end
		workspace.Gravity = PODER_PADRAO.grav
		tbSpeed.Text = ""; tbJump.Text = ""; tbGrav.Text = ""
	end)

	player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid")
		local sn = tonumber(tbSpeed.Text)
		local jn = tonumber(tbJump.Text)
		if sn then hum.WalkSpeed = sn end
		if jn then hum.UseJumpPower = true; hum.JumpPower = jn end
	end)
end

-- ================================================================
-- ABA PROTECAO
-- ================================================================
do
	local frame = abaFrames["Prot"]

	local pad = Instance.new("UIPadding", frame)
	pad.PaddingTop    = UDim.new(0, 14)
	pad.PaddingLeft   = UDim.new(0, 14)
	pad.PaddingRight  = UDim.new(0, 14)
	pad.PaddingBottom = UDim.new(0, 14)

	local vlist = Instance.new("UIListLayout", frame)
	vlist.Padding = UDim.new(0, 10)
	vlist.SortOrder = Enum.SortOrder.LayoutOrder

	mkLabel(frame, {
		Size = UDim2.new(1, 0, 0, 16),
		LayoutOrder = 0,
		Text = "Protecoes locais — afetam so voce",
		TextColor3 = C.textMuted,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 7,
	})

	local function mkProtCard(parent, lo, titulo, descricao, onAtivar, onDesativar)
		local card = Instance.new("Frame", parent)
		card.Size = UDim2.new(1, 0, 0, 72)
		card.BackgroundColor3 = C.bg2
		card.LayoutOrder = lo
		card.ZIndex = 7
		corner(card, 12)
		stroke(card, C.border, 1, 0.5)

		local dot = Instance.new("Frame", card)
		dot.Size = UDim2.fromOffset(8, 8)
		dot.Position = UDim2.fromOffset(12, 14)
		dot.BackgroundColor3 = C.red
		dot.ZIndex = 9
		corner(dot, 999)

		mkLabel(card, {
			Size = UDim2.new(1, -110, 0, 20),
			Position = UDim2.fromOffset(26, 8),
			Text = titulo,
			TextColor3 = C.text,
			TextSize = 13,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 8,
		})

		mkLabel(card, {
			Size = UDim2.new(1, -110, 0, 28),
			Position = UDim2.fromOffset(26, 28),
			Text = descricao,
			TextColor3 = C.textMuted,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			ZIndex = 8,
		})

		local ativo = false
		local btnToggle = mkButton(card, {
			Size = UDim2.fromOffset(76, 28),
			Position = UDim2.new(1, -84, 0.5, -14),
			BackgroundColor3 = C.bg3,
			Text = "Ativar",
			TextColor3 = C.textDim,
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			ZIndex = 9,
		})
		corner(btnToggle, 8)

		local function atualizar()
			if ativo then
				TweenService:Create(btnToggle, TweenInfo.new(0.15), {BackgroundColor3 = C.green}):Play()
				btnToggle.TextColor3 = C.bg0
				btnToggle.Text = "Ativo"
				dot.BackgroundColor3 = C.green
			else
				TweenService:Create(btnToggle, TweenInfo.new(0.15), {BackgroundColor3 = C.bg3}):Play()
				btnToggle.TextColor3 = C.textDim
				btnToggle.Text = "Ativar"
				dot.BackgroundColor3 = C.red
			end
		end

		btnToggle.MouseEnter:Connect(function()
			TweenService:Create(btnToggle, TweenInfo.new(0.12), {
				BackgroundColor3 = ativo and C.green:Lerp(Color3.new(1,1,1),0.2) or C.accentDim,
			}):Play()
		end)
		btnToggle.MouseLeave:Connect(function()
			TweenService:Create(btnToggle, TweenInfo.new(0.12), {
				BackgroundColor3 = ativo and C.green or C.bg3,
			}):Play()
		end)

		btnToggle.MouseButton1Click:Connect(function()
			click()
			ativo = not ativo
			atualizar()
			if ativo then if onAtivar then onAtivar() end
			else if onDesativar then onDesativar() end end
		end)

		return card
	end

	local antiFlingConn = nil
	mkProtCard(frame, 1,
		"Anti Fling",
		"Impede que objetos (carros, cadeiras) te joguem para longe ou atravessem paredes.",
		function()
			antiFlingConn = RunService.Heartbeat:Connect(function()
				local char = player.Character
				if not char then return end
				local hrp = char:FindFirstChild("HumanoidRootPart")
				if not hrp then return end
				if hrp.AssemblyLinearVelocity.Magnitude > 200 then
					hrp.AssemblyLinearVelocity = Vector3.zero
				end
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum and hum.SeatPart then
					hum.Sit = false
					pcall(function() hum.SeatPart:Destroy() end)
				end
			end)
		end,
		function()
			if antiFlingConn then antiFlingConn:Disconnect(); antiFlingConn = nil end
		end
	)

	local antiSitConn = nil
	local antiSitHeart = nil
	local antiSitSpawnConn = nil

	local function conectarAntiSit(char)
		if antiSitConn then antiSitConn:Disconnect() end
		local hum = char:WaitForChild("Humanoid", 5)
		if not hum then return end
		antiSitConn = hum.Seated:Connect(function(isSeated)
			if isSeated then hum.Sit = false end
		end)
		if antiSitHeart then antiSitHeart:Disconnect() end
		antiSitHeart = RunService.Heartbeat:Connect(function()
			if hum and hum.Parent and hum.Sit then hum.Sit = false end
		end)
	end

	mkProtCard(frame, 2,
		"Anti Sit",
		"Impede que o personagem sente em cadeiras, veiculos ou assentos de qualquer tipo.",
		function()
			local char = player.Character
			if char then conectarAntiSit(char) end
			antiSitSpawnConn = player.CharacterAdded:Connect(function(c) conectarAntiSit(c) end)
		end,
		function()
			if antiSitConn      then antiSitConn:Disconnect();      antiSitConn      = nil end
			if antiSitHeart     then antiSitHeart:Disconnect();     antiSitHeart     = nil end
			if antiSitSpawnConn then antiSitSpawnConn:Disconnect(); antiSitSpawnConn = nil end
		end
	)
end

-- ================================================================
-- ABA CONFIG
-- ================================================================
do
	local frame = abaFrames["Config"]

	local scroll = Instance.new("ScrollingFrame", frame)
	scroll.Size = UDim2.fromScale(1,1)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = C.accent
	scroll.ZIndex = 7
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y

	local vl = Instance.new("UIListLayout", scroll)
	vl.Padding = UDim.new(0, 16)
	vl.SortOrder = Enum.SortOrder.LayoutOrder
	vl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local vp = Instance.new("UIPadding", scroll)
	vp.PaddingTop    = UDim.new(0, 14)
	vp.PaddingLeft   = UDim.new(0, 14)
	vp.PaddingRight  = UDim.new(0, 14)

	local function secHeader(txt, lo)
		local sec = Instance.new("Frame", scroll)
		sec.BackgroundTransparency = 1
		sec.LayoutOrder = lo
		sec.Size = UDim2.new(1, 0, 0, 24)
		sec.ZIndex = 7
		mkLabel(sec, {
			Size = UDim2.new(1, 0, 1, 0),
			Text = txt,
			TextColor3 = C.textMuted,
			TextSize = 10,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 7,
		})
		local div = Instance.new("Frame", sec)
		div.Size = UDim2.new(1, 0, 0, 1)
		div.Position = UDim2.fromOffset(0, 20)
		div.BackgroundColor3 = C.border
		div.ZIndex = 7
	end

	local function mkSliderRow(parent, labelTxt, lo, minV, maxV, defaultV, onChange)
		local row = Instance.new("Frame", parent)
		row.BackgroundTransparency = 1
		row.LayoutOrder = lo
		row.Size = UDim2.new(1, 0, 0, 52)
		row.ZIndex = 7

		mkLabel(row, {
			Size = UDim2.new(0.6, 0, 0, 18),
			Text = labelTxt,
			TextColor3 = C.textDim,
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 8,
		})

		local valLbl = mkLabel(row, {
			Size = UDim2.new(0.4, 0, 0, 18),
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = tostring(defaultV),
			TextColor3 = C.accentGlow,
			TextSize = 11,
			ZIndex = 8,
		})

		local track = Instance.new("Frame", row)
		track.Size = UDim2.new(1, 0, 0, 8)
		track.Position = UDim2.fromOffset(0, 24)
		track.BackgroundColor3 = C.bg3
		track.ZIndex = 8
		corner(track, 999)
		stroke(track, C.border, 1, 0.5)

		local fill = Instance.new("Frame", track)
		fill.Size = UDim2.new((defaultV - minV)/(maxV - minV), 0, 1, 0)
		fill.BackgroundColor3 = C.accent
		fill.ZIndex = 9
		corner(fill, 999)

		local thumb = Instance.new("Frame", track)
		local thumbSz = 14
		local pct = (defaultV - minV)/(maxV - minV)
		thumb.Size = UDim2.fromOffset(thumbSz, thumbSz)
		thumb.Position = UDim2.new(pct, -thumbSz/2, 0.5, -thumbSz/2)
		thumb.BackgroundColor3 = C.accentGlow
		thumb.ZIndex = 10
		corner(thumb, 999)

		local dragging = false
		local function updateSlider(absX)
			local p = math.clamp((absX - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
			local val = math.floor(minV + p * (maxV - minV))
			fill.Size = UDim2.new(p, 0, 1, 0)
			thumb.Position = UDim2.new(p, -thumbSz/2, 0.5, -thumbSz/2)
			valLbl.Text = tostring(val)
			onChange(val)
		end

		track.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 then
				dragging = true; updateSlider(i.Position.X)
			end
		end)
		UserInputService.InputChanged:Connect(function(i)
			if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then updateSlider(i.Position.X) end
		end)
		UserInputService.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
		end)
		return row
	end

	secHeader("BOLINHA — TAMANHO", 1)
	mkSliderRow(scroll, "Tamanho", 2, 30, 120, bolinhaSize, function(v)
		bolinhaSize = v
		bolinha.Size = UDim2.fromOffset(v, v)
		bolinha.Position = UDim2.new(0, bolinhaX, 0.5, -v/2)
	end)
	secHeader("BOLINHA — POSICAO HORIZONTAL", 3)
	mkSliderRow(scroll, "Posicao X", 4, 0, 400, bolinhaX, function(v)
		bolinhaX = v
		bolinha.Position = UDim2.new(0, v, 0.5, -bolinhaSize/2)
	end)
	secHeader("BOLINHA — POSICAO VERTICAL", 5)
	mkSliderRow(scroll, "Posicao Y (0 = centro)", 6, -500, 500, 0, function(v)
		bolinhaY = v
		bolinha.Position = UDim2.new(0, bolinhaX, 0.5, v - bolinhaSize/2)
	end)
	secHeader("INTERFACE — LARGURA DO PAINEL", 7)
	mkSliderRow(scroll, "Largura", 8, 400, 940, MW, function(v)
		menu.Size = UDim2.fromOffset(v, menu.Size.Y.Offset); MW = v
	end)
	secHeader("INTERFACE — ALTURA DO PAINEL", 9)
	mkSliderRow(scroll, "Altura", 10, 280, 700, MH, function(v)
		menu.Size = UDim2.fromOffset(menu.Size.X.Offset, v); MH = v
	end)
	scroll.CanvasSize = UDim2.fromOffset(0, 24*5 + 52*5 + 80)
end

-- ================================================================
-- ABA CREDITO
-- ================================================================
do
	local frame = abaFrames["Credito"]

	local pad = Instance.new("UIPadding", frame)
	pad.PaddingTop    = UDim.new(0, 20)
	pad.PaddingLeft   = UDim.new(0, 20)
	pad.PaddingRight  = UDim.new(0, 20)
	pad.PaddingBottom = UDim.new(0, 20)

	local vlist = Instance.new("UIListLayout", frame)
	vlist.Padding = UDim.new(0, 14)
	vlist.SortOrder = Enum.SortOrder.LayoutOrder
	vlist.HorizontalAlignment = Enum.HorizontalAlignment.Center

	-- Logo / titulo principal
	local logoCard = Instance.new("Frame", frame)
	logoCard.Size = UDim2.new(1, 0, 0, 80)
	logoCard.BackgroundColor3 = C.bg2
	logoCard.LayoutOrder = 1
	logoCard.ZIndex = 7
	corner(logoCard, 14)
	stroke(logoCard, C.accent, 1.5, 0.3)

	-- Brilho do logo
	local logoBg = Instance.new("ImageLabel", logoCard)
	logoBg.Size  = UDim2.fromScale(1,1)
	logoBg.Image = FUNDO_ID
	logoBg.ImageTransparency = 0.88
	logoBg.ImageColor3 = C.accent
	logoBg.ScaleType   = Enum.ScaleType.Crop
	logoBg.BackgroundTransparency = 1
	logoBg.ZIndex = 7
	corner(logoBg, 14)

	mkLabel(logoCard, {
		Size = UDim2.new(1, 0, 0, 36),
		Position = UDim2.fromOffset(0, 8),
		Text = "⚡ Realm Hub",
		TextColor3 = C.accentGlow,
		TextSize = 24,
		Font = Enum.Font.GothamBold,
		ZIndex = 8,
	})
	mkLabel(logoCard, {
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.fromOffset(0, 46),
		Text = "v3.0  —  Dark Edition",
		TextColor3 = C.textMuted,
		TextSize = 11,
		ZIndex = 8,
	})

	-- Funcao para criar linha de info com icone
	local function mkInfoCard(lo, icone, label, valor, corValor)
		local card = Instance.new("Frame", frame)
		card.Size = UDim2.new(1, 0, 0, 54)
		card.BackgroundColor3 = C.bg2
		card.LayoutOrder = lo
		card.ZIndex = 7
		corner(card, 12)
		stroke(card, C.border, 1, 0.5)

		-- Icone
		mkLabel(card, {
			Size = UDim2.fromOffset(36, 54),
			Position = UDim2.fromOffset(0, 0),
			Text = icone,
			TextColor3 = C.accent,
			TextSize = 20,
			Font = Enum.Font.GothamBold,
			ZIndex = 8,
		})

		-- Linha vertical separadora
		local sep = Instance.new("Frame", card)
		sep.Size = UDim2.new(0, 1, 0, 30)
		sep.Position = UDim2.fromOffset(40, 12)
		sep.BackgroundColor3 = C.border
		sep.ZIndex = 8

		mkLabel(card, {
			Size = UDim2.new(1, -52, 0, 20),
			Position = UDim2.fromOffset(50, 8),
			Text = label,
			TextColor3 = C.textMuted,
			TextSize = 10,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 8,
		})
		mkLabel(card, {
			Size = UDim2.new(1, -52, 0, 20),
			Position = UDim2.fromOffset(50, 28),
			Text = valor,
			TextColor3 = corValor or C.text,
			TextSize = 12,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 8,
		})

		return card
	end

	mkInfoCard(2, "👤", "CRIADOR / BY",  "Light Bolt",             C.accentGlow)
	mkInfoCard(3, "👑", "DONO",          "Xxjames_hosxX",          C.text)
	mkInfoCard(4, "📱", "TIK TOK",       "@light.bolt",            Color3.fromRGB(255, 60, 100))
	mkInfoCard(5, "💬", "DISCORD",       "discord.gg/77mpV5DZBY",  Color3.fromRGB(88, 101, 242))

	-- Card de rodape
	local footCard = Instance.new("Frame", frame)
	footCard.Size = UDim2.new(1, 0, 0, 36)
	footCard.BackgroundColor3 = C.bg0
	footCard.LayoutOrder = 6
	footCard.ZIndex = 7
	corner(footCard, 10)

	mkLabel(footCard, {
		Size = UDim2.fromScale(1, 1),
		Text = "Feito com ❤ pela Realm Studio",
		TextColor3 = C.textMuted,
		TextSize = 10,
		ZIndex = 8,
	})
end

-- ================================================================
-- BARRA LATERAL DE JOGADORES (botao fixo na tela)
-- ================================================================
do
	-- Botao flutuante no canto direito
	local barraBtn = Instance.new("ImageButton")
	barraBtn.Name  = "BarraJogadoresBtn"
	barraBtn.Size  = UDim2.fromOffset(38, 38)
	barraBtn.Position = UDim2.new(1, -52, 0.5, -19)
	barraBtn.BackgroundColor3 = C.bg1
	barraBtn.ZIndex = 10
	barraBtn.Image  = ""
	barraBtn.Parent = sg
	corner(barraBtn, 10)
	stroke(barraBtn, C.accent, 1.5, 0.4)

	-- Icone de pessoas (texto simples)
	local barraBtnIcon = mkLabel(barraBtn, {
		Size = UDim2.fromScale(1,1),
		Text = "👥",
		TextSize = 18,
		ZIndex = 11,
	})

	barraBtn.MouseEnter:Connect(function()
		TweenService:Create(barraBtn, TweenInfo.new(0.12), {BackgroundColor3 = C.accentDim}):Play()
	end)
	barraBtn.MouseLeave:Connect(function()
		TweenService:Create(barraBtn, TweenInfo.new(0.12), {BackgroundColor3 = C.bg1}):Play()
	end)

	-- Painel lateral que desliza pela direita
	local BARRA_W  = 220
	local BARRA_H  = 380
	local barraPainel = Instance.new("Frame")
	barraPainel.Name  = "BarraJogadores"
	barraPainel.Size  = UDim2.fromOffset(BARRA_W, BARRA_H)
	barraPainel.Position = UDim2.new(1, 0, 0.5, -BARRA_H/2)  -- comeca fora da tela
	barraPainel.BackgroundColor3 = C.bg1
	barraPainel.ZIndex = 15
	barraPainel.ClipsDescendants = true
	barraPainel.Parent = sg
	corner(barraPainel, 14)
	stroke(barraPainel, C.accent, 1.5, 0.4)

	-- Fundo decorativo
	local barraBg = Instance.new("ImageLabel", barraPainel)
	barraBg.Size  = UDim2.fromScale(1,1)
	barraBg.Image = FUNDO_ID
	barraBg.ImageTransparency = 0.94
	barraBg.ImageColor3 = C.accent
	barraBg.ScaleType   = Enum.ScaleType.Crop
	barraBg.BackgroundTransparency = 1
	barraBg.ZIndex = 15
	corner(barraBg, 14)

	-- Header
	local barraHeader = Instance.new("Frame", barraPainel)
	barraHeader.Size = UDim2.new(1, 0, 0, 40)
	barraHeader.BackgroundColor3 = C.bg0
	barraHeader.ZIndex = 16
	corner(barraHeader, 14)

	local barraHeaderFill = Instance.new("Frame", barraHeader)
	barraHeaderFill.Size = UDim2.new(1, 0, 0, 14)
	barraHeaderFill.Position = UDim2.new(0, 0, 1, -14)
	barraHeaderFill.BackgroundColor3 = C.bg0
	barraHeaderFill.ZIndex = 16

	mkLabel(barraHeader, {
		Size = UDim2.new(1, -44, 1, 0),
		Position = UDim2.fromOffset(12, 0),
		Text = "Jogadores Online",
		TextColor3 = C.text,
		TextSize = 13,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 17,
	})

	local barraDiv = Instance.new("Frame", barraPainel)
	barraDiv.Size = UDim2.new(1, 0, 0, 1)
	barraDiv.Position = UDim2.fromOffset(0, 40)
	barraDiv.BackgroundColor3 = C.accent
	barraDiv.BackgroundTransparency = 0.7
	barraDiv.ZIndex = 16

	-- Contador de jogadores
	local barraCount = mkLabel(barraPainel, {
		Size = UDim2.new(1, -20, 0, 18),
		Position = UDim2.fromOffset(10, 48),
		Text = "0 jogadores",
		TextColor3 = C.textMuted,
		TextSize = 10,
		Font = Enum.Font.GothamBold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 16,
	})

	-- Scroll com lista
	local barraScroll = Instance.new("ScrollingFrame", barraPainel)
	barraScroll.Size = UDim2.new(1, 0, 1, -74)
	barraScroll.Position = UDim2.fromOffset(0, 70)
	barraScroll.BackgroundTransparency = 1
	barraScroll.ScrollBarThickness = 3
	barraScroll.ScrollBarImageColor3 = C.accent
	barraScroll.ZIndex = 16
	barraScroll.ScrollingDirection = Enum.ScrollingDirection.Y
	barraScroll.CanvasSize = UDim2.fromOffset(0, 0)
	barraScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y

	local barraListLayout = Instance.new("UIListLayout", barraScroll)
	barraListLayout.Padding = UDim.new(0, 4)
	barraListLayout.SortOrder = Enum.SortOrder.Name

	local barraListPad = Instance.new("UIPadding", barraScroll)
	barraListPad.PaddingLeft   = UDim.new(0, 8)
	barraListPad.PaddingRight  = UDim.new(0, 8)
	barraListPad.PaddingTop    = UDim.new(0, 4)
	barraListPad.PaddingBottom = UDim.new(0, 8)

	local barraAberta = false
	local barraItems  = {}

	local function limparBarraLista()
		for _, item in pairs(barraItems) do
			if item and item.Parent then item:Destroy() end
		end
		barraItems = {}
	end

	local function construirBarraLista()
		limparBarraLista()
		local lista = Players:GetPlayers()
		local count = 0
		for _, p in ipairs(lista) do
			count = count + 1
			local row = Instance.new("Frame", barraScroll)
			row.Name = p.Name
			row.Size = UDim2.new(1, 0, 0, 44)
			row.BackgroundColor3 = C.bg2
			row.BackgroundTransparency = 0
			row.ZIndex = 17
			corner(row, 10)

			-- Mini avatar
			local av = Instance.new("Frame", row)
			av.Size = UDim2.fromOffset(32, 32)
			av.Position = UDim2.fromOffset(6, 6)
			av.BackgroundColor3 = C.bg3
			av.ZIndex = 18
			corner(av, 999)
			if p == player then
				stroke(av, C.accentGlow, 2, 0)
			else
				stroke(av, C.accent, 1.5, 0.3)
			end

			local avImg = Instance.new("ImageLabel", av)
			avImg.Size = UDim2.fromScale(1,1)
			avImg.BackgroundTransparency = 1
			avImg.Image = BOLINHA_ID
			avImg.ZIndex = 19
			corner(avImg, 999)

			task.spawn(function()
				local ok, img = pcall(function()
					return Players:GetUserThumbnailAsync(
						p.UserId,
						Enum.ThumbnailType.HeadShot,
						Enum.ThumbnailSize.Size420x420
					)
				end)
				if ok and img then avImg.Image = img end
			end)

			-- Ponto verde (online)
			local dot = Instance.new("Frame", av)
			dot.Size = UDim2.fromOffset(9, 9)
			dot.Position = UDim2.fromOffset(23, 23)
			dot.BackgroundColor3 = C.green
			dot.ZIndex = 20
			corner(dot, 999)
			stroke(dot, C.bg2, 2, 0)

			-- Nome e usuario
			mkLabel(row, {
				Size = UDim2.new(1, -48, 0, 18),
				Position = UDim2.fromOffset(44, 5),
				Text = p.DisplayName .. (p == player and " (voce)" or ""),
				TextColor3 = p == player and C.accentGlow or C.text,
				TextSize = 11,
				Font = Enum.Font.GothamBold,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 18,
			})
			mkLabel(row, {
				Size = UDim2.new(1, -48, 0, 16),
				Position = UDim2.fromOffset(44, 24),
				Text = "@" .. p.Name,
				TextColor3 = C.textMuted,
				TextSize = 9,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 18,
			})

			-- Hover apenas para outros jogadores
			if p ~= player then
				local hitbox = Instance.new("TextButton", row)
				hitbox.Size = UDim2.fromScale(1,1)
				hitbox.BackgroundTransparency = 1
				hitbox.Text = ""
				hitbox.ZIndex = 20
				hitbox.MouseEnter:Connect(function()
					TweenService:Create(row, TweenInfo.new(0.1), {BackgroundColor3 = C.bg3}):Play()
				end)
				hitbox.MouseLeave:Connect(function()
					TweenService:Create(row, TweenInfo.new(0.1), {BackgroundColor3 = C.bg2}):Play()
				end)
				-- Clica no jogador na barra → vai direto para a aba Jogador e o seleciona
				hitbox.MouseButton1Click:Connect(function()
					click()
					-- Fecha a barra
					TweenService:Create(barraPainel, TweenInfo.new(0.2, Enum.EasingStyle.Quad),
						{Position = UDim2.new(1, 0, 0.5, -BARRA_H/2)}):Play()
					barraAberta = false
					-- Abre o menu principal se fechado
					if not menu.Visible then
						menu.Size = UDim2.fromOffset(MW, 0)
						menu.Visible = true
						TweenService:Create(menu, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
							{Size=UDim2.fromOffset(MW,MH)}):Play()
					end
					-- Navega para aba Jogador
					selecionarAba("Player")
					-- Dispara clique no botao da aba para inicializar se necessario
					abaBtns["Player"]:Fire and abaBtns["Player"]:Fire("MouseButton1Click")
				end)
			end

			table.insert(barraItems, row)
		end

		local outros = count - 1
		barraCount.Text = tostring(count) .. " jogador" .. (count == 1 and "" or "es")
			.. "  (" .. tostring(outros < 0 and 0 or outros) .. " outro" .. (outros == 1 and "" or "s") .. ")"
	end

	-- Toggle do painel
	barraBtn.MouseButton1Click:Connect(function()
		click()
		barraAberta = not barraAberta
		if barraAberta then
			construirBarraLista()
			-- Desliza para dentro
			TweenService:Create(barraPainel, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{Position = UDim2.new(1, -(BARRA_W + 8), 0.5, -BARRA_H/2)}):Play()
		else
			-- Desliza para fora
			TweenService:Create(barraPainel, TweenInfo.new(0.18, Enum.EasingStyle.Quad),
				{Position = UDim2.new(1, 0, 0.5, -BARRA_H/2)}):Play()
		end
	end)

	-- Atualiza quando jogadores entram/saem (se painel aberto)
	Players.PlayerAdded:Connect(function()
		if barraAberta then construirBarraLista() end
	end)
	Players.PlayerRemoving:Connect(function()
		if barraAberta then construirBarraLista() end
	end)
end

-- ================================================================
-- RESIZE HANDLE
-- ================================================================
local rHandle = Instance.new("Frame", menu)
rHandle.Size = UDim2.fromOffset(18,18)
rHandle.Position = UDim2.new(1,-18,1,-18)
rHandle.BackgroundTransparency = 1
rHandle.ZIndex = 9
local rLbl = Instance.new("TextLabel", rHandle)
rLbl.Size = UDim2.fromScale(1,1)
rLbl.BackgroundTransparency = 1
rLbl.Text = "/"
rLbl.TextColor3 = C.border
rLbl.Font = Enum.Font.GothamBold
rLbl.TextSize = 14
rLbl.ZIndex = 9
rLbl.Rotation = 45

do
	local on, s0, sz = false, nil, nil
	rHandle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			on=true; s0=i.Position; sz=menu.Size
			local c; c=i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then on=false; c:Disconnect() end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if on and i.UserInputType == Enum.UserInputType.MouseMovement then
			local d = i.Position - s0
			menu.Size = UDim2.fromOffset(
				math.clamp(sz.X.Offset+d.X, MW_MIN.X, MW_MAX.X),
				math.clamp(sz.Y.Offset+d.Y, MW_MIN.Y, MW_MAX.Y)
			)
		end
	end)
end

-- ================================================================
-- ANIMACOES (breathing)
-- ================================================================
local function breathe(s, a, b, dur)
	task.spawn(function()
		while s.Parent do
			TweenService:Create(s, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{Transparency=b}):Play()
			task.wait(dur)
			TweenService:Create(s, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{Transparency=a}):Play()
			task.wait(dur)
		end
	end)
end
breathe(mStroke, 0.3, 0.75, 2.2)
breathe(bStroke, 0.1, 0.65, 1.4)

-- ================================================================
-- CLIQUE BOLINHA
-- ================================================================
local arrastou = false
drag(bolinha, bolinha, function(m) arrastou = m end)

bolinha.MouseButton1Click:Connect(function()
	if arrastou then arrastou=false; return end
	click()
	if not menu.Visible then
		menu.Size = UDim2.fromOffset(MW, 0)
		menu.Visible = true
		TweenService:Create(menu, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{Size=UDim2.fromOffset(MW,MH)}):Play()
	else
		TweenService:Create(menu, TweenInfo.new(0.16, Enum.EasingStyle.Quad),
			{Size=UDim2.fromOffset(MW,0)}):Play()
		task.delay(0.16, function()
			menu.Visible = false
			menu.Size = UDim2.fromOffset(MW, MH)
		end)
	end
end)

selecionarAba("Info")

-- ================================================================
-- BOAS VINDAS
-- ================================================================
if PanelConfig.BoasVindas then
	task.spawn(function()
		game:GetService("TextChatService"):DisplaySystemMessage(PanelConfig.MsgBoas)
	end)
end

print("[Realm Hub v3 MOD] Carregado com sucesso.")
