-- O que cada prévia monta. EXPORT("nome|x,y,z") fecha um quadro (x,y,z = direção da câmera).
SCENES = {}

function SCENES.pets()
	for _, pet in Game.Pets.List do
		PetModels.create(pet.Id .. ":0", Instance.new("Model"))
		EXPORT(pet.Id)
	end
end

function SCENES.tiers()
	for _, key in { "Patinho:1", "Polvo:2", "Dragão:1" } do
		PetModels.create(key, Instance.new("Model"))
		EXPORT(key)
	end
	for _, egg in Game.Pets.Eggs do
		PetModels.egg(egg)
		EXPORT("Ovo " .. egg.Id)
	end
end

local function yardAt(u, v)
	return CFrame.new(u, 0, Game.Base.Depth / 2 - v)
end

function wholeBase(level, stage)
	local cfg = Game.Base
	local model = Instance.new("Model")
	local spots = {}
	for _, def in cfg.Buildings do
		table.insert(spots, def.Spot)
	end
	local yard = BaseYard.build(model, yardAt, cfg.Width, cfg.Depth, spots, cfg.BankSpot)
	BaseYard.paint(yard, Color3.fromRGB(cfg.Colors[1][1], cfg.Colors[1][2], cfg.Colors[1][3]))
	for i, def in cfg.Buildings do
		local lot = yardAt(def.Spot[1], def.Spot[2])
		local mine = if level == "mix" then (if i <= 3 then 1 else 0) else level
		if mine > 0 then
			BaseModels.build(model, def.Id, mine, lot)
		else
			BaseYard.site(model, lot)
		end
	end
	BaseYard.decorate(model, yardAt, cfg.Width, cfg.Depth, stage)
end

function SCENES.base()
	wholeBase("mix", 0)
	EXPORT("inicio|0.35,0.75,1")
	wholeBase(3, 5)
	EXPORT("completa|0.35,0.75,1")
end

function SCENES.buildings()
	for _, level in { 1, 3 } do
		for _, def in Game.Base.Buildings do
			BaseModels.build(Instance.new("Model"), def.Id, level, CFrame.new())
			EXPORT(def.Id .. " " .. level .. "|0.55,0.45,1")
		end
	end
end

function SCENES.props()
	local P = Scenery._props
	local draw = {
		{ "palmeira", function(m) P.palm(m, 0, 0, Random.new(3)) end },
		{ "arvore", function(m) P.tree(m, 0, 0, Random.new(3)) end },
		{ "arbusto", function(m) P.bush(m, 0, 0, Random.new(3)) end },
		{ "guarda-sol", function(m) P.umbrella(m, 0, 0, Color3.fromRGB(230, 80, 80)) end },
		{ "poste", function(m) P.lamp(m, 0, 0) end },
		{ "banco", function(m) P.bench(m, CFrame.new()) end },
		{ "floreira", function(m) P.planter(m, 0, 0, Random.new(3)) end },
		{ "chafariz", function(m) P.fountain(m, 0, 0) end },
		{ "barraca de venda", function(m) Scenery.stall(m, 0, 0, 12) end },
	}
	for _, entry in draw do
		entry[2](Instance.new("Model"))
		EXPORT(entry[1] .. "|0.55,0.45,1")
	end
end
