--!strict
-- Rastro comprado na loja: criado no servidor, então todo mundo vê.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)

local TrailModel = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function colors(id: string, item: any): ColorSequence
	if id ~= "TrailRainbow" then
		return ColorSequence.new(rgb(item.Body), rgb(item.Hose))
	end
	local points = {}
	for i = 0, 6 do
		table.insert(points, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i / 7) % 1, 0.85, 1)))
	end
	return ColorSequence.new(points)
end

function TrailModel.apply(character: Model, id: string)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local current = root:FindFirstChild("ShopTrail")
	if current and current:GetAttribute("Id") == id then
		return
	end
	for _, child in root:GetChildren() do
		if child.Name == "ShopTrail" or child.Name == "TrailTop" or child.Name == "TrailBottom" then
			child:Destroy()
		end
	end
	local item = nil
	for _, cosmetic in Game.Cosmetics do
		if cosmetic.Id == id then
			item = cosmetic
		end
	end
	if not item or id == "TrailNone" then
		return
	end

	local top = Instance.new("Attachment")
	top.Name = "TrailTop"
	top.Position = Vector3.new(0, 0.9, 0.6)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Name = "TrailBottom"
	bottom.Position = Vector3.new(0, -2, 0.6)
	bottom.Parent = root

	local trail = Instance.new("Trail")
	trail.Name = "ShopTrail"
	trail:SetAttribute("Id", id)
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = colors(id, item)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.WidthScale = NumberSequence.new(1, 0.2)
	trail.Lifetime = 0.7
	trail.LightEmission = 0.6
	trail.Parent = root
end

return TrailModel
