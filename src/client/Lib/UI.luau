--!strict
-- Peças da interface, para todas as telas terem a mesma cara: painéis claros com contorno escuro
-- grosso, botões coloridos "de bala" com texto contornado, abas, janelas que se abrem uma de cada
-- vez e o menu lateral em duas colunas.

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

-- Barra de progresso com texto por cima. Retorna a função que a atualiza.
function UI.bar(parent: Instance, size: UDim2, position: UDim2, color: Color3): (number, string) -> ()
	local back = UI.frame(parent, size, position, Color3.fromRGB(190, 202, 230), 10)
	UI.stroke(back, C.ink, 2)
	local fill = UI.frame(back, UDim2.fromScale(0, 1), UDim2.fromScale(0, 0), color, 10)
	UI.shade(fill)
	local text = UI.outlined(back, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), 14)
	text.ZIndex = 2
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

-- Janela central com título e X. Abrir uma fecha a outra.
function UI.modal(name: string, title: string, width: number, height: number, accent: Color3): Modal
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
	local heading = UI.outlined(header, UDim2.new(1, -80, 1, 0), UDim2.fromOffset(20, 0), 28)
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

-- Botão do menu lateral. Retorna a função que liga o aviso "!" no canto.
function UI.menuButton(order: number, icon: string, caption: string, color: Color3, onClick: () -> ()): (boolean) -> ()
	local b = UI.button(menuHolder(), UDim2.fromOffset(68, 68), UDim2.new(), color, onClick)
	b.LayoutOrder = order
	UI.label(b, UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 5), 32).Text = icon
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
