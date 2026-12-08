--!strict
-- Mochila do sugador nas costas: um tanque transparente que vai enchendo com os itens. Feita no
-- servidor para todos verem. A peça "HosePort" é onde o cliente liga a mangueira.

local BackpackModel = {}

local NAME = "PoolBackpack"
local TANK_HEIGHT = 1.7
local TANK_WIDTH = 1.15

local FRAME = Color3.fromRGB(45, 50, 65)
local METAL = Color3.fromRGB(190, 195, 205)
local ORANGE = Color3.fromRGB(240, 150, 30)
local RED = Color3.fromRGB(240, 70, 50)

-- discos e tubos em pé (o eixo do cilindro do Roblox é o X)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

local function piece(model: Model, torso: BasePart, name: string, shape: Enum.PartType, size: Vector3, offset: CFrame, color: Color3): (Part, Weld)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	local weld = Instance.new("Weld")
	weld.Part0 = torso
	weld.Part1 = part
	weld.C0 = offset
	weld.Parent = part
	part.Parent = model
	return part, weld
end

local function build(character: Model, torso: BasePart): Model
	local model = Instance.new("Model")
	model.Name = NAME
	local back = torso.Size.Z / 2
	local center = CFrame.new(0, 0, back + TANK_WIDTH / 2 + 0.15)
	local block, cylinder, ball = Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Ball

	piece(model, torso, "Plate", block, Vector3.new(1.5, 1.8, 0.18), CFrame.new(0, 0, back + 0.09), FRAME)
	for _, side in { -1, 1 } do
		piece(model, torso, "Strap", block, Vector3.new(0.22, 1.7, 0.08), CFrame.new(side * 0.55, 0, -back - 0.04), FRAME)
		piece(model, torso, "Booster", cylinder, Vector3.new(1.2, 0.36, 0.36),
			center * CFrame.new(side * (TANK_WIDTH / 2 + 0.14), -0.15, -0.15) * UPRIGHT, METAL)
	end

	local glass = piece(model, torso, "Glass", cylinder, Vector3.new(TANK_HEIGHT, TANK_WIDTH, TANK_WIDTH), center * UPRIGHT,
		Color3.fromRGB(200, 235, 255))
	glass.Transparency = 0.65
	glass.Reflectance = 0.1

	piece(model, torso, "Fill", cylinder, Vector3.new(0.05, TANK_WIDTH - 0.16, TANK_WIDTH - 0.16), center * UPRIGHT, ORANGE)
	for i = 1, 5 do
		piece(model, torso, "Ball" .. i, ball, Vector3.one * 0.34, center, ORANGE)
	end

	for _, side in { -1, 1 } do
		piece(model, torso, "Cap", cylinder, Vector3.new(0.22, TANK_WIDTH + 0.14, TANK_WIDTH + 0.14),
			center * CFrame.new(0, side * (TANK_HEIGHT / 2 + 0.05), 0) * UPRIGHT, FRAME)
	end
	piece(model, torso, "Lamp", ball, Vector3.one * 0.26, center * CFrame.new(0, TANK_HEIGHT / 2 + 0.26, 0), ORANGE).Material =
		Enum.Material.Neon
	piece(model, torso, "HosePort", cylinder, Vector3.new(0.4, 0.46, 0.46),
		center * CFrame.new(TANK_WIDTH / 2, -TANK_HEIGHT / 2 + 0.15, 0), METAL)

	model.Parent = character
	return model
end

function BackpackModel.update(character: Model, fraction: number, itemColor: Color3)
	local torso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
	if not torso then
		return
	end
	local f = math.clamp(fraction, 0, 1)
	local model = (character:FindFirstChild(NAME) :: Model?) or build(character, torso)

	local glass = model:FindFirstChild("Glass") :: BasePart
	local glassWeld = glass:FindFirstChildOfClass("Weld") :: Weld
	local center = glassWeld.C0 * UPRIGHT:Inverse()

	local function move(name: string, offset: CFrame): BasePart
		local part = model:FindFirstChild(name) :: BasePart
		(part:FindFirstChildOfClass("Weld") :: Weld).C0 = offset
		return part
	end

	local height = math.max(0.05, f * (TANK_HEIGHT - 0.2))
	local bottom = -TANK_HEIGHT / 2 + 0.05
	local fill = move("Fill", center * CFrame.new(0, bottom + height / 2, 0) * UPRIGHT)
	fill.Size = Vector3.new(height, TANK_WIDTH - 0.16, TANK_WIDTH - 0.16)
	fill.Color = itemColor
	fill.Transparency = if f <= 0 then 1 else 0

	-- bolinhas soltas em cima do que já encheu
	for i = 1, 5 do
		local angle = i * math.rad(72)
		local part = move("Ball" .. i, center * CFrame.new(math.cos(angle) * 0.28, bottom + height + 0.06 * (i % 2), math.sin(angle) * 0.28))
		part.Color = itemColor:Lerp(Color3.new(1, 1, 1), 0.07 * i)
		part.Transparency = if f <= 0 then 1 else 0
	end

	local lamp = model:FindFirstChild("Lamp") :: BasePart
	lamp.Color = if f >= 1 then RED else Color3.fromRGB(90, 255, 160)
end

return BackpackModel
