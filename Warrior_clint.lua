--[[
	WARRIOR CLIENT v1.3  |  Menu para o mapa "Dead Freds"  (ARQUIVO ÚNICO)
	Dev: Lightbolt_dev

	Onde colocar: ServerScriptService  ->  Script  (só este, não precisa de mais nada)
	Ele roda no servidor (troca o som das caixas/veículos para todos) e se copia
	sozinho para os jogadores (RunContext = Client) para abrir o menu.

	Se você tinha o LocalScript e o script WarriorSom antigos, APAGUE os dois
	para o menu não abrir duas vezes.

	Estrutura:
	1. Servidor    -> som para todos + distribui o menu
	2. Config      -> textos, cores, ícones, imagens, catálogo de músicas, teleports
	3. Utils / Componentes / Janela / Abas (Status, Jogador, Executor, Teleport, Música, Proteção, Info)
]]

local RunService = game:GetService("RunService")

-- ========== 1. SERVIDOR ==========
if RunService:IsServer() then

	-- Distribui uma cópia deste script como cliente (cada jogador roda o menu)
	local StarterPlayer = game:GetService("StarterPlayer")
	local function giveClient(parent)
		if parent:FindFirstChild("WarriorClientLocal") then return end
		local c = script:Clone()
		c.Name = "WarriorClientLocal"
		c.RunContext = Enum.RunContext.Client
		c.Parent = parent
	end
	giveClient(StarterPlayer:WaitForChild("StarterPlayerScripts"))
	for _, p in ipairs(game:GetService("Players"):GetPlayers()) do
		local ps = p:FindFirstChild("PlayerScripts")
		if ps then giveClient(ps) end
	end

	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local fn = Instance.new("RemoteFunction")
	fn.Name = "WarriorSomFn"
	fn.Parent = ReplicatedStorage

	local SKIP = { "engine", "motor", "horn", "buzina", "turbo", "tire", "skid" }
	local PREFER = { "radio", "music", "song", "boom", "speaker", "audio" }
	local lastUse = {}

	-- Escolhe o Sound de música dentro de um objeto (ignora motor, buzina etc.)
	local function pickSound(root)
		local best
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("Sound") then
				local n = (d.Name .. " " .. (d.Parent and d.Parent.Name or "")):lower()
				local skip = false
				for _, w in ipairs(SKIP) do if n:find(w, 1, true) then skip = true; break end end
				if not skip then
					for _, w in ipairs(PREFER) do if n:find(w, 1, true) then return d end end
					best = best or d
				end
			end
		end
		return best
	end

	-- Objeto do jogador: Tool equipada ou veículo em que está sentado
	local function findObject(player)
		local char = player.Character
		if not char then return end
		for _, t in ipairs(char:GetChildren()) do
			if t:IsA("Tool") then
				local snd = pickSound(t)
				if snd then return { Name = t.Name, Sound = snd } end
			end
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		local seat = hum and hum.SeatPart
		local model = seat and seat:FindFirstAncestorOfClass("Model")
		local snd = model and pickSound(model)
		if snd then return { Name = model.Name, Sound = snd } end
	end

	-- Retorna (sucesso, mensagem). O menu só mostra "tocando" se sucesso == true.
	fn.OnServerInvoke = function(player, action, id, volume, loop)
		if type(action) ~= "string" then return false, "Pedido inválido." end
		if os.clock() - (lastUse[player] or 0) < 0.15 then return false, "Muitos pedidos seguidos." end
		lastUse[player] = os.clock()

		local obj = findObject(player)
		if not obj then
			warn("[WarriorSom] " .. player.Name .. ": nenhum Sound encontrado na Tool equipada nem no veículo.")
			return false, "Nenhum objeto com som encontrado."
		end
		local sound = obj.Sound

		if type(volume) == "number" then sound.Volume = math.clamp(volume, 0, 10) end
		if type(loop) == "boolean" then sound.Looped = loop end

		if action == "Play" then
			local num = tonumber(id)
			if not num or num < 1 or num > 1e15 then return false, "ID inválido." end
			sound:Stop()
			sound.SoundId = "rbxassetid://" .. math.floor(num)
			sound.TimePosition = 0
			sound:Play()
			local waited = 0
			while not sound.IsLoaded and waited < 6 do waited += task.wait(0.1) end
			if not sound.IsLoaded then
				sound:Stop()
				return false, "Áudio não carregou (ID/permissão)."
			end
			if not sound.IsPlaying then sound:Play() end
			return true, "Tocando em " .. obj.Name .. " (todos ouvem)."
		elseif action == "Pause" then sound:Pause(); return true
		elseif action == "Resume" then sound:Resume(); return true
		elseif action == "Stop" then sound:Stop(); return true
		elseif action == "Config" then return true
		end
		return false, "Ação desconhecida."
	end

	Players.PlayerRemoving:Connect(function(p) lastUse[p] = nil end)

	return -- fim da parte do servidor
end

-- ========== 2. CLIENTE (menu) ==========

-- SERVIÇOS
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local VirtualUser = game:GetService("VirtualUser")
local AssetService = game:GetService("AssetService")
local SoundService = game:GetService("SoundService")

local Player = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local rng = Random.new()

-- 1. CONFIG  (edite aqui)
local Config = {
	Name = "Warrior Client",
	Developer = "Lightbolt_dev",
	Version = "1.3.0",
	UpdateDate = "23/10/2026",
	MenuBlur = true,

	Colors = {
		Bg = Color3.fromRGB(12, 12, 16),
		Panel = Color3.fromRGB(22, 22, 28),
		Row = Color3.fromRGB(28, 28, 36),
		Purple = Color3.fromRGB(150, 70, 255),
		PurpleDark = Color3.fromRGB(88, 36, 160),
		Text = Color3.fromRGB(240, 238, 248),
		SubText = Color3.fromRGB(150, 148, 165),
		Ok = Color3.fromRGB(90, 210, 140),
		Error = Color3.fromRGB(240, 90, 110),
	},

	-- IMAGENS: envie as fotos no Creator Hub (Assets > Images) e cole o ID aqui.
	-- Formato: "rbxassetid://123456789"
	ButtonImage = "", -- foto do samurai (botão flutuante)
	BackgroundImage = "", -- foto das asas (fundo do menu)
	LogoImage = "", -- logo da abertura (opcional)

	-- ÍCONES Lucide (rbxassetid). Vazio = ícone simples de reserva.
	Icons = {
		Status = "", -- LayoutDashboard
		Jogador = "", -- User
		Executor = "", -- Terminal
		Teleport = "", -- MapPin
		Musica = "", -- Music
		Protecao = "", -- Shield
		Info = "", -- Info
	},

	-- TELEPORT: use Pos (Vector3) OU Part (nome de uma Part no workspace)
	Teleports = {
		{ Name = "Spawn", Part = "SpawnLocation" },
		-- { Name = "Praça", Pos = Vector3.new(50, 5, 0) },
	},

	-- Músicas fixas opcionais (aparecem antes de pesquisar e se a pesquisa online falhar)
	-- Exemplo: { Name = "Minha música", Artist = "Artista", Id = 123456789 },
	Catalog = {},

	Changelog = {
		"Música funciona sem script de servidor.",
		"Som só para você ou em Boombox, caixa e veículo.",
		"Pesquisa online e músicas favoritas.",
		"Teleport e visualizar com lista de jogadores.",
		"Correções gerais.",
	},

}
local C = Config.Colors

-- 2. UTILS
local function New(class, props, children)
	local obj = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else obj[k] = v end
	end
	for _, child in ipairs(children or {}) do child.Parent = obj end
	obj.Parent = parent
	return obj
end
local function Corner(r) return New("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function Stroke(color, thick, trans)
	return New("UIStroke", { Color = color, Thickness = thick or 1, Transparency = trans or 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
local function Tween(obj, time, props, style, dir)
	local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end
local function Label(parent, text, size, color, bold, align)
	return New("TextLabel", {
		Parent = parent, BackgroundTransparency = 1, Text = text, TextSize = size or 14,
		TextColor3 = color or C.Text, Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham,
		TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
end
local function Round(n) return math.floor(n + 0.5) end
local function FormatTime(s) s = math.max(0, math.floor(s)); return string.format("%d:%02d", s // 60, s % 60) end

local function MakeDraggable(handle, target)
	local dragging, startPos, origin
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, startPos, origin = true, input.Position, target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startPos
			target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
		end
	end)
end

local function GetHum() local c = Player.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function GetRoot() local c = Player.Character; return c and c:FindFirstChild("HumanoidRootPart") end

-- Chamas roxas que sobem do fundo do painel
local function Flames(parent, n)
	for _ = 1, n do
		local size, x = rng:NextInteger(5, 12), rng:NextNumber(0, 1)
		local p = New("Frame", {
			Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, 1.03, 0),
			Size = UDim2.fromOffset(size, size), Rotation = rng:NextInteger(0, 90), BorderSizePixel = 0, ZIndex = 1,
			BackgroundColor3 = C.Purple:Lerp(Color3.fromRGB(230, 150, 255), rng:NextNumber(0, 0.7)), BackgroundTransparency = 0.35,
		}, { Corner(2) })
		local t = rng:NextNumber(1.6, 2.6)
		Tween(p, t, {
			Position = UDim2.new(x + rng:NextNumber(-0.05, 0.05), 0, rng:NextNumber(0.5, 0.9), 0),
			BackgroundTransparency = 1, Size = UDim2.fromOffset(2, 2), Rotation = p.Rotation + rng:NextInteger(-120, 120),
		}, Enum.EasingStyle.Sine)
		task.delay(t, function() p:Destroy() end)
	end
end

-- GUI RAIZ
local Gui = New("ScreenGui", {
	Name = "WarriorClient", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
	Parent = Player:WaitForChild("PlayerGui"),
})
local Blur = New("BlurEffect", { Size = 0, Parent = Lighting, Name = "WarriorBlur" })
local minimized = false

-- Notificação estilo conquista (topo da tela). kind: "ok" | "err" | "info"
local ToastHolder = New("Frame", {
	Parent = Gui, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.new(0.9, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ZIndex = 200,
}, { New("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
	New("UISizeConstraint", { MaxSize = Vector2.new(330, 9999) }) })

local function Notify(title, text, kind)
	local col = (kind == "err" and C.Error) or (kind == "ok" and C.Ok) or C.Purple
	local scale = New("UIScale", { Scale = 0.85 })
	local toast = New("CanvasGroup", {
		Parent = ToastHolder, Size = UDim2.new(1, 0, 0, 58), GroupTransparency = 1, BackgroundColor3 = C.Panel, ZIndex = 200,
	}, { Corner(12), Stroke(col, 1.5, 0.3), scale,
		New("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = col, BorderSizePixel = 0 }) })
	local t = Label(toast, title, 14, C.Text, true); t.Position = UDim2.fromOffset(18, 10); t.Size = UDim2.new(1, -28, 0, 18)
	local d = Label(toast, text or "", 12, C.SubText); d.Position = UDim2.fromOffset(18, 30); d.Size = UDim2.new(1, -28, 0, 18)
	Tween(toast, 0.3, { GroupTransparency = 0 }); Tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3.2, function()
		Tween(toast, 0.35, { GroupTransparency = 1 }); Tween(scale, 0.35, { Scale = 0.9 })
		task.wait(0.4); toast:Destroy()
	end)
end

-- 3. COMPONENTES
local Components = {}

function Components.Row(parent, title, desc, height)
	desc = nil -- sem textos de descrição
	local row = New("Frame", {
		Parent = parent, Size = UDim2.new(1, 0, 0, height or 50),
		BackgroundColor3 = C.Row, BackgroundTransparency = 0.25,
	}, { Corner(10), Stroke(C.Purple, 1, 0.85) })
	if title then
		local t = Label(row, title, 14, C.Text, true)
		t.Position = UDim2.new(0, 14, 0, desc and 8 or 0)
		t.Size = UDim2.new(0.6, 0, 0, desc and 18 or (height or 50))
	end
	if desc then
		local d = Label(row, desc, 12, C.SubText)
		d.Position = UDim2.new(0, 14, 0, 26); d.Size = UDim2.new(0.6, 0, 0, 16)
	end
	return row
end

function Components.Toggle(parent, title, desc, default, callback)
	local row = Components.Row(parent, title, desc)
	local state = default or false
	local track = New("TextButton", {
		Parent = row, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(44, 22), BackgroundColor3 = C.Panel,
	}, { Corner(11) })
	local knob = New("Frame", {
		Parent = track, Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0), BackgroundColor3 = C.SubText,
	}, { Corner(8) })
	local function render(animate)
		local t = animate and 0.2 or 0
		Tween(track, t, { BackgroundColor3 = state and C.Purple or C.Panel })
		Tween(knob, t, {
			Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = state and Color3.new(1, 1, 1) or C.SubText,
		})
	end
	local function set(v, silent)
		state = v; render(true)
		if not silent and callback then task.spawn(callback, state) end
	end
	track.Activated:Connect(function() set(not state) end)
	render(false)
	if state and callback then task.spawn(callback, true) end
	return row, set
end

function Components.SmallButton(parent, text, w)
	local b = New("TextButton", {
		Parent = parent, Text = text, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false, Size = UDim2.fromOffset(w or 70, 28), BackgroundColor3 = C.Purple,
	}, { Corner(8) })
	b.MouseEnter:Connect(function() Tween(b, 0.15, { BackgroundColor3 = C.PurpleDark }) end)
	b.MouseLeave:Connect(function() Tween(b, 0.15, { BackgroundColor3 = C.Purple }) end)
	return b
end

function Components.Button(parent, title, desc, btnText, callback)
	local row = Components.Row(parent, title, desc)
	local btn = Components.SmallButton(row, btnText or "Usar", 78)
	btn.AnchorPoint = Vector2.new(1, 0.5); btn.Position = UDim2.new(1, -14, 0.5, 0)
	btn.Activated:Connect(function() if callback then callback() end end)
	return row, btn
end

function Components.Slider(parent, title, min, max, default, callback)
	local row = Components.Row(parent, title, nil, 56)
	local value = Label(row, tostring(default), 13, C.Purple, true, Enum.TextXAlignment.Right)
	value.AnchorPoint = Vector2.new(1, 0); value.Position = UDim2.new(1, -14, 0, 8); value.Size = UDim2.fromOffset(60, 18)
	local bar = New("Frame", {
		Parent = row, Position = UDim2.new(0, 14, 1, -16), Size = UDim2.new(1, -28, 0, 6), BackgroundColor3 = C.Panel,
	}, { Corner(3) })
	local fill = New("Frame", { Parent = bar, Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Purple }, { Corner(3) })
	New("Frame", {
		Parent = fill, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.new(1, 1, 1),
	}, { Corner(7) })
	local function set(v, silent)
		v = math.clamp(v, min, max)
		Tween(fill, 0.08, { Size = UDim2.fromScale((v - min) / (max - min), 1) })
		value.Text = tostring(Round(v))
		if not silent and callback then callback(v) end
	end
	local dragging = false
	local function fromInput(input)
		set(min + (max - min) * math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1))
	end
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = true; fromInput(i) end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then fromInput(i) end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end)
	set(default, true)
	return row, set
end

local function CardBase(parent, title, desc)
	local card = New("TextButton", {
		Parent = parent, Text = "", AutoButtonColor = false, BackgroundColor3 = C.Row, BackgroundTransparency = 0.25,
	}, { Corner(12) })
	local stroke = Stroke(C.Purple, 1, 0.85); stroke.Parent = card
	local t = Label(card, title, 14, C.Text, true); t.Position = UDim2.new(0, 12, 0, 12); t.Size = UDim2.new(1, -24, 0, 18)
	local d = Label(card, desc, 12, C.SubText); d.Position = UDim2.new(0, 12, 0, 32); d.Size = UDim2.new(1, -24, 0, 30)
	d.TextWrapped = true; d.TextYAlignment = Enum.TextYAlignment.Top; d.TextTruncate = Enum.TextTruncate.None
	return card, stroke
end

-- Cartão liga/desliga
function Components.CardToggle(parent, title, desc, callback)
	local state = false
	local card, stroke = CardBase(parent, title, desc)
	card.Activated:Connect(function()
		state = not state
		Tween(card, 0.2, { BackgroundColor3 = state and C.PurpleDark or C.Row })
		Tween(stroke, 0.2, { Transparency = state and 0.1 or 0.85 })
		task.spawn(callback, state)
	end)
	return card
end

-- Cartão de ação única (pisca ao clicar)
function Components.CardAction(parent, title, desc, callback)
	local card, stroke = CardBase(parent, title, desc)
	card.Activated:Connect(function()
		card.BackgroundColor3 = C.PurpleDark; stroke.Transparency = 0.1
		Tween(card, 0.35, { BackgroundColor3 = C.Row }); Tween(stroke, 0.35, { Transparency = 0.85 })
		task.spawn(callback)
	end)
	return card
end

-- ABERTURA
local function PlayIntro()
	local overlay = New("Frame", {
		Parent = Gui, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 50,
	})
	Tween(overlay, 0.6, { BackgroundTransparency = 0.35 })
	Tween(Blur, 0.6, { Size = 14 })

	local logo = New("Frame", {
		Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(0, 0), BackgroundColor3 = C.Panel, ZIndex = 52,
	}, { Corner(22), Stroke(C.Purple, 2, 0.1), New("UIGradient", { Color = ColorSequence.new(C.PurpleDark, C.Bg), Rotation = 45 }) })
	if Config.LogoImage ~= "" then
		New("ImageLabel", { Parent = logo, Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.15), BackgroundTransparency = 1, Image = Config.LogoImage, ZIndex = 53 })
	else
		local w = Label(logo, "W", 56, C.Purple, true, Enum.TextXAlignment.Center)
		w.Size = UDim2.fromScale(1, 1); w.ZIndex = 53; w.Font = Enum.Font.GothamBlack
	end
	Tween(logo, 0.7, { Size = UDim2.fromOffset(96, 96) }, Enum.EasingStyle.Back)

	local welcome = Label(overlay, "Bem-vindo ao Warrior Client", 22, C.Text, true, Enum.TextXAlignment.Center)
	welcome.AnchorPoint = Vector2.new(0.5, 0)
	welcome.Position = UDim2.fromScale(0.5, 0.45) + UDim2.fromOffset(0, 70)
	welcome.Size = UDim2.new(1, 0, 0, 30); welcome.ZIndex = 52; welcome.TextTransparency = 1
	Tween(welcome, 0.8, { TextTransparency = 0 })

	-- Chamas roxas subindo + fogos de artifício
	local running = true
	task.spawn(function()
		local tick = 0
		while running do
			for _ = 1, 3 do
				local s = rng:NextInteger(6, 16)
				local x = rng:NextNumber(0, 1)
				local p = New("Frame", {
					Parent = overlay, Size = UDim2.fromOffset(s, s), AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(x, 0, 1.02, 0), Rotation = rng:NextInteger(0, 90), BorderSizePixel = 0,
					BackgroundColor3 = C.Purple:Lerp(Color3.fromRGB(230, 150, 255), rng:NextNumber(0, 0.7)),
					BackgroundTransparency = 0.2, ZIndex = 51,
				}, { Corner(3) })
				local t = rng:NextNumber(1.4, 2.4)
				Tween(p, t, {
					Position = UDim2.new(x + rng:NextNumber(-0.06, 0.06), 0, rng:NextNumber(0.1, 0.6), 0),
					BackgroundTransparency = 1, Rotation = p.Rotation + rng:NextInteger(-120, 120), Size = UDim2.fromOffset(2, 2),
				}, Enum.EasingStyle.Sine)
				task.delay(t, function() p:Destroy() end)
			end
			tick += 1
			task.wait(0.06)
		end
	end)

	task.wait(3)
	running = false
	for _, d in ipairs(overlay:GetDescendants()) do
		if d:IsA("TextLabel") then Tween(d, 0.6, { TextTransparency = 1 }) end
		if d:IsA("Frame") then Tween(d, 0.6, { BackgroundTransparency = 1 }) end
	end
	Tween(overlay, 0.6, { BackgroundTransparency = 1 })
	Tween(logo, 0.6, { Size = UDim2.fromOffset(0, 0) })
	task.wait(0.65)
	overlay:Destroy()
end

-- 4. JANELA PRINCIPAL
local Main = New("Frame", {
	Parent = Gui, Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.92, 0.8), BackgroundColor3 = C.Bg, BackgroundTransparency = 0.12,
	ClipsDescendants = true, Visible = false,
}, {
	Corner(16), Stroke(C.Purple, 1.5, 0.4),
	New("UISizeConstraint", { MaxSize = Vector2.new(640, 390), MinSize = Vector2.new(300, 240) }),
	New("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(26, 14, 44), C.Bg), Rotation = 90 }),
})
local FullSize = Main.Size

-- Camada 1: imagem de fundo (asas). Camada 2: fogos de artifício. Ficam atrás de tudo.
if Config.BackgroundImage ~= "" then
	New("ImageLabel", {
		Parent = Main, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Config.BackgroundImage,
		ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.5,
	}, { Corner(16) })
end
-- Detalhes roxos do painel: brilho no fundo e linha luminosa no topo
New("Frame", { Parent = Main, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 90),
	BackgroundColor3 = C.Purple, BorderSizePixel = 0 },
	{ New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.72) }) }) })
New("Frame", { Parent = Main, Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = C.Purple, BorderSizePixel = 0 },
	{ New("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }) })
local FxLayer = New("Frame", { Parent = Main, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true })
task.spawn(function()
	while Gui.Parent do
		if Main.Visible and not minimized then Flames(FxLayer, 2) end
		task.wait(0.15)
	end
end)

-- Barra superior
local TopBar = New("Frame", { Parent = Main, Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1 })
local Title = Label(TopBar, "WARRIOR CLIENT", 15, C.Text, true)
Title.Position = UDim2.new(0, 16, 0, 0); Title.Size = UDim2.new(0, 140, 1, 0); Title.Font = Enum.Font.GothamBlack
local Ver = Label(TopBar, "v" .. Config.Version, 12, C.Purple, true)
Ver.Position = UDim2.new(0, 158, 0, 0); Ver.Size = UDim2.new(0, 60, 1, 0)
MakeDraggable(TopBar, Main)

local function WindowButton(text, xOffset, color)
	local b = New("TextButton", {
		Parent = TopBar, Text = text, Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = C.Text,
		AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOffset, 0.5, 0),
		Size = UDim2.fromOffset(28, 28), BackgroundColor3 = C.Row,
	}, { Corner(8) })
	b.MouseEnter:Connect(function() Tween(b, 0.15, { BackgroundColor3 = color }) end)
	b.MouseLeave:Connect(function() Tween(b, 0.15, { BackgroundColor3 = C.Row }) end)
	return b
end
local CloseBtn = WindowButton("×", -12, Color3.fromRGB(200, 50, 70))
local MinBtn = WindowButton("–", -46, C.PurpleDark)

-- Sidebar
local Sidebar = New("ScrollingFrame", {
	Parent = Main, Position = UDim2.new(0, 10, 0, 50), Size = UDim2.new(0, 150, 1, -60),
	BackgroundColor3 = C.Panel, BackgroundTransparency = 0.3, BorderSizePixel = 0,
	ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, { Corner(12) })
New("UIListLayout", { Parent = Sidebar, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
New("UIPadding", { Parent = Sidebar, PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) })
-- Barra roxa da aba ativa (fica no Main, fora do UIListLayout da sidebar)
local Indicator = New("Frame", {
	Parent = Main, Size = UDim2.fromOffset(3, 24), BackgroundColor3 = C.Purple, ZIndex = 5, Position = UDim2.fromOffset(12, 62),
}, { Corner(2) })

local Content = New("Frame", { Parent = Main, Position = UDim2.new(0, 170, 0, 50), Size = UDim2.new(1, -180, 1, -60), BackgroundTransparency = 1 })

-- Ícone vetorial (Lucide via asset ID), cor animável
local function MakeIcon(parent, assetId)
	local holder = New("Frame", { Parent = parent, Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1 })
	local img, fallback
	if assetId ~= "" then
		img = New("ImageLabel", { Parent = holder, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = assetId, ImageColor3 = C.SubText })
	else
		fallback = New("Frame", { Parent = holder, Size = UDim2.fromScale(0.7, 0.7), Position = UDim2.fromScale(0.15, 0.15), BackgroundTransparency = 1 },
			{ New("UICorner", { CornerRadius = UDim.new(0.3, 0) }) })
		Stroke(C.SubText, 2, 0).Parent = fallback
	end
	return holder, function(col)
		if img then Tween(img, 0.2, { ImageColor3 = col }) end
		if fallback then Tween(fallback:FindFirstChildOfClass("UIStroke"), 0.2, { Color = col }) end
	end
end

local Tabs, ActiveTab = {}, nil
local function CreateTab(name, iconId, order)
	local btn = New("TextButton", {
		Parent = Sidebar, Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = C.Purple, BackgroundTransparency = 1, LayoutOrder = order,
	}, { Corner(8) })
	local icon, setIconColor = MakeIcon(btn, iconId)
	icon.AnchorPoint = Vector2.new(0, 0.5); icon.Position = UDim2.new(0, 12, 0.5, 0)
	local txt = Label(btn, name, 14, C.SubText, true)
	txt.Position = UDim2.new(0, 42, 0, 0); txt.Size = UDim2.new(1, -46, 1, 0)

	local page = New("CanvasGroup", {
		Parent = Content, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		GroupTransparency = 1, Visible = false, Position = UDim2.fromOffset(20, 0),
	})
	local scroll = New("ScrollingFrame", {
		Parent = page, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.Purple, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, { New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }),
		New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local tab = { Button = btn, Text = txt, Page = page, Scroll = scroll, SetIcon = setIconColor }
	Tabs[name] = tab
	btn.MouseEnter:Connect(function() if ActiveTab ~= tab then Tween(btn, 0.15, { BackgroundTransparency = 0.9 }) end end)
	btn.MouseLeave:Connect(function() if ActiveTab ~= tab then Tween(btn, 0.15, { BackgroundTransparency = 1 }) end end)
	btn.Activated:Connect(function() tab.Select() end)

	function tab.Select(instant)
		if ActiveTab == tab then return end
		local old = ActiveTab
		ActiveTab = tab
		if old then
			Tween(old.Text, 0.2, { TextColor3 = C.SubText }); old.SetIcon(C.SubText)
			Tween(old.Button, 0.2, { BackgroundTransparency = 1 })
			Tween(old.Page, 0.2, { GroupTransparency = 1, Position = UDim2.fromOffset(-20, 0) })
			task.delay(0.2, function() if ActiveTab ~= old then old.Page.Visible = false end end)
		end
		Tween(txt, 0.2, { TextColor3 = C.Purple }); setIconColor(C.Purple)
		Tween(btn, 0.2, { BackgroundTransparency = 0.88 })
		page.Position = UDim2.fromOffset(20, 0); page.Visible = true
		Tween(page, 0.3, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
		-- barra lateral roxa desliza até a aba ativa
		local y = btn.AbsolutePosition.Y - Main.AbsolutePosition.Y + (btn.AbsoluteSize.Y - 24) / 2
		Tween(Indicator, instant and 0 or 0.3, { Position = UDim2.fromOffset(12, y) })
	end
	return tab
end

local function SectionTitle(tab, text)
	local l = Label(tab.Scroll, text:upper(), 12, C.Purple, true)
	l.Size = UDim2.new(1, 0, 0, 20)
	return l
end

-- 5. ABAS
local TabStatus = CreateTab("Status", Config.Icons.Status, 1)
local TabPlayer = CreateTab("Jogador", Config.Icons.Jogador, 2)
local TabExecutor = CreateTab("Executor", Config.Icons.Executor, 3)
local TabTeleport = CreateTab("Teleport", Config.Icons.Teleport, 4)
local TabMusic = CreateTab("Música", Config.Icons.Musica, 5)
local TabProt = CreateTab("Proteção", Config.Icons.Protecao, 6)
local TabInfo = CreateTab("Info", Config.Icons.Info, 7)

-- ---------- STATUS ----------
do
	local s = TabStatus.Scroll
	local head = New("Frame", { Parent = s, Size = UDim2.new(1, 0, 0, 150), BackgroundTransparency = 1, LayoutOrder = 1 })
	local avatar = New("ImageLabel", {
		Parent = head, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.fromOffset(84, 84), BackgroundColor3 = C.Panel,
	}, { Corner(42), Stroke(C.Purple, 2, 0.2) })
	task.spawn(function()
		local ok, img = pcall(Players.GetUserThumbnailAsync, Players, Player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		if ok then avatar.Image = img end
	end)
	local dn = Label(head, Player.DisplayName, 18, C.Text, true, Enum.TextXAlignment.Center)
	dn.Position = UDim2.new(0, 0, 0, 94); dn.Size = UDim2.new(1, 0, 0, 24)
	local un = Label(head, "@" .. Player.Name, 13, C.SubText, false, Enum.TextXAlignment.Center)
	un.Position = UDim2.new(0, 0, 0, 119); un.Size = UDim2.new(1, 0, 0, 20)

	local function InfoRow(title, order)
		local row = Components.Row(s, title, nil, 44); row.LayoutOrder = order
		local v = Label(row, "", 13, C.Purple, true, Enum.TextXAlignment.Right)
		v.AnchorPoint = Vector2.new(1, 0); v.Position = UDim2.new(1, -14, 0, 0); v.Size = UDim2.new(0.55, 0, 1, 0)
		return v
	end
	local jobV, playersV, timeV = InfoRow("ID do servidor", 2), InfoRow("Jogadores", 3), InfoRow("Horário atual", 4)
	jobV.Text = (game.JobId ~= "" and game.JobId:sub(1, 13) .. "…") or "Studio"
	task.spawn(function()
		while Gui.Parent do
			if ActiveTab == TabStatus then
				playersV.Text = #Players:GetPlayers() .. " / " .. Players.MaxPlayers
				timeV.Text = os.date("%H:%M:%S")
			end
			task.wait(1)
		end
	end)
end

-- ---------- JOGADOR ----------
local PlayerState = { WalkSpeed = 16, JumpPower = 50, InfJump = false }
do
	local s = TabPlayer.Scroll
	SectionTitle(TabPlayer, "Movimento")
	Components.Slider(s, "Velocidade", 16, 120, 16, function(v)
		PlayerState.WalkSpeed = v
		local h = GetHum(); if h then h.WalkSpeed = v end
	end)
	Components.Slider(s, "Força do pulo", 50, 200, 50, function(v)
		PlayerState.JumpPower = v
		local h = GetHum(); if h then h.UseJumpPower = true; h.JumpPower = v end
	end)
	Components.Toggle(s, "Pulo infinito", "Pule quantas vezes quiser no ar", false, function(on) PlayerState.InfJump = on end)
	SectionTitle(TabPlayer, "Câmera e mundo")
	Components.Slider(s, "Campo de visão (FOV)", 50, 120, 70, function(v) Camera.FieldOfView = v end)
	Components.Slider(s, "Gravidade", 40, 196, math.floor(workspace.Gravity), function(v) workspace.Gravity = v end)
	SectionTitle(TabPlayer, "Personagem")
	Components.Button(s, "Resetar personagem", "Volta ao ponto de nascimento", "Resetar", function()
		local h = GetHum(); if h then h.Health = 0 end
	end)
	UserInputService.JumpRequest:Connect(function()
		if PlayerState.InfJump then local h = GetHum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
	end)
	Player.CharacterAdded:Connect(function(char)
		local h = char:WaitForChild("Humanoid")
		h.WalkSpeed = PlayerState.WalkSpeed; h.UseJumpPower = true; h.JumpPower = PlayerState.JumpPower
	end)
end

-- ---------- EXECUTOR ----------
-- Console de comandos. Os mesmos comandos funcionam digitando no chat; os logs aparecem aqui.
local Executor = {}
do
	local page = TabExecutor.Page
	TabExecutor.Scroll.Visible = false
	local KIND = { info = C.Text, ok = C.Ok, err = C.Error, chat = C.Purple }

	-- Logs
	local logs = New("ScrollingFrame", {
		Parent = page, Size = UDim2.new(1, 0, 1, -118), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.35, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.Purple, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, { Corner(10), Stroke(C.Purple, 1, 0.8), New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
		New("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8) }) })
	local lines, order = {}, 0
	function Executor.Log(text, kind)
		order += 1
		local l = New("TextLabel", {
			Parent = logs, LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true, Font = Enum.Font.Code, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = KIND[kind or "info"] or C.Text, Text = ("[%s] %s"):format(os.date("%H:%M:%S"), text),
		})
		table.insert(lines, l)
		if #lines > 100 then table.remove(lines, 1):Destroy() end
		task.defer(function() logs.CanvasPosition = Vector2.new(0, 1e6) end)
	end
	function Executor.Clear() for _, l in ipairs(lines) do l:Destroy() end; table.clear(lines) end

	-- Barra de comando
	local inputRow = New("Frame", {
		Parent = page, Position = UDim2.new(0, 0, 1, -110), Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.Row, BackgroundTransparency = 0.25,
	}, { Corner(10), Stroke(C.Purple, 1, 0.6) })
	local box = New("TextBox", {
		Parent = inputRow, BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -90, 1, 0), Text = "",
		PlaceholderText = "/comando", PlaceholderColor3 = C.SubText, TextColor3 = C.Text, Font = Enum.Font.Code, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
	})
	local send = Components.SmallButton(inputRow, "Enviar", 64)
	send.AnchorPoint = Vector2.new(1, 0.5); send.Position = UDim2.new(1, -8, 0.5, 0)

	-- Comandos (adicione novos aqui). run(args) retorna: sucesso, mensagem
	local function findPlayer(q)
		q = (q or ""):lower()
		if q == "" then return end
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Name:lower():sub(1, #q) == q or p.DisplayName:lower():sub(1, #q) == q then return p end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true) then return p end
		end
	end
	local function number(a, min, max)
		local n = tonumber(a)
		if n and n >= min and n <= max then return n end
	end
	local Commands = {
		{ name = "view", usage = "/view nick", run = function(a)
			local t = findPlayer(a[1]); if not t then return false, "Jogador não encontrado." end
			local h = t.Character and t.Character:FindFirstChildOfClass("Humanoid")
			if not h then return false, "Personagem indisponível." end
			Camera.CameraSubject = h; return true, "Vendo " .. t.Name
		end },
		{ name = "unview", usage = "/unview", run = function()
			local h = GetHum(); if not h then return false, "Sem personagem." end
			Camera.CameraSubject = h; return true, "Câmera restaurada."
		end },
		{ name = "goto", usage = "/goto nick", run = function(a)
			local t = findPlayer(a[1]); if not t then return false, "Jogador não encontrado." end
			local tr, r = t.Character and t.Character:FindFirstChild("HumanoidRootPart"), GetRoot()
			if not (tr and r) then return false, "Personagem indisponível." end
			r.CFrame = tr.CFrame + Vector3.new(0, 3, 0); return true, "Teleportado até " .. t.Name
		end },
		{ name = "speed", usage = "/speed valor", run = function(a)
			local n = number(a[1], 0, 500); if not n then return false, "Valor inválido (0 a 500)." end
			PlayerState.WalkSpeed = n; local h = GetHum(); if h then h.WalkSpeed = n end
			return true, "Velocidade: " .. n
		end },
		{ name = "jump", usage = "/jump valor", run = function(a)
			local n = number(a[1], 0, 500); if not n then return false, "Valor inválido (0 a 500)." end
			PlayerState.JumpPower = n; local h = GetHum(); if h then h.UseJumpPower = true; h.JumpPower = n end
			return true, "Pulo: " .. n
		end },
		{ name = "fov", usage = "/fov valor", run = function(a)
			local n = number(a[1], 1, 120); if not n then return false, "Valor inválido (1 a 120)." end
			Camera.FieldOfView = n; return true, "FOV: " .. n
		end },
		{ name = "reset", usage = "/reset", run = function()
			local h = GetHum(); if not h then return false, "Sem personagem." end
			h.Health = 0; return true, "Personagem resetado."
		end },
		{ name = "clear", usage = "/clear", run = function() Executor.Clear(); return true end },
	}
	local byName = {}
	for _, c in ipairs(Commands) do byName[c.name] = c end

	function Executor.Run(text, source)
		local t = text:match("^%s*(.-)%s*$")
		if t == "" then return end
		if t:sub(1, 1) ~= "/" then t = "/" .. t end
		local args = t:sub(2):split(" ")
		local cmd = table.remove(args, 1):lower()
		local def = byName[cmd]
		if cmd ~= "clear" then Executor.Log((source == "chat" and "chat > " or "> ") .. t, source == "chat" and "chat" or "info") end
		if not def then
			Executor.Log("Comando desconhecido: " .. cmd, "err"); Notify("Erro", "Comando desconhecido: " .. cmd, "err"); return
		end
		local ok, success, msg = pcall(def.run, args)
		if not ok then success, msg = false, "Erro interno ao executar." end
		if msg then Executor.Log(msg, success and "ok" or "err") end
		if not success then Notify("Erro", msg or "Falha ao executar.", "err") end
	end

	-- Sugestões (filtram enquanto você digita; toque para preencher)
	local sug = New("ScrollingFrame", {
		Parent = page, Position = UDim2.new(0, 0, 1, -64), Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 2, ScrollBarImageColor3 = C.Purple, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, { New("UIListLayout", { Padding = UDim.new(0, 2) }) })
	local function refreshSuggestions()
		for _, c in ipairs(sug:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		local first = box.Text:match("^/?(%S*)"):lower()
		for _, c in ipairs(Commands) do
			if first == "" or c.name:sub(1, #first) == first then
				local b = New("TextButton", {
					Parent = sug, Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = c.usage, Font = Enum.Font.Code, TextSize = 13,
					TextColor3 = C.Purple, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
				}, { New("UIPadding", { PaddingLeft = UDim.new(0, 6) }) })
				b.Activated:Connect(function() box.Text = "/" .. c.name .. " "; box:CaptureFocus() end)
			end
		end
	end
	box:GetPropertyChangedSignal("Text"):Connect(refreshSuggestions)
	refreshSuggestions()

	local function submit() Executor.Run(box.Text, "exec"); box.Text = "" end
	box.FocusLost:Connect(function(enter) if enter then submit() end end)
	send.Activated:Connect(submit)

	-- Chat: os mesmos comandos digitados no chat caem aqui
	local TextChatService = game:GetService("TextChatService")
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		for _, c in ipairs(Commands) do
			local cmd = Instance.new("TextChatCommand")
			cmd.Name = "Warrior_" .. c.name; cmd.PrimaryAlias = "/" .. c.name
			cmd.Triggered:Connect(function(_, text) Executor.Run(text, "chat") end)
			cmd.Parent = TextChatService
		end
	else
		Player.Chatted:Connect(function(msg)
			if msg:sub(1, 1) == "/" and byName[msg:sub(2):split(" ")[1]:lower()] then Executor.Run(msg, "chat") end
		end)
	end
	Executor.Log("Warrior Client pronto.", "ok")
end

-- ---------- TELEPORT ----------
-- Escolha um jogador na lista (mostra 5 por vez, role para ver mais) e use Teleportar ou Visualizar.
do
	local s = TabTeleport.Scroll
	local VISIBLE_ROWS = 5
	local selected -- jogador escolhido

	local function tpTo(cf)
		local r = GetRoot()
		if r then r.CFrame = cf + Vector3.new(0, 3, 0) end
	end

	-- Locais fixos
	SectionTitle(TabTeleport, "Locais")
	local places = New("Frame", { Parent = s, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 },
		{ New("UIListLayout", { Padding = UDim.new(0, 6) }) })
	local function addPlace(name, getCF)
		Components.Button(places, name, nil, "Ir", function()
			local cf = getCF()
			if cf then tpTo(cf) else Notify("Erro", "Local não encontrado.", "err") end
		end)
	end
	for _, tp in ipairs(Config.Teleports) do
		addPlace(tp.Name, function()
			if tp.Pos then return CFrame.new(tp.Pos) end
			local part = workspace:FindFirstChild(tp.Part, true)
			return part and part:IsA("BasePart") and part.CFrame or nil
		end)
	end
	Components.Button(s, "Salvar minha posição", nil, "Salvar", function()
		local r = GetRoot(); if not r then return end
		local cf = r.CFrame
		addPlace("Meu ponto " .. #places:GetChildren(), function() return cf end)
		Notify("Teleport", "Posição salva.", "ok")
	end)

	-- Lista de jogadores (5 linhas visíveis)
	SectionTitle(TabTeleport, "Jogadores")
	local ROW_H = 36
	local list = New("ScrollingFrame", {
		Parent = s, Size = UDim2.new(1, 0, 0, VISIBLE_ROWS * (ROW_H + 4) + 8), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.4,
		BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.Purple, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, { Corner(10), Stroke(C.Purple, 1, 0.8), New("UIListLayout", { Padding = UDim.new(0, 4) }),
		New("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }) })

	local function refresh()
		for _, c in ipairs(list:GetChildren()) do if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end end
		local count = 0
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= Player then
				count += 1
				local b = New("TextButton", {
					Parent = list, Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, ROW_H),
					BackgroundColor3 = (selected == p) and C.PurpleDark or C.Row, BackgroundTransparency = 0.2,
				}, { Corner(8) })
				local n = Label(b, p.DisplayName .. "  @" .. p.Name, 13, C.Text, true)
				n.Position = UDim2.fromOffset(12, 0); n.Size = UDim2.new(1, -24, 1, 0)
				b.Activated:Connect(function()
					selected = p
					for _, o in ipairs(list:GetChildren()) do if o:IsA("TextButton") then Tween(o, 0.15, { BackgroundColor3 = C.Row }) end end
					Tween(b, 0.15, { BackgroundColor3 = C.PurpleDark })
				end)
			end
		end
		if count == 0 then
			local l = Label(list, "Nenhum outro jogador", 12, C.SubText, false, Enum.TextXAlignment.Center); l.Size = UDim2.new(1, 0, 0, 30)
		end
	end
	refresh()
	Players.PlayerAdded:Connect(refresh)
	Players.PlayerRemoving:Connect(function(p)
		if selected == p then selected = nil end
		task.defer(refresh)
	end)

	-- Botões de ação
	local actions = Components.Row(s, nil, nil, 48)
	local bTp = Components.SmallButton(actions, "Teleportar", 110)
	bTp.AnchorPoint = Vector2.new(0, 0.5); bTp.Position = UDim2.new(0, 10, 0.5, 0)
	local bView = Components.SmallButton(actions, "Visualizar", 110)
	bView.AnchorPoint = Vector2.new(0, 0.5); bView.Position = UDim2.new(0, 128, 0.5, 0)

	local function viewing() local h = selected and selected.Character and selected.Character:FindFirstChildOfClass("Humanoid"); return h and Camera.CameraSubject == h end
	bTp.Activated:Connect(function()
		if not selected then Notify("Erro", "Selecione um jogador.", "err") return end
		local tr = selected.Character and selected.Character:FindFirstChild("HumanoidRootPart")
		if not tr then Notify("Erro", "Personagem indisponível.", "err") return end
		tpTo(tr.CFrame)
	end)
	bView.Activated:Connect(function()
		if viewing() then
			local h = GetHum(); if h then Camera.CameraSubject = h end
			bView.Text = "Visualizar"; return
		end
		if not selected then Notify("Erro", "Selecione um jogador.", "err") return end
		local h = selected.Character and selected.Character:FindFirstChildOfClass("Humanoid")
		if not h then Notify("Erro", "Personagem indisponível.", "err") return end
		Camera.CameraSubject = h
		bView.Text = "Parar de ver"
	end)
end

-- ---------- MÚSICA ----------
-- 100% cliente (não precisa de script de servidor).
--  Destino "Só eu": toca um Sound local (só você ouve).
--  Destino "Objeto": usa o Sound da Boombox equipada ou do veículo/caixa em que você está.
do
	local s = TabMusic.Scroll
	local M = { Volume = 5, Loop = false, Target = "me", Mode = 1, Selected = nil, Active = nil, Remote = nil, Busy = false, Favorites = {}, Version = 0 }
	local localSound = New("Sound", { Name = "WarriorLocal", Parent = SoundService, Volume = 5 })

	-- Se o script de servidor "WarriorSom" estiver instalado, é ele que troca o som do objeto para TODOS
	local soundFn
	task.spawn(function() soundFn = ReplicatedStorage:WaitForChild("WarriorSomFn", 10) end)
	local function callServer(...)
		if not soundFn then return false end
		return pcall(soundFn.InvokeServer, soundFn, ...)
	end
	local cfgToken = 0
	local function pushConfig() -- envia volume/loop ao servidor (com pequena espera para não spammar)
		if not M.Server then return end
		cfgToken += 1
		local t = cfgToken
		task.delay(0.3, function() if t == cfgToken then callServer("Config", nil, M.Volume, M.Loop) end end)
	end

	-- ===== Detecção de objetos com som =====
	local SKIP = { "engine", "motor", "horn", "buzina", "turbo", "tire", "skid" }
	local PREFER = { "radio", "music", "song", "boom", "speaker", "audio" }
	local function pickSound(root)
		local best
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("Sound") and d ~= localSound then
				local n = (d.Name .. " " .. (d.Parent and d.Parent.Name or "")):lower()
				local skip = false
				for _, w in ipairs(SKIP) do if n:find(w, 1, true) then skip = true; break end end
				if not skip then
					for _, w in ipairs(PREFER) do if n:find(w, 1, true) then return d end end
					best = best or d
				end
			end
		end
		return best
	end
	-- Retorna { Name, Kind, Sound, Remote? } da Boombox equipada ou do veículo em que você está
	local function findObject()
		local char = Player.Character
		if char then
			for _, t in ipairs(char:GetChildren()) do
				if t:IsA("Tool") then
					local snd = pickSound(t)
					if snd then
						local r = t:FindFirstChild("Remote")
						return { Name = t.Name, Kind = "Boombox", Sound = snd, Remote = (r and r:IsA("RemoteEvent")) and r or nil }
					end
				end
			end
		end
		local h = GetHum()
		local seat = h and h.SeatPart
		local model = seat and seat:FindFirstAncestorOfClass("Model")
		local snd = model and pickSound(model)
		if snd then return { Name = model.Name, Kind = "Veículo", Sound = snd } end
	end

	-- ===== Player (card) =====
	local card = New("Frame", { Parent = s, Size = UDim2.new(1, 0, 0, 172), BackgroundColor3 = C.Row, BackgroundTransparency = 0.2, LayoutOrder = 1 },
		{ Corner(14), Stroke(C.Purple, 1.5, 0.4) })
	local art = New("Frame", { Parent = card, Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(72, 72), BackgroundColor3 = C.PurpleDark, ClipsDescendants = true },
		{ Corner(12), New("UIGradient", { Color = ColorSequence.new(C.Purple, C.Bg), Rotation = 45 }) })
	local bars = {}
	for i = 1, 4 do
		bars[i] = New("Frame", {
			Parent = art, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10 + (i - 1) * 14, 1, -10), Size = UDim2.fromOffset(8, 6),
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, BorderSizePixel = 0,
		}, { Corner(3) })
	end
	local npTitle = Label(card, "Nada tocando", 15, C.Text, true); npTitle.Position = UDim2.fromOffset(100, 22); npTitle.Size = UDim2.new(1, -114, 0, 22)
	local npArtist = Label(card, "—", 12, C.SubText); npArtist.Position = UDim2.fromOffset(100, 46); npArtist.Size = UDim2.new(1, -114, 0, 18)
	local barBg = New("Frame", { Parent = card, Position = UDim2.new(0, 14, 0, 98), Size = UDim2.new(1, -28, 0, 5), BackgroundColor3 = C.Panel }, { Corner(3) })
	local barFill = New("Frame", { Parent = barBg, Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.Purple }, { Corner(3) })
	local tCur = Label(card, "0:00", 11, C.SubText); tCur.Position = UDim2.fromOffset(14, 106); tCur.Size = UDim2.fromOffset(60, 16)
	local tEnd = Label(card, "0:00", 11, C.SubText, false, Enum.TextXAlignment.Right)
	tEnd.AnchorPoint = Vector2.new(1, 0); tEnd.Position = UDim2.new(1, -14, 0, 106); tEnd.Size = UDim2.fromOffset(60, 16)

	-- ===== Reprodução =====
	local function stopActive(skipServer)
		if M.Active then
			if M.Server and not skipServer then callServer("Stop") end
			if M.Remote then pcall(M.Remote.FireServer, M.Remote, "StopSong") end
			M.Active:Stop()
		end
		M.Active, M.Remote, M.Server = nil, nil, nil
	end
	-- Toca e espera carregar (confirma de verdade se o áudio funcionou)
	local function loadWait(sound, id)
		sound.Volume, sound.Looped = M.Volume, M.Loop
		sound.SoundId = "rbxassetid://" .. id
		sound:Play()
		local w = 0
		while not sound.IsLoaded and w < 6 do w += task.wait(0.1) end
		return sound.IsLoaded
	end
	local function playInner(id) -- retorna sucesso, mensagem
		stopActive(M.Target == "object")
		if M.Target == "me" then
			if loadWait(localSound, id) then M.Active = localSound; return true, "Tocando só para você." end
			localSound:Stop(); return false, "Áudio não carregou (ID/permissão)."
		end
		local obj = findObject()
		if not obj then return false, "Nenhum objeto com som encontrado." end
		if soundFn then -- servidor muda o som do objeto: todos (na área do objeto) ouvem
			local ok, success, msg = callServer("Play", id, M.Volume, M.Loop)
			if ok and success then M.Active, M.Server = obj.Sound, true; return true, msg end
			if ok then return false, msg end -- o servidor recusou e explicou o motivo
		end
		if obj.Remote then -- Boombox clássica: pede para o objeto tocar (todos ouvem)
			obj.Remote:FireServer("PlaySong", id)
			local w, want = 0, tostring(id)
			while w < 5 and not (obj.Sound.IsPlaying and tostring(obj.Sound.SoundId):find(want, 1, true)) do w += task.wait(0.1) end
			if obj.Sound.IsPlaying and tostring(obj.Sound.SoundId):find(want, 1, true) then
				M.Active, M.Remote = obj.Sound, obj.Remote
				return true, "Tocando em " .. obj.Name .. " (todos ouvem)."
			end
		end
		if loadWait(obj.Sound, id) then
			M.Active = obj.Sound
			return true, "Tocando em " .. obj.Name .. " (só você ouve)."
		end
		obj.Sound:Stop()
		return false, "Áudio não carregou (ID/permissão)."
	end
	local function play(id, name, artist)
		if M.Busy then return end
		if not id or id <= 0 then Notify("Erro", "Escolha uma música ou digite um ID.", "err") return end
		M.Busy = true
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, Enum.InfoType.Asset)
		if ok and info then
			if info.AssetTypeId ~= 3 then M.Busy = false; Notify("Erro", "Esse ID não é um áudio.", "err") return end
			name = name or info.Name
			artist = artist or (info.Creator and info.Creator.Name)
		end
		local success, msg = playInner(id)
		M.Busy = false
		Notify(success and "Música" or "Erro", msg, success and "ok" or "err")
		if success then npTitle.Text = name or ("Áudio " .. id); npArtist.Text = artist or "—" end
	end

	-- ===== Controles =====
	local function ctrlBtn(text, x)
		local b = Components.SmallButton(card, text, 58)
		b.AnchorPoint = Vector2.new(0, 0); b.Position = UDim2.fromOffset(x, 132); return b
	end
	local bPlay, bPause, bStop = ctrlBtn("Play", 14), ctrlBtn("Pause", 78), ctrlBtn("Stop", 142)
	local bLoop = New("TextButton", {
		Parent = card, Text = "Loop", Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.SubText, AutoButtonColor = false,
		Position = UDim2.fromOffset(206, 132), Size = UDim2.fromOffset(58, 28), BackgroundColor3 = C.Panel,
	}, { Corner(8), Stroke(C.Purple, 1, 0.6) })
	bLoop.Activated:Connect(function()
		M.Loop = not M.Loop
		if M.Active then M.Active.Looped = M.Loop end
		pushConfig()
		Tween(bLoop, 0.2, { BackgroundColor3 = M.Loop and C.Purple or C.Panel, TextColor3 = M.Loop and Color3.new(1, 1, 1) or C.SubText })
	end)
	bPause.Activated:Connect(function()
		if not M.Active then return end
		if M.Server then callServer("Pause") end
		M.Active:Pause()
	end)
	bStop.Activated:Connect(function()
		stopActive(); npTitle.Text = "Nada tocando"; npArtist.Text = "—"
	end)
	local volRow = Components.Slider(s, "Volume", 0, 10, 5, function(v)
		M.Volume = v
		localSound.Volume = v
		if M.Active then M.Active.Volume = v end
		pushConfig()
	end)
	volRow.LayoutOrder = 2

	-- ===== Abas internas =====
	local function makeSeg(order, labels, onChange)
		local n = #labels
		local seg = New("Frame", { Parent = s, Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.3, LayoutOrder = order }, { Corner(10) })
		local pill = New("Frame", { Parent = seg, Size = UDim2.new(1 / n, -8, 1, -8), Position = UDim2.new(0, 4, 0, 4), BackgroundColor3 = C.Purple }, { Corner(8) })
		for i, text in ipairs(labels) do
			local b = New("TextButton", {
				Parent = seg, Text = text, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = C.Text, BackgroundTransparency = 1,
				Size = UDim2.fromScale(1 / n, 1), Position = UDim2.fromScale((i - 1) / n, 0), ZIndex = 2,
			})
			b.Activated:Connect(function()
				Tween(pill, 0.25, { Position = UDim2.new((i - 1) / n, 4, 0, 4) })
				onChange(i)
			end)
		end
	end
	local objLbl = Label(s, "", 12, C.SubText); objLbl.Size = UDim2.new(1, 0, 0, 16); objLbl.LayoutOrder = 4
	makeSeg(3, { "Só eu", "Objeto" }, function(i) M.Target = (i == 1) and "me" or "object" end)

	local function panel()
		return New("Frame", { Parent = s, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 6 },
			{ New("UIListLayout", { Padding = UDim.new(0, 8) }) })
	end
	local searchPanel, idPanel, favPanel = panel(), panel(), panel()
	idPanel.Visible, favPanel.Visible = false, false
	makeSeg(5, { "Pesquisar", "ID", "Favoritas" }, function(i)
		M.Mode = i
		searchPanel.Visible, idPanel.Visible, favPanel.Visible = i == 1, i == 2, i == 3
	end)

	-- ===== Listas (resultados e favoritas) =====
	local function isFav(id) for _, f in ipairs(M.Favorites) do if f.Id == id then return true end end end
	local function toggleFav(it)
		for i, f in ipairs(M.Favorites) do if f.Id == it.Id then table.remove(M.Favorites, i); return end end
		table.insert(M.Favorites, { Id = it.Id, Name = it.Name, Artist = it.Artist })
	end
	local favList
	local function buildList(container, items, empty)
		for _, c in ipairs(container:GetChildren()) do if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end end
		if #items == 0 then
			local l = Label(container, empty, 12, C.SubText, false, Enum.TextXAlignment.Center); l.Size = UDim2.new(1, 0, 0, 30); return
		end
		for _, it in ipairs(items) do
			local row = New("Frame", {
				Parent = container, Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 0.2,
				BackgroundColor3 = (M.Selected and M.Selected.Id == it.Id) and C.PurpleDark or C.Row,
			}, { Corner(8) })
			local pick = New("TextButton", { Parent = row, Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, -40, 1, 0) })
			local n = Label(row, it.Name or "Sem título", 13, C.Text, true); n.Position = UDim2.fromOffset(10, 4); n.Size = UDim2.new(1, -56, 0, 18)
			local a = Label(row, it.Artist or "Artista desconhecido", 11, C.SubText); a.Position = UDim2.fromOffset(10, 22); a.Size = UDim2.new(1, -56, 0, 14)
			local star = New("TextButton", {
				Parent = row, Text = isFav(it.Id) and "★" or "☆", TextSize = 20, Font = Enum.Font.GothamBold, TextColor3 = C.Purple,
				BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(32, 32),
			})
			pick.Activated:Connect(function()
				M.Selected = it
				for _, r in ipairs(container:GetChildren()) do if r:IsA("Frame") then Tween(r, 0.15, { BackgroundColor3 = C.Row }) end end
				Tween(row, 0.15, { BackgroundColor3 = C.PurpleDark })
			end)
			star.Activated:Connect(function()
				toggleFav(it)
				star.Text = isFav(it.Id) and "★" or "☆"
				if favList then buildList(favList, M.Favorites, "Nenhuma favorita ainda") end
			end)
		end
	end
	local function listFrame(parent)
		return New("ScrollingFrame", {
			Parent = parent, Size = UDim2.new(1, 0, 0, 5 * 46 + 12), BackgroundColor3 = C.Panel, BackgroundTransparency = 0.4, BorderSizePixel = 0,
			ScrollBarThickness = 3, ScrollBarImageColor3 = C.Purple, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		}, { Corner(10), New("UIListLayout", { Padding = UDim.new(0, 4) }),
			New("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }) })
	end

	-- Pesquisa online (AssetService:SearchAudioAsync); se falhar, usa o Config.Catalog
	local function searchOnline(q)
		local ok, pages = pcall(function()
			local params = Instance.new("AudioSearchParams")
			params.SearchKeyword = q
			return AssetService:SearchAudioAsync(params)
		end)
		if not ok then return nil end
		local ok2, page = pcall(pages.GetCurrentPage, pages)
		if not ok2 then return nil end
		local out = {}
		for i, a in ipairs(page) do
			if i > 25 then break end
			out[#out + 1] = { Id = a.Id, Name = a.Title, Artist = a.Artist }
		end
		return out
	end

	local searchRow = Components.Row(searchPanel, nil, nil, 48)
	local search = New("TextBox", {
		Parent = searchRow, Position = UDim2.new(0, 10, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.new(1, -20, 0, 32),
		BackgroundColor3 = C.Panel, TextColor3 = C.Text, PlaceholderText = "Pesquisar música ou artista", PlaceholderColor3 = C.SubText, Text = "",
		Font = Enum.Font.Gotham, TextSize = 13, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
	}, { Corner(8), Stroke(C.Purple, 1, 0.7), New("UIPadding", { PaddingLeft = UDim.new(0, 10) }) })
	local results = listFrame(searchPanel)
	buildList(results, Config.Catalog, "Digite para pesquisar")

	search:GetPropertyChangedSignal("Text"):Connect(function()
		local q = search.Text:match("^%s*(.-)%s*$")
		M.Version += 1
		local v = M.Version
		if q == "" then buildList(results, Config.Catalog, "Digite para pesquisar") return end
		task.delay(0.5, function()
			if v ~= M.Version then return end
			buildList(results, {}, "Pesquisando…")
			local items = searchOnline(q)
			if v ~= M.Version then return end
			if not items then
				items = {}
				for _, song in ipairs(Config.Catalog) do
					if ((song.Name or "") .. " " .. (song.Artist or "")):lower():find(q:lower(), 1, true) then table.insert(items, song) end
				end
				Notify("Erro", "Pesquisa online indisponível.", "err")
			end
			buildList(results, items, "Nenhum resultado")
		end)
	end)

	-- Aba ID
	local idRow = Components.Row(idPanel, nil, nil, 52)
	local idBox = New("TextBox", {
		Parent = idRow, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.new(1, -100, 0, 32),
		BackgroundColor3 = C.Panel, TextColor3 = C.Text, PlaceholderText = "ID do áudio", PlaceholderColor3 = C.SubText,
		Text = "", Font = Enum.Font.Gotham, TextSize = 13, ClearTextOnFocus = false,
	}, { Corner(8), Stroke(C.Purple, 1, 0.7), New("UIPadding", { PaddingLeft = UDim.new(0, 10) }) })
	idBox:GetPropertyChangedSignal("Text"):Connect(function() idBox.Text = idBox.Text:gsub("%D", "") end)
	local bPlayId = Components.SmallButton(idRow, "Tocar", 70)
	bPlayId.AnchorPoint = Vector2.new(1, 0.5); bPlayId.Position = UDim2.new(1, -10, 0.5, 0)
	bPlayId.Activated:Connect(function() play(tonumber(idBox.Text)) end)

	-- Aba Favoritas
	favList = listFrame(favPanel)
	buildList(favList, M.Favorites, "Nenhuma favorita ainda")

	-- Play do card: retoma se estiver pausado, senão toca o que está escolhido na aba atual
	bPlay.Activated:Connect(function()
		if M.Active and M.Active.IsPaused then
			if M.Server then callServer("Resume") end
			M.Active:Resume() return
		end
		if M.Mode == 2 then play(tonumber(idBox.Text))
		elseif M.Selected then play(M.Selected.Id, M.Selected.Name, M.Selected.Artist)
		else Notify("Erro", "Escolha uma música.", "err") end
	end)

	-- ===== Progresso, equalizador e objeto detectado (só roda com a aba visível) =====
	local acc, acc2 = 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt; acc2 += dt
		if acc < 0.05 then return end
		local step = acc; acc = 0
		if ActiveTab ~= TabMusic or not Main.Visible or minimized then return end
		local snd = M.Active
		local playing = snd and snd.IsPlaying
		if snd and snd.TimeLength > 0 then
			barFill.Size = UDim2.fromScale(math.clamp(snd.TimePosition / snd.TimeLength, 0, 1), 1)
			tCur.Text, tEnd.Text = FormatTime(snd.TimePosition), FormatTime(snd.TimeLength)
		else
			barFill.Size = UDim2.fromScale(0, 1); tCur.Text, tEnd.Text = "0:00", "0:00"
		end
		for i, b in ipairs(bars) do
			b.Size = UDim2.fromOffset(8, playing and (8 + (math.sin(os.clock() * 6 + i * 1.7) * 0.5 + 0.5) * 44) or 6)
		end
		if acc2 > 1 then
			acc2 = 0
			if M.Target == "me" then objLbl.Text = "Só você ouve"
			else
				local o = findObject()
				objLbl.Text = o and (o.Kind .. ": " .. o.Name) or "Nenhum objeto com som encontrado"
			end
		end
	end)
	objLbl.Text = "Só você ouve"
end

-- ---------- PROTEÇÃO ----------
do
	local s = TabProt.Scroll
	local conns, lastSafe = {}, nil
	local function off(name) if conns[name] then conns[name]:Disconnect(); conns[name] = nil end end

	RunService.Heartbeat:Connect(function()
		local h, r = GetHum(), GetRoot()
		if h and r and h.FloorMaterial ~= Enum.Material.Air then lastSafe = r.CFrame end
	end)

	Components.Toggle(s, "Anti AFK", "Evita ser expulso por inatividade", false, function(on)
		off("afk")
		if on then conns.afk = Player.Idled:Connect(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end) end
	end)
	Components.Toggle(s, "Anti Fling", "Bloqueia empurrões e arremessos", false, function(on)
		off("fling")
		if on then
			conns.fling = RunService.Stepped:Connect(function()
				for _, p in ipairs(Players:GetPlayers()) do
					if p ~= Player and p.Character then
						for _, part in ipairs(p.Character:GetChildren()) do
							if part:IsA("BasePart") then part.CanCollide = false end
						end
					end
				end
				local r = GetRoot()
				if r and (r.AssemblyLinearVelocity.Magnitude > 120 or r.AssemblyAngularVelocity.Magnitude > 60) then
					r.AssemblyLinearVelocity = Vector3.zero; r.AssemblyAngularVelocity = Vector3.zero
				end
			end)
		end
	end)
	Components.Toggle(s, "Anti Sit", "Impede de ser sentado à força", false, function(on)
		off("sit")
		local h = GetHum(); if h then h:SetStateEnabled(Enum.HumanoidStateType.Seated, not on) end
		if on then conns.sit = RunService.Heartbeat:Connect(function() local hum = GetHum(); if hum and hum.Sit then hum.Sit = false end end) end
	end)
	Components.Toggle(s, "Anti NoClip", "Impede atravessar paredes", false, function(on)
		off("noclip")
		if on then
			local inside = 0
			conns.noclip = RunService.Stepped:Connect(function(_, dt)
				local r = GetRoot(); if not r then return end
				r.CanCollide = true
				local params = OverlapParams.new()
				params.FilterDescendantsInstances = { Player.Character }
				params.FilterType = Enum.RaycastFilterType.Exclude
				local solid = false
				for _, p in ipairs(workspace:GetPartBoundsInBox(r.CFrame, r.Size * 0.8, params)) do
					if p.CanCollide then solid = true break end
				end
				inside = solid and inside + dt or 0
				if inside > 0.4 and lastSafe then r.CFrame = lastSafe; inside = 0 end
			end)
		end
	end)
	Components.Toggle(s, "Anti Void", "Te leva de volta se cair no vazio", false, function(on)
		off("void")
		if on then
			conns.void = RunService.Heartbeat:Connect(function()
				local r = GetRoot()
				if r and r.Position.Y < workspace.FallenPartsDestroyHeight + 60 and lastSafe then
					r.AssemblyLinearVelocity = Vector3.zero; r.CFrame = lastSafe + Vector3.new(0, 3, 0)
				end
			end)
		end
	end)
end

-- ---------- INFO ----------
do
	local s = TabInfo.Scroll
	local card = New("Frame", { Parent = s, Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = C.Row, BackgroundTransparency = 0.25, LayoutOrder = 1 },
		{ Corner(12), Stroke(C.Purple, 1, 0.8) })
	local av = New("ImageLabel", { Parent = card, Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(68, 68), BackgroundColor3 = C.Panel },
		{ Corner(34), Stroke(C.Purple, 2, 0.2) })
	task.spawn(function()
		local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, Config.Developer)
		if ok then
			local ok2, img = pcall(Players.GetUserThumbnailAsync, Players, id, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			if ok2 then av.Image = img end
		end
	end)
	local n = Label(card, Config.Name, 17, C.Text, true); n.Position = UDim2.fromOffset(96, 14); n.Size = UDim2.new(1, -110, 0, 22)
	local d = Label(card, "Desenvolvedor: " .. Config.Developer, 13, C.Purple, true); d.Position = UDim2.fromOffset(96, 38); d.Size = UDim2.new(1, -110, 0, 18)
	local v = Label(card, "Versão " .. Config.Version .. "  •  Atualizado em " .. Config.UpdateDate, 12, C.SubText)
	v.Position = UDim2.fromOffset(96, 58); v.Size = UDim2.new(1, -110, 0, 18)

	SectionTitle(TabInfo, "Atualização")
	local list = New("Frame", { Parent = s, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Row, BackgroundTransparency = 0.25 },
		{ Corner(12), Stroke(C.Purple, 1, 0.8), New("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 14) }),
			New("UIListLayout", { Padding = UDim.new(0, 4) }) })
	for _, line in ipairs(Config.Changelog) do
		local l = Label(list, "•  " .. line, 13, C.Text); l.Size = UDim2.new(1, -14, 0, 18)
	end
end

-- CONTROLES DA JANELA (minimizar / fechar / botão flutuante)
-- Botão flutuante com a foto do samurai (reabre o menu)
local Reopen = New("TextButton", {
	Parent = Gui, Text = Config.ButtonImage == "" and "W" or "", Font = Enum.Font.GothamBlack, TextSize = 22, TextColor3 = C.Purple,
	AutoButtonColor = false, Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(0, 0),
	BackgroundColor3 = C.Bg, Visible = false, ClipsDescendants = true,
}, { Corner(14), Stroke(C.Purple, 2, 0.2) })
if Config.ButtonImage ~= "" then
	New("ImageLabel", { Parent = Reopen, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Config.ButtonImage, ScaleType = Enum.ScaleType.Crop })
end
MakeDraggable(Reopen, Reopen)

local function SetBlur(on) Tween(Blur, 0.4, { Size = (on and Config.MenuBlur) and 10 or 0 }) end

MinBtn.Activated:Connect(function()
	minimized = not minimized
	Tween(Main, 0.35, { Size = minimized and UDim2.new(FullSize.X.Scale, 0, 0, 44) or FullSize })
	SetBlur(not minimized)
end)

local function OpenWindow()
	Reopen.Visible = false
	Main.Visible = true
	Main.Size = UDim2.fromScale(0.8, 0.7)
	Tween(Main, 0.4, { Size = FullSize }, Enum.EasingStyle.Back)
	minimized = false
	SetBlur(true)
end
CloseBtn.Activated:Connect(function()
	SetBlur(false)
	Tween(Main, 0.3, { Size = UDim2.fromScale(0.7, 0.6) })
	task.wait(0.3)
	Main.Visible = false
	Reopen.Visible = true
	Tween(Reopen, 0.3, { Size = UDim2.fromOffset(50, 50) }, Enum.EasingStyle.Back)
end)
Reopen.Activated:Connect(OpenWindow)

-- INÍCIO
task.spawn(function()
	PlayIntro()
	OpenWindow()
	TabStatus.Select(true)
	Notify("Warrior Client", "Carregado com sucesso", "ok")
end)
