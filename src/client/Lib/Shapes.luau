--!strict
-- Peças só de enfeite (ancoradas, sem colisão) e formas compostas usadas em itens, raros e pets.
-- Tudo é montado por código: o jogo não depende de nenhum modelo enviado ao Roblox.

local Shapes = {}

local function setup(part: BasePart, parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = material
	part.Color = color
	part.Size = size
	part.CFrame = cf
	part.Parent = parent
end

function Shapes.block(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	setup(part, parent, size, cf, color, material or Enum.Material.SmoothPlastic)
	return part
end

function Shapes.ball(parent: Instance, diameter: number, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	setup(part, parent, Vector3.one * diameter, cf, color, material or Enum.Material.SmoothPlastic)
	return part
end

-- Elipsoide: um bloco com malha de esfera aceita tamanhos diferentes em cada eixo.
function Shapes.oval(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Shapes.block(parent, size, cf, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- Disco ou tubo em pé: `height` é medido no eixo Y de `cf`.
function Shapes.disc(parent: Instance, diameter: number, height: number, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	setup(part, parent, Vector3.new(height, diameter, diameter), cf * CFrame.Angles(0, 0, math.rad(90)), color,
		material or Enum.Material.SmoothPlastic)
	return part
end

-- Tubo entre dois pontos.
function Shapes.placeTube(part: BasePart, from: Vector3, to: Vector3, diameter: number)
	local length = (to - from).Magnitude
	if length < 0.001 then
		return
	end
	part.Size = Vector3.new(length, diameter, diameter)
	part.CFrame = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0)
end

local function wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): WedgePart
	local part = Instance.new("WedgePart")
	setup(part, parent, size, cf, color, material)
	return part
end

-- Ponta triangular apoiada em `cf` (base no plano XZ, bico para +Y): duas cunhas de costas.
function Shapes.peak(parent: Instance, width: number, height: number, depth: number, cf: CFrame, color: Color3, material: Enum.Material?)
	local m = material or Enum.Material.SmoothPlastic
	local size = Vector3.new(width, height, depth / 2)
	wedge(parent, size, cf * CFrame.new(0, height / 2, -depth / 4), color, m)
	wedge(parent, size, cf * CFrame.new(0, height / 2, depth / 4) * CFrame.Angles(0, math.rad(180), 0), color, m)
end

-- Pedra lapidada: pontas para cima e (mais compridas) para baixo, cruzadas para ter faces.
function Shapes.gem(parent: Instance, width: number, cf: CFrame, color: Color3, material: Enum.Material?)
	local light = color:Lerp(Color3.new(1, 1, 1), 0.35)
	for _, turn in { 0, math.rad(90) } do
		local facing = cf * CFrame.Angles(0, turn, 0)
		Shapes.peak(parent, width * 0.62, width * 0.42, width, facing, light, material)
		Shapes.peak(parent, width * 0.62, width * 0.72, width, facing * CFrame.Angles(0, 0, math.rad(180)), color, material)
	end
end

return Shapes
