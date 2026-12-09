--!strict
-- Passe da temporada (v0.19.0): janela com as trilhas grátis e premium, barra de
-- progresso e botões de resgate. O cliente só MOSTRA e PEDE: quem decide se o tier
-- pode ser resgatado é o servidor (ver SeasonPassService).
--
-- Nomes de remotes (constantes locais: o coordenador registra em Remotes.luau):
--   ClaimPassTier (cliente -> servidor): (tier, track)
--   PassState (servidor -> cliente): snapshot do passe
--
-- A compra do passe premium usa o mesmo caminho da Loja: PromptGamePassPurchase com
-- o GamePassId de Game.Shop.Passes ("SeasonPass"). Enquanto o ID for 0, o botão
-- mostra "Em breve" — exatamente como os outros passes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Game = require(ReplicatedStorage.Shared.Config.Game)
local Net = require(ReplicatedStorage.Shared.Net)
local UI = require(script.Parent.Parent.Lib.UI)

local SeasonPassController = {}

local C = UI.Colors

local REMOTE_CLAIM = "ClaimPassTier"
local REMOTE_STATE = "PassState"

local GRADE_NAMES = { "", "Dourado", "Arco-íris" }

local function rewardText(reward: any): string
	if not reward then
		return ""
	end
	if reward.pet then
		local id, tier = string.match(reward.pet, "^(.+):(%d+)$")
		local grade = GRADE_NAMES[(tonumber(tier) or 0) + 1] or ""
		local name = if grade ~= "" then string.format("%s %s", id or reward.pet, grade) else (id or reward.pet)
		return "Pet " .. name
	end
	return string.format("%d gemas", reward.gems or 0)
end

local function seasonPassDef(): any?
	for _, pass in Game.Shop.Passes do
		if pass.Id == "SeasonPass" then
			return pass
		end
	end
	return nil
end

type TierRow = {
	frame: Frame,
	title: TextLabel,
	xpLabel: TextLabel,
	freeLabel: TextLabel,
	premiumLabel: TextLabel,
	freeClaim: TextButton,
	premiumClaim: TextButton,
}

function SeasonPassController.Start()
	local player = Players.LocalPlayer
	local window = UI.modal("SeasonPass", "Passe da Temporada", 560, 76 + 118 + 10 * 64, C.gold, "star")
	local notify = UI.menuButton(9, "star", "Passe", C.gold, window.toggle)
	local body = window.body

	-- Cabeçalho: nome da temporada, dias restantes e progresso até o próximo tier.
	local seasonLabel = UI.label(body, UDim2.new(1, -16, 0, 24), UDim2.fromOffset(8, 6), 17, C.ink, UI.Title)
	UI.fitText(seasonLabel, 13)
	local daysLabel = UI.label(body, UDim2.new(1, -16, 0, 20), UDim2.fromOffset(8, 30), 14, C.muted)
	UI.fitText(daysLabel, 11)
	local bar = UI.bar(body, UDim2.new(1, -16, 0, 24), UDim2.fromOffset(8, 54), C.gold, "star")
	local buyPass = UI.button(body, UDim2.new(1, -16, 0, 40), UDim2.fromOffset(8, 86), C.gray, function()
		local def = seasonPassDef()
		if def and def.GamePassId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, def.GamePassId)
		end
	end)
	buyPass.TextSize = 17
	UI.fitText(buyPass, 12)

	-- Lista dos tiers (rola; no celular a janela usa a mesma escala dos outros modais).
	local list = UI.scroll(body, UDim2.new(1, 0, 1, -132), UDim2.fromOffset(0, 132))
	local rows: { TierRow } = {}
	for i = 1, 10 do
		local row = UI.frame(list, UDim2.new(1, 0, 0, 56), UDim2.fromOffset(0, (i - 1) * 64), C.card, 14)
		UI.stroke(row, C.line, 1.5)
		local title = UI.label(row, UDim2.fromOffset(64, 24), UDim2.fromOffset(10, 6), 16, C.ink, UI.Title)
		title.Text = "Tier " .. i
		title.TextXAlignment = Enum.TextXAlignment.Left
		UI.fitText(title, 12)
		local xpLabel = UI.label(row, UDim2.fromOffset(64, 18), UDim2.fromOffset(10, 30), 12, C.muted)
		xpLabel.TextXAlignment = Enum.TextXAlignment.Left
		UI.fitText(xpLabel, 10)
		local freeLabel = UI.label(row, UDim2.new(0, 150, 0, 24), UDim2.fromOffset(80, 6), 14, C.ink)
		freeLabel.TextXAlignment = Enum.TextXAlignment.Left
		UI.fitText(freeLabel, 11)
		local premiumLabel = UI.label(row, UDim2.new(0, 150, 0, 24), UDim2.fromOffset(80, 30), 14, C.gold)
		premiumLabel.TextXAlignment = Enum.TextXAlignment.Left
		UI.fitText(premiumLabel, 11)
		local freeClaim
		freeClaim = UI.button(row, UDim2.fromOffset(86, 34), UDim2.new(1, -326, 0, 11), C.gray, function()
			UI.pulse(row)
			UI.flash(freeClaim)
			Net.FireServer(REMOTE_CLAIM, i, "free")
		end)
		freeClaim.TextSize = 14
		UI.fitText(freeClaim, 10)
		local premiumClaim
		premiumClaim = UI.button(row, UDim2.fromOffset(86, 34), UDim2.new(1, -232, 0, 11), C.gray, function()
			UI.pulse(row)
			UI.flash(premiumClaim)
			Net.FireServer(REMOTE_CLAIM, i, "premium")
		end)
		premiumClaim.TextSize = 14
		UI.fitText(premiumClaim, 10)
		rows[i] = {
			frame = row,
			title = title,
			xpLabel = xpLabel,
			freeLabel = freeLabel,
			premiumLabel = premiumLabel,
			freeClaim = freeClaim,
			premiumClaim = premiumClaim,
		}
		-- o XP de cada tier só chega com o primeiro PassState; o rótulo é preenchido lá
		xpLabel.Text = ""
	end

	local function renderClaim(button: TextButton, claimable: boolean, claimed: boolean, reached: boolean, lockedText: string)
		if claimed then
			button.Text = "✓ Pegou"
			UI.setAfford(button, false, C.gray)
		elseif claimable then
			button.Text = "Pegar"
			UI.setAfford(button, true, C.green)
		elseif not reached then
			button.Text = "Falta XP"
			UI.setAfford(button, false, C.gray)
		else
			button.Text = lockedText
			UI.setAfford(button, false, C.gray)
		end
	end

	local lastSnapshot: any = nil
	local function render(snapshot: any)
		lastSnapshot = snapshot
		seasonLabel.Text = snapshot.seasonName or "Passe da Temporada"
		local days = math.ceil((snapshot.timeLeft or 0) / 86400)
		if snapshot.status == "ended" then
			daysLabel.Text = "Temporada encerrada — as recompensas não resgatadas expiraram"
		elseif snapshot.status == "upcoming" then
			daysLabel.Text = "A temporada ainda não começou"
		else
			daysLabel.Text = string.format("Faltam %d dia(s) · Tier %d de 10", days, snapshot.tier)
		end
		local needed = snapshot.xpForNext or 0
		if needed > 0 then
			bar((snapshot.xpIntoTier or 0) / ((snapshot.xpIntoTier or 0) + needed),
				string.format("%d / %d XP para o próximo tier", snapshot.xpIntoTier or 0, (snapshot.xpIntoTier or 0) + needed))
		else
			bar(1, string.format("Tier máximo · %d XP na temporada", snapshot.xp or 0))
		end

		-- Botão do passe premium: "Em breve" enquanto não houver GamePassId, como na Loja.
		local def = seasonPassDef()
		if snapshot.premium then
			buyPass.Text = "✓ Passe Premium ativo nesta temporada"
			UI.setAfford(buyPass, false, C.gold)
		elseif not def or def.GamePassId <= 0 then
			buyPass.Text = "Passe Premium — Em breve"
			UI.setAfford(buyPass, false, C.gray)
		else
			buyPass.Text = string.format("Passe Premium — %d R$ (vale só nesta temporada)", def.Price)
			UI.setAfford(buyPass, true, C.gold)
		end

		local anyClaimable = false
		for _, entry in snapshot.tiers do
			local row = rows[entry.tier]
			if row then
				row.freeLabel.Text = "Grátis: " .. rewardText(entry.free)
				row.premiumLabel.Text = "Premium: " .. rewardText(entry.premium)
				row.xpLabel.Text = string.format("%d XP", entry.xp)
				renderClaim(row.freeClaim, entry.freeClaimable, entry.freeClaimed, entry.reached, "Falta XP")
				renderClaim(row.premiumClaim, entry.premiumClaimable, entry.premiumClaimed, entry.reached,
					if snapshot.premium then "Falta XP" else "Premium")
				anyClaimable = anyClaimable or entry.freeClaimable or entry.premiumClaimable
			end
		end
		notify(anyClaimable)
	end

	Net.OnClientEvent(REMOTE_STATE, render)

	-- O State também avisa que o passe premium chegou (a posse vive em s.passes):
	-- sem um PassState novo, o botão de compra ficaria desatualizado.
	Net.OnClientEvent("State", function(s: any)
		if lastSnapshot and s.passes then
			local has = s.passes.SeasonPass == true
			if has ~= lastSnapshot.premium then
				lastSnapshot.premium = has
				render(lastSnapshot)
			end
		end
	end)

	Net.OnClientEvent("Notice", function(kind: string, detail: any)
		if kind == "PassClaimed" and type(detail) == "table" then
			-- o servidor já mandou o PassState novo junto; só confirma na tela
			window.open()
		end
	end)
end

return SeasonPassController
