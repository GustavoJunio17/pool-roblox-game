--!strict
-- Peças da interface, para todas as telas terem a mesma cara: painéis claros com contorno escuro
-- grosso, botões coloridos "de bala" com texto contornado, abas, janelas que se abrem uma de cada
-- vez e o menu lateral em duas colunas.
--
-- ÍCONES: a UI não usa emojis. `UI.icon` desenha cada ícone com formas (Frames com UICorner,
-- rotações e glifos de texto como ★ ◆ ● ▲ ✓ ✕) e `UI.iconForEmoji` traduz os ícones que ainda
-- vêm como emoji do Config (Game.Boosts.Icon e as estátuas) para o mesmo desenho, sem tocar
-- no Game.luau. Não há nenhum rbxassetid de imagem no projeto: quando houver arte final
-- (ícones em imagem), basta trocar o desenho dentro de `UI.icon` — os chamadores não mudam.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UI = {}

UI.Colors = {
	ink = Color3.fromRGB(35, 42, 74), -- contornos e texto
	panel = Color3.fromRGB(250, 252, 255), -- fundo dos painéis
	card = Color3.fromRGB(228, 238, 255), -- blocos dentro dos painéis
	muted = Color3.fromRGB(100, 115, 160),
	white = Color3.new(1, 1, 1),
	aqua = Color3.fromRGB(35, 195, 245),
	blue = Color3.fromRGB(70, 120, 245),
	green = Color3.fromRGB(75, 205, 80),
	gold = Color3.fromRGB(255, 192, 30),
	orange = Color3.fromRGB(255, 140, 35),
	pink = Color3.fromRGB(255, 90, 165),
	purple = Color3.fromRGB(165, 90, 245),
	red = Color3.fromRGB(240, 70, 85),
	gray = Color3.fromRGB(160, 170, 195),
}

UI.Title = Enum.Font.FredokaOne
UI.Body = Enum.Font.GothamBold

local C = UI.Colors

function UI.tween(target: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService:Create(target, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad), goal):Play()
end

-- Pulso rápido de confirmação num cartão ou botão (ao comprar, resgatar ou colocar
-- estátua): cresce um pouco e volta. Reusa o mesmo UIScale entre pulsos.
function UI.pulse(target: GuiObject)
	local scale = target:FindFirstChild("Pulse") :: UIScale?
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "Pulse"
		scale.Parent = target
	end
	scale.Scale = 1
	UI.tween(scale, 0.12, { Scale = 1.07 })
	task.delay(0.12, function()
		if scale.Parent then
			UI.tween(scale, 0.15, { Scale = 1 })
		end
	end)
end

-- Entrada com "pop": nasce um pouco menor e cresce com Back, o mesmo gesto dos modais.
function UI.popIn(target: GuiObject, from: number?)
	local scale = target:FindFirstChild("PopIn") :: UIScale?
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "PopIn"
		scale.Parent = target
	end
	scale.Scale = from or 0.85
	UI.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Clarão rápido num botão (compra/venda/resgate): pisca branco e volta à cor.
function UI.flash(button: TextButton)
	local original = button.BackgroundColor3
	button.BackgroundColor3 = C.white
	task.delay(0.09, function()
		if button.Parent then
			UI.tween(button, 0.18, { BackgroundColor3 = original })
		end
	end)
end

-- Cor de botão por estado: verde (ou a cor ativa) quando dá para usar, cinza quando não.
-- É o mesmo padrão que os controladores já usavam espalhado; centralizado aqui para todas
-- as telas terem o mesmo "desabilitado".
function UI.setAfford(button: TextButton, can: boolean, active: Color3)
	button.BackgroundColor3 = if can then active else C.gray
end

--------------------------------------------------------------------------------
-- Ícones desenhados
--------------------------------------------------------------------------------

-- Cor principal de cada ícone quando o chamador não diz outra.
local ICON_COLORS: { [string]: Color3 } = {
	coin = C.gold,
	gem = C.aqua,
	bag = C.orange,
	star = C.gold,
	bolt = C.gold,
	paw = C.pink,
	statue = C.gold,
	gift = C.pink,
	crown = C.gold,
	lock = C.gray,
	check = C.green,
	x = C.red,
	clock = C.ink,
	medal = C.gold,
	trophy = C.gold,
	cart = C.orange,
	home = C.aqua,
	arrowUp = C.green,
	target = C.green,
	clover = C.green,
	swirl = C.aqua,
	chest = C.gold,
	droplet = C.aqua,
	sparkle = C.gold,
	music = C.purple,
	gear = C.ink,
}

-- Glifos de texto (não são emojis: são símbolos do alfabeto, como ★ ◆ ● ▲).
local GLYPHS: { [string]: string } = {
	star = "★",
	bolt = "⚡",
	check = "✓",
	x = "✕",
	arrowUp = "▲",
	sparkle = "✦",
	dot = "●",
	diamond = "◆",
	heart = "♥",
	music = "♪",
	gear = "⚙",
}

-- Emoji (do Config ou de textos antigos) -> ícone desenhado. O Game.luau não é editado:
-- quem lê `boost.Icon` ou o ícone de uma estátua passa por aqui.
local EMOJI_TO_ICON: { [string]: string } = {
	["💰"] = "coin",
	["🌀"] = "swirl",
	["🎒"] = "bag",
	["🍀"] = "clover",
	["🎯"] = "target",
	["⚡"] = "bolt",
	["💎"] = "gem",
	["🐾"] = "paw",
	["🗿"] = "statue",
	["👑"] = "crown",
	["🎁"] = "gift",
	["🛒"] = "cart",
	["🏠"] = "home",
	["🔒"] = "lock",
	["⭐"] = "star",
	["✨"] = "sparkle",
	["🎉"] = "gift",
	["🏦"] = "chest",
	["🧰"] = "chest",
	["🐳"] = "droplet",
	["🐲"] = "star",
	["🎵"] = "music",
	["🔊"] = "music",
	["💾"] = "check",
	["⚠"] = "x",
	["⏱"] = "clock",
	["🏅"] = "medal",
	["🥇"] = "medal",
	["👟"] = "bolt",
}

function UI.iconForEmoji(emoji: string): string
	return EMOJI_TO_ICON[emoji] or "star"
end

-- Peças do desenho: tudo em escala 0..1 dentro do quadrado do ícone, então o mesmo
-- desenho serve em 20px ou em 60px.
local function disc(holder: Instance, cx: number, cy: number, d: number, color: Color3): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromScale(d, d)
	f.Position = UDim2.fromScale(cx, cy)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = holder
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	return f
end

local function rect(holder: Instance, cx: number, cy: number, w: number, h: number, color: Color3, radius: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromScale(w, h)
	f.Position = UDim2.fromScale(cx, cy)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Parent = holder
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(radius or 0.18, 0)
	corner.Parent = f
	return f
end

local function ring(holder: Instance, cx: number, cy: number, d: number, color: Color3, thickness: number): Frame
	local f = disc(holder, cx, cy, d, color)
	f.BackgroundTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = f
	return f
end

local function glyph(holder: Instance, text: string, color: Color3, scale: number, cx: number?, cy: number?): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = UDim2.fromScale(scale, scale)
	t.Position = UDim2.fromScale(cx or 0.5, cy or 0.52)
	t.BackgroundTransparency = 1
	t.Font = UI.Title
	t.TextScaled = true
	t.TextColor3 = color
	t.Text = text
	t.Parent = holder
	return t
end

-- Desenha um ícone dentro de `holder` (um Frame quadrado e transparente).
-- `main` é a cor principal; `accent` é o contraste (branco por padrão).
local function draw(kind: string, holder: Frame, main: Color3, accent: Color3)
	if kind == "coin" then
		disc(holder, 0.5, 0.5, 0.86, main)
		ring(holder, 0.5, 0.5, 0.68, accent, 2)
		glyph(holder, "$", accent, 0.55)
	elseif kind == "gem" then
		local outer = rect(holder, 0.5, 0.52, 0.6, 0.6, main, 0.2)
		outer.Rotation = 45
		local inner = rect(holder, 0.5, 0.38, 0.22, 0.22, accent, 0.2)
		inner.Rotation = 45
	elseif kind == "bag" then
		ring(holder, 0.5, 0.22, 0.34, main, 3)
		rect(holder, 0.5, 0.58, 0.66, 0.6, main, 0.3)
		rect(holder, 0.5, 0.72, 0.38, 0.24, accent, 0.3)
	elseif kind == "paw" then
		disc(holder, 0.5, 0.64, 0.44, main)
		disc(holder, 0.27, 0.32, 0.2, main)
		disc(holder, 0.5, 0.24, 0.2, main)
		disc(holder, 0.73, 0.32, 0.2, main)
	elseif kind == "statue" then
		disc(holder, 0.5, 0.24, 0.32, main)
		rect(holder, 0.5, 0.56, 0.4, 0.36, main, 0.25)
		rect(holder, 0.5, 0.82, 0.56, 0.14, main, 0.3)
		disc(holder, 0.42, 0.22, 0.06, accent)
		disc(holder, 0.58, 0.22, 0.06, accent)
	elseif kind == "gift" then
		rect(holder, 0.5, 0.64, 0.66, 0.48, main, 0.15)
		rect(holder, 0.5, 0.38, 0.74, 0.14, main, 0.3)
		rect(holder, 0.5, 0.58, 0.1, 0.6, accent, 0.3)
		disc(holder, 0.38, 0.26, 0.18, accent)
		disc(holder, 0.62, 0.26, 0.18, accent)
	elseif kind == "crown" then
		local left = rect(holder, 0.28, 0.38, 0.2, 0.2, main, 0.2)
		left.Rotation = 45
		local mid = rect(holder, 0.5, 0.28, 0.2, 0.2, main, 0.2)
		mid.Rotation = 45
		local right = rect(holder, 0.72, 0.38, 0.2, 0.2, main, 0.2)
		right.Rotation = 45
		rect(holder, 0.5, 0.68, 0.62, 0.22, main, 0.25)
		disc(holder, 0.5, 0.68, 0.1, accent)
	elseif kind == "lock" then
		ring(holder, 0.5, 0.3, 0.36, main, 3)
		rect(holder, 0.5, 0.62, 0.56, 0.44, main, 0.25)
		disc(holder, 0.5, 0.56, 0.12, accent)
		rect(holder, 0.5, 0.68, 0.08, 0.14, accent, 0.3)
	elseif kind == "clock" then
		ring(holder, 0.5, 0.5, 0.84, main, 3)
		rect(holder, 0.5, 0.38, 0.07, 0.26, main, 0.3)
		rect(holder, 0.6, 0.5, 0.22, 0.07, main, 0.3)
	elseif kind == "medal" then
		local left = rect(holder, 0.4, 0.2, 0.14, 0.32, accent, 0.3)
		left.Rotation = 18
		local right = rect(holder, 0.6, 0.2, 0.14, 0.32, accent, 0.3)
		right.Rotation = -18
		disc(holder, 0.5, 0.62, 0.52, main)
		glyph(holder, "★", accent, 0.36, 0.5, 0.62)
	elseif kind == "trophy" then
		rect(holder, 0.5, 0.32, 0.46, 0.34, main, 0.25)
		ring(holder, 0.22, 0.32, 0.2, main, 3)
		ring(holder, 0.78, 0.32, 0.2, main, 3)
		rect(holder, 0.5, 0.56, 0.09, 0.14, main, 0.3)
		rect(holder, 0.5, 0.72, 0.4, 0.12, main, 0.3)
	elseif kind == "cart" then
		local handle = rect(holder, 0.2, 0.24, 0.18, 0.06, main, 0.3)
		handle.Rotation = -35
		rect(holder, 0.52, 0.5, 0.6, 0.42, main, 0.2)
		disc(holder, 0.36, 0.8, 0.13, main)
		disc(holder, 0.68, 0.8, 0.13, main)
	elseif kind == "home" then
		local roof = rect(holder, 0.5, 0.36, 0.52, 0.52, main, 0.12)
		roof.Rotation = 45
		rect(holder, 0.5, 0.66, 0.5, 0.4, main, 0.12)
		rect(holder, 0.5, 0.74, 0.14, 0.22, accent, 0.2)
	elseif kind == "target" then
		disc(holder, 0.5, 0.5, 0.86, main)
		disc(holder, 0.5, 0.5, 0.54, accent)
		disc(holder, 0.5, 0.5, 0.24, main)
	elseif kind == "clover" then
		disc(holder, 0.36, 0.36, 0.3, main)
		disc(holder, 0.64, 0.36, 0.3, main)
		disc(holder, 0.36, 0.64, 0.3, main)
		disc(holder, 0.64, 0.64, 0.3, main)
		rect(holder, 0.5, 0.86, 0.07, 0.2, main, 0.3)
	elseif kind == "swirl" then
		ring(holder, 0.5, 0.5, 0.82, main, 3)
		ring(holder, 0.5, 0.5, 0.52, main, 3)
		disc(holder, 0.5, 0.5, 0.2, main)
	elseif kind == "chest" then
		rect(holder, 0.5, 0.64, 0.68, 0.44, main, 0.15)
		rect(holder, 0.5, 0.38, 0.68, 0.2, main, 0.35)
		rect(holder, 0.5, 0.56, 0.09, 0.6, accent, 0.3)
		disc(holder, 0.5, 0.46, 0.12, accent)
	elseif kind == "droplet" then
		local tip = rect(holder, 0.5, 0.34, 0.4, 0.4, main, 0.2)
		tip.Rotation = 45
		disc(holder, 0.5, 0.62, 0.58, main)
	else
		-- glifo de texto (★ ◆ ● ▲ ✓ ✕ ⚡ ♥ ♪ ⚙) ou qualquer string que o chamador
		-- passar: é o caminho de compatibilidade para telas que ainda passam um
		-- caractere (ex.: AudioController, fora deste retrabalho).
		glyph(holder, GLYPHS[kind] or kind, main, 0.9)
	end
end

-- Ícone desenhado. `kind` é o nome do ícone ("coin", "gem", "paw"...); `size` o lado em
-- pixels; `main` a cor principal (padrão: a cor do ícone); `accent` o contraste
-- (padrão: branco; para a moeda, o "$" usa tinta escura). Retorna o Frame do ícone.
function UI.icon(parent: Instance, kind: string, size: number, main: Color3?, accent: Color3?, position: UDim2?): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Icon_" .. kind
	holder.Size = UDim2.fromOffset(size, size)
	holder.Position = position or UDim2.new()
	holder.BackgroundTransparency = 1
	holder.Parent = parent
	local color = main or ICON_COLORS[kind] or C.white
	local contrast = accent
	if contrast == nil then
		contrast = if kind == "coin" then C.ink else C.white
	end
	draw(kind, holder, color, contrast)
	return holder
end

-- Emblema redondo com ícone dentro: o padrão dos pills do HUD, das fileiras da loja
-- e dos cartões de melhoria. Retorna o emblema.
function UI.badge(parent: Instance, size: number, position: UDim2, color: Color3, kind: string, iconColor: Color3?): Frame
	local badge = UI.frame(parent, UDim2.fromOffset(size, size), position, color, math.floor(size / 2))
	UI.shade(badge)
	UI.stroke(badge, C.ink, 2)
	local icon = UI.icon(badge, kind, math.floor(size * 0.72), iconColor or C.white, color, UDim2.fromScale(0.5, 0.5))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	return badge
end

-- Ícone pequeno à esquerda dentro de um botão, sem mexer no texto (que continua
-- centralizado). `accent` é o contraste do desenho (passe a cor do botão quando o
-- ícone for branco). Retorna o Frame do ícone, para o chamador mostrar/esconder.
function UI.attachIcon(button: TextButton, kind: string, size: number?, main: Color3?, accent: Color3?): Frame
	local s = size or 22
	local icon = UI.icon(button, kind, s, main or C.white, accent, UDim2.new(0, 10, 0.5, 0))
	icon.AnchorPoint = Vector2.new(0, 0.5)
	return icon
end

function UI.screen(name: string, order: number?): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order or 1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

function UI.corner(target: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = target
end

function UI.stroke(target: Instance, color: Color3?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or C.ink
	s.Thickness = thickness or 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = target
	return s
end

-- Brilho em cima, sombra embaixo.
function UI.shade(target: Instance)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(240, 240, 240)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(195, 195, 205)),
	})
	g.Parent = target
end

function UI.frame(parent: Instance, size: UDim2, position: UDim2, color: Color3?, radius: number?): Frame
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = position
	f.BackgroundColor3 = color or C.card
	f.BorderSizePixel = 0
	f.Parent = parent
	UI.corner(f, radius)
	return f
end

-- Frame invisível, só para agrupar.
function UI.group(parent: Instance, size: UDim2, position: UDim2): Frame
	local f = UI.frame(parent, size, position)
	f.BackgroundTransparency = 1
	return f
end

-- Painel claro com contorno: o fundo padrão sobre o jogo.
function UI.card(parent: Instance, size: UDim2, position: UDim2): Frame
	local f = UI.frame(parent, size, position, C.panel, 16)
	UI.stroke(f)
	return f
end

function UI.label(parent: Instance, size: UDim2, position: UDim2, textSize: number, color: Color3?, font: Enum.Font?): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = size
	t.Position = position
	t.BackgroundTransparency = 1
	t.Font = font or UI.Body
	t.TextSize = textSize
	t.TextColor3 = color or C.ink
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.Text = ""
	t.Parent = parent
	return t
end

-- Texto branco com contorno escuro (para cima de cores).
function UI.outlined(parent: Instance, size: UDim2, position: UDim2, textSize: number): TextLabel
	local t = UI.label(parent, size, position, textSize, C.white, UI.Title)
	t.TextStrokeColor3 = C.ink
	t.TextStrokeTransparency = 0
	return t
end

-- Botão que cresce ao passar o mouse e afunda ao tocar.
function UI.button(parent: Instance, size: UDim2, position: UDim2, color: Color3, onClick: (() -> ())?): TextButton
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = position
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Font = UI.Title
	b.TextSize = 18
	b.TextColor3 = C.white
	b.TextStrokeColor3 = C.ink
	b.TextStrokeTransparency = 0
	b.Text = ""
	b.Parent = parent
	UI.corner(b)
	UI.shade(b)
	UI.stroke(b, C.ink, 2.5)
	local scale = Instance.new("UIScale")
	scale.Name = "Press"
	scale.Parent = b
	local function to(value: number)
		UI.tween(scale, 0.09, { Scale = value })
	end
	b.MouseEnter:Connect(function()
		to(1.05)
	end)
	b.MouseLeave:Connect(function()
		to(1)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.93)
	end)
	b.MouseButton1Up:Connect(function()
		to(1.05)
	end)
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

-- Barra de progresso com texto por cima e um emblema de ícone na ponta esquerda.
-- Retorna a função que a atualiza.
function UI.bar(parent: Instance, size: UDim2, position: UDim2, color: Color3, iconKind: string?): (number, string) -> ()
	local back = UI.frame(parent, size, position, Color3.fromRGB(190, 202, 230), 10)
	UI.stroke(back, C.ink, 2)
	local fill = UI.frame(back, UDim2.fromScale(0, 1), UDim2.fromScale(0, 0), color, 10)
	UI.shade(fill)
	local text = UI.outlined(back, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), 14)
	text.ZIndex = 2
	if iconKind then
		local badge = UI.frame(back, UDim2.fromOffset(34, 34), UDim2.fromOffset(-8, -3), C.white, 17)
		UI.stroke(badge, C.ink, 2)
		badge.ZIndex = 3
		UI.icon(badge, iconKind, 24, color, C.white, UDim2.fromScale(0.5, 0.5)).AnchorPoint = Vector2.new(0.5, 0.5)
	end
	return function(fraction: number, caption: string)
		local f = math.clamp(fraction, 0, 1)
		fill.Visible = f > 0.001
		UI.tween(fill, 0.15, { Size = UDim2.fromScale(math.max(f, 0.04), 1) })
		text.Text = caption
	end
end

-- Área que rola. Com `cell` vira grade, sem ele vira lista.
function UI.scroll(parent: Instance, size: UDim2, position: UDim2, cell: UDim2?): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.Size = size
	s.Position = position
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 8
	s.ScrollBarImageColor3 = C.ink
	s.CanvasSize = UDim2.new()
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.Parent = parent
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.PaddingLeft = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = s
	if cell then
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = cell
		grid.CellPadding = UDim2.fromOffset(10, 10)
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = s
	else
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 10)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = s
	end
	return s
end

-- Abas no topo de uma janela. Retorna uma página por nome.
function UI.tabs(parent: Instance, names: { string }, color: Color3): { Frame }
	local pages: { Frame } = {}
	local buttons: { TextButton } = {}
	local function select(index: number)
		for i, page in pages do
			page.Visible = i == index
			buttons[i].BackgroundColor3 = if i == index then color else C.gray
		end
	end
	local count = #names
	for i, name in names do
		local b = UI.button(parent, UDim2.new(1 / count, -8, 0, 34), UDim2.new((i - 1) / count, 4, 0, 2), C.gray, function()
			select(i)
			UI.pulse(b)
		end)
		b.Text = name
		b.TextSize = 16
		buttons[i] = b
		pages[i] = UI.group(parent, UDim2.new(1, 0, 1, -46), UDim2.fromOffset(0, 46))
	end
	select(1)
	return pages
end

-- Escala em que uma janela cabe na tela (cresce um pouco em telas grandes).
local function windowScale(width: number, height: number): number
	local camera = workspace.CurrentCamera
	if not camera then
		return 1
	end
	local size = camera.ViewportSize
	return math.min((size.Y - 40) / (height + 30), (size.X - 20) / (width + 40), 1.15)
end

-- Tela baixa: celular deitado.
function UI.isShort(): boolean
	local camera = workspace.CurrentCamera
	return camera ~= nil and camera.ViewportSize.Y < 500
end

-- Encolhe em telas pequenas, a partir do ponto de ancoragem.
function UI.fit(target: GuiObject, reference: number?): UIScale
	local scale = Instance.new("UIScale")
	local camera = workspace.CurrentCamera
	if camera then
		local function rescale()
			scale.Scale = math.clamp(camera.ViewportSize.Y / (reference or 760), 0.55, 1.2)
		end
		rescale()
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end
	scale.Parent = target
	return scale
end

export type Modal = {
	body: Frame,
	title: TextLabel,
	toggle: () -> (),
	open: () -> (),
	close: () -> (),
	isOpen: () -> boolean,
}

local openModal: (() -> ())? = nil

-- Janela central com título e X. Abrir uma fecha a outra. `iconKind` desenha o ícone
-- da janela no cabeçalho, à esquerda do título.
function UI.modal(name: string, title: string, width: number, height: number, accent: Color3, iconKind: string?): Modal
	local gui = UI.screen(name, 6)
	local root = UI.frame(gui, UDim2.fromOffset(width, height), UDim2.fromScale(0.5, 0.52), C.panel, 22)
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Visible = false
	root.Active = true
	UI.stroke(root, C.ink, 4)

	-- escala da tela vezes a animação de abrir
	local scale = Instance.new("UIScale")
	scale.Parent = root

	local header = UI.frame(root, UDim2.new(1, 0, 0, 54), UDim2.new(), accent, 22)
	UI.shade(header)
	local titleOffset = 20
	if iconKind then
		local badge = UI.frame(header, UDim2.fromOffset(40, 40), UDim2.fromOffset(12, 7), C.white, 20)
		UI.stroke(badge, C.ink, 2)
		UI.icon(badge, iconKind, 30, accent, C.white, UDim2.fromScale(0.5, 0.5)).AnchorPoint = Vector2.new(0.5, 0.5)
		titleOffset = 62
	end
	local heading = UI.outlined(header, UDim2.new(1, -80, 1, 0), UDim2.fromOffset(titleOffset, 0), 28)
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Text = title

	local body = UI.group(root, UDim2.new(1, -24, 1, -76), UDim2.fromOffset(12, 66))

	local function close()
		root.Visible = false
		if openModal == close then
			openModal = nil
		end
	end
	local x = UI.button(root, UDim2.fromOffset(44, 44), UDim2.new(1, -30, 0, -14), C.red, close)
	x.Text = "✕"
	x.TextSize = 22

	local function open()
		if root.Visible then
			return
		end
		if openModal then
			openModal()
		end
		openModal = close
		local goal = windowScale(width, height)
		scale.Scale = goal * 0.8
		root.Visible = true
		UI.tween(scale, 0.25, { Scale = goal }, Enum.EasingStyle.Back)
	end

	return {
		body = body,
		title = heading,
		open = open,
		close = close,
		toggle = function()
			if root.Visible then
				close()
			else
				open()
			end
		end,
		isOpen = function()
			return root.Visible
		end,
	}
end

local menu: Frame? = nil

local function menuHolder(): Frame
	if menu then
		return menu
	end
	local gui = UI.screen("Menu", 3)
	local holder = UI.group(gui, UDim2.fromOffset(150, 230), UDim2.new(0, 12, 0.56, 0))
	holder.AnchorPoint = Vector2.new(0, 0.5)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(68, 68)
	grid.CellPadding = UDim2.fromOffset(10, 12)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = holder
	local scale = UI.fit(holder)
	-- no celular: três colunas e botões grandes o bastante para o dedo, acima do controle de andar
	local camera = workspace.CurrentCamera
	if camera then
		local function arrange()
			local short = UI.isShort()
			holder.Size = if short then UDim2.fromOffset(228, 148) else UDim2.fromOffset(150, 230)
			holder.Position = UDim2.new(0, 12, if short then 0.43 else 0.56, 0)
			task.defer(function()
				if UI.isShort() then
					scale.Scale = 0.68
				end
			end)
		end
		arrange()
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(arrange)
	end
	menu = holder
	return holder
end

-- Botão do menu lateral. `icon` é o nome do ícone desenhado ("paw", "cart"...);
-- um caractere solto (como "⚙") ainda funciona como glifo, para compatibilidade.
-- Retorna a função que liga o aviso "!" no canto.
function UI.menuButton(order: number, icon: string, caption: string, color: Color3, onClick: () -> ()): (boolean) -> ()
	local b = UI.button(menuHolder(), UDim2.fromOffset(68, 68), UDim2.new(), color, onClick)
	b.LayoutOrder = order
	UI.icon(b, icon, 36, C.white, color, UDim2.new(0.5, 0, 0, 6)).AnchorPoint = Vector2.new(0.5, 0)
	UI.outlined(b, UDim2.new(1, 12, 0, 18), UDim2.new(0, -6, 1, -13), 14).Text = caption
	local badge = UI.frame(b, UDim2.fromOffset(24, 24), UDim2.new(1, -14, 0, -8), C.red, 12)
	UI.stroke(badge, C.white, 2)
	UI.outlined(badge, UDim2.fromScale(1, 1), UDim2.new(), 16).Text = "!"
	badge.Visible = false
	return function(on: boolean)
		badge.Visible = on
	end
end

return UI
