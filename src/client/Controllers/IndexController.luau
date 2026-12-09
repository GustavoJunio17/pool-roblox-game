--!strict
-- Janela do índice de coleção / bestiário (v0.19.0): pets por grau e Brilhante,
-- variantes de bolinha, temas, formatos, % geral, selos e a lista do que falta
-- com onde conseguir. Só mostra: o servidor marca as descobertas (ver DOCS.md);
-- o que dá para derivar do perfil (pets que ainda tem, tema atual, fase 1
-- limpa) aparece sozinho. Segue o PetController (modal + abas + cartões com
-- ViewportFrame); no celular são só listas e cartões, sem animação por quadro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local IndexRules = require(ReplicatedStorage.Shared.Logic.IndexRules)
local PoolShapes = require(ReplicatedStorage.Shared.Logic.PoolShapes)
local Net = require(ReplicatedStorage.Shared.Net)
local PetModels = require(script.Parent.Parent.Lib.PetModels)
local UI = require(script.Parent.Parent.Lib.UI)

local IndexController = {}

local C = UI.Colors
local Index = IndexRules.new(Game, PoolShapes)

-- O índice do perfil (s.index, salvo pelo servidor) + o que dá para derivar
-- do estado atual. Sem s.index (antes da fiação), só a derivação.
local function buildIndex(s: any): any
	local idx = Index.restore(s.index)
	Index.derive(idx, { pets = s.pets, phase = s.phase, rebirths = s.rebirths, bestTime = s.bestTime })
	return idx
end

local function firstEgg(id: string): string
	for _, egg in Game.Pets.Eggs do
		for _, option in egg.Pets do
			if option.Id == id then
				return string.format("Ovo %s · %d%%", egg.Id, option.Chance)
			end
		end
	end
	return "Ovo"
end

local function petsPage(page: Frame): (any) -> ()
	local grid = UI.scroll(page, UDim2.new(1, 0, 1, 0), UDim2.new(), UDim2.fromOffset(104, 132))
	local cards: { Instance } = {}

	local function render(idx: any)
		for _, card in cards do
			card:Destroy()
		end
		table.clear(cards)
		for i, pet in Game.Pets.List do
			local bestTier = -1
			for tier = 0, #Game.Pets.Tiers - 1 do
				if idx.pets[pet.Id .. ":" .. tier] then
					bestTier = tier
				end
			end
			local found = bestTier >= 0
			local shiny = idx.shiny[pet.Id] == true
			local card = UI.frame(grid, UDim2.new(), UDim2.new(),
				if found then C.card else Color3.fromRGB(215, 222, 238), 12)
			card.LayoutOrder = i
			UI.stroke(card, if shiny then C.gold else C.line, if shiny then 3 else 1.5)
			if found then
				local key = pet.Id .. ":" .. bestTier .. (if shiny then "*" else "")
				local _, show = PetModels.viewport(card, UDim2.new(1, 0, 0, 80), UDim2.fromOffset(0, 4))
				local holder = Instance.new("Model")
				show(PetModels.create(key, holder))
			else
				local q = UI.outlined(card, UDim2.new(1, 0, 0, 80), UDim2.fromOffset(0, 4), 44)
				q.Text = "?"
			end
			local rarityColor = PetModels.RarityColors[pet.Rarity] or C.ink
			local title = UI.label(card, UDim2.new(1, -6, 0, 28), UDim2.fromOffset(3, 84), 12,
				if found then rarityColor else C.muted, UI.Title)
			title.TextWrapped = true
			UI.fitText(title, 9)
			title.Text = pet.Id
			local marks = ""
			for tier = 0, #Game.Pets.Tiers - 1 do
				if idx.pets[pet.Id .. ":" .. tier] then
					marks = marks .. "●"
				else
					marks = marks .. "○"
				end
			end
			if shiny then
				marks = marks .. " ✦"
			end
			local info = UI.label(card, UDim2.new(1, -6, 0, 16), UDim2.fromOffset(3, 114), 13,
				if found then C.ink else C.muted)
			info.Text = if found then marks else firstEgg(pet.Id)
			UI.fitText(info, 10)
			table.insert(cards, card)
		end
	end

	return render
end

local function row(parent: Instance, order: number, height: number): Frame
	local f = UI.frame(parent, UDim2.new(1, -4, 0, height), UDim2.new(), C.card, 12)
	f.LayoutOrder = order
	UI.stroke(f, C.line, 1.5)
	return f
end

local function rowTexts(f: Frame, title: string, status: string, statusColor: Color3, source: string)
	local name = UI.label(f, UDim2.new(1, -110, 0, 22), UDim2.fromOffset(8, 4), 16, C.ink, UI.Title)
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = title
	UI.fitText(name, 12)
	local state = UI.label(f, UDim2.fromOffset(96, 22), UDim2.new(1, -104, 0, 4), 13, statusColor, UI.Title)
	state.TextXAlignment = Enum.TextXAlignment.Right
	state.Text = status
	UI.fitText(state, 10)
	local from = UI.label(f, UDim2.new(1, -16, 0, 28), UDim2.fromOffset(8, 26), 12, C.muted)
	from.TextXAlignment = Enum.TextXAlignment.Left
	from.TextWrapped = true
	from.Text = source
	UI.fitText(from, 10)
end

local function variantsPage(page: Frame): (any) -> ()
	local list = UI.scroll(page, UDim2.new(1, 0, 1, 0), UDim2.new())

	local function render(idx: any)
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local order = 0
		for _, v in Game.Mutations.Variants do
			order += 1
			local got = idx.variants[v.Id] == true
			local f = row(list, order, 58)
			rowTexts(f, v.Id .. " · x" .. v.Mult, if got then "✓ coletado" else "Falta",
				if got then C.green else C.muted,
				if v.Id == "Festiva" then "Só durante eventos — 2 células por evento"
				elseif v.Chance > 0 then string.format("Célula mutada em qualquer piscina (~%s%% das células)", (string.gsub(string.format("%g", v.Chance * 100), "%.", ",")))
				else "Célula mutada em qualquer piscina")
		end
		order += 1
		local shinyRow = row(list, order, 58)
		rowTexts(shinyRow, "Brilhante · x1,5", string.format("%d/9", Index.counts(idx).shiny.found),
			C.gold, "Pet Brilhante: ~1% ao chocar um ovo; nunca está à venda")
	end

	return render
end

local function themesPage(page: Frame): (any) -> ()
	local list = UI.scroll(page, UDim2.new(1, 0, 1, 0), UDim2.new())

	local function render(idx: any)
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for i, theme in Game.Themes do
			local seen = idx.themes[theme.Name] == true
			local badge = idx.themesCleared[theme.Name] == true
			local f = row(list, i, 58)
			rowTexts(f, theme.Name, if badge then "Selo ✓" elseif seen then "Visto" else "Falta",
				if badge then C.gold elseif seen then C.green else C.muted,
				if badge then "Piscina limpa neste tema"
				else string.format("Fase %d, %d, %d... (ciclo de %d temas)", i, i + #Game.Themes, i + 2 * #Game.Themes, #Game.Themes))
		end
	end

	return render
end

local function formatsPage(page: Frame): (any) -> ()
	local list = UI.scroll(page, UDim2.new(1, 0, 1, 0), UDim2.new())

	local function render(idx: any)
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		for i, shape in PoolShapes.list() do
			local got = idx.formats[shape] == true
			local f = row(list, i, 58)
			rowTexts(f, "Piscina " .. shape, if got then "Limpo ✓" else "Falta",
				if got then C.green else C.muted, Index.formatSource(shape))
		end
	end

	return render
end

local function missingPage(page: Frame): (any) -> ()
	local list = UI.scroll(page, UDim2.new(1, 0, 1, 0), UDim2.new())
	local done = UI.label(page, UDim2.new(1, 0, 0, 60), UDim2.new(), 20, C.green, UI.Title)
	done.TextWrapped = true
	done.Text = "Coleção completa! ★"
	done.Visible = false

	local function render(idx: any)
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local missing = Index.missing(idx)
		done.Visible = #missing == 0
		list.Visible = #missing > 0
		for i, entry in missing do
			local f = row(list, i, 58)
			rowTexts(f, entry.label, entry.category, C.muted, entry.source)
		end
	end

	return render
end

local function indexWindow()
	local window = UI.modal("Index", "Coleção", 640, 480, C.gold, "star")
	local _notify = UI.menuButton(10, "star", "Coleção", C.gold, window.toggle)

	local header = UI.group(window.body, UDim2.new(1, 0, 0, 40), UDim2.new())
	local overallBar = UI.bar(header, UDim2.new(1, 0, 0, 24), UDim2.new(), C.gold, "star")
	local badges = UI.label(header, UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, 26), 12, C.muted)
	UI.fitText(badges, 10)

	local holder = UI.group(window.body, UDim2.new(1, 0, 1, -48), UDim2.fromOffset(0, 44))
	local pages = UI.tabs(holder, { "Pets", "Variantes", "Temas", "Formatos", "Faltando" }, C.gold)
	local renderPets = petsPage(pages[1])
	local renderVariants = variantsPage(pages[2])
	local renderThemes = themesPage(pages[3])
	local renderFormats = formatsPage(pages[4])
	local renderMissing = missingPage(pages[5])

	local latest: any = nil
	local signature = ""

	local function render()
		if not latest then
			return
		end
		local idx = buildIndex(latest)
		local c = Index.counts(idx)
		local b = Index.badges(idx)
		local themeBadges = 0
		for _, earned in b.themes do
			if earned then
				themeBadges += 1
			end
		end
		local milestones = 0
		for _, m in b.milestones do
			if m.earned then
				milestones += 1
			end
		end
		local now = string.format("%d/%d/%d/%d", c.total.found, c.pct, #Index.missing(idx), themeBadges)
		if now == signature then
			return
		end
		signature = now
		overallBar(c.pct / 100, string.format("%d%% — %d/%d", c.pct, c.total.found, c.total.total))
		badges.Text = string.format("Selos de tema: %d/7 · Marcos: %d/4", themeBadges, milestones)
		renderPets(idx)
		renderVariants(idx)
		renderThemes(idx)
		renderFormats(idx)
		renderMissing(idx)
	end

	Net.OnClientEvent("State", function(s: any)
		latest = s
		if window.isOpen() then
			render()
		end
	end)
	-- fechada, a coleção não é desenhada; desenha ao abrir
	task.spawn(function()
		local open = false
		while true do
			if window.isOpen() ~= open then
				open = window.isOpen()
				if open and latest then
					render()
				end
			end
			task.wait(0.1)
		end
	end)
end

function IndexController.Start()
	indexWindow()
end

return IndexController
