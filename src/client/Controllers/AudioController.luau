--!strict
-- Música de fundo, efeitos a partir do que o servidor avisa e a janela de ajustes de som.
-- Os volumes (0 a 10) vêm do perfil na entrada e são mandados de volta quando o jogador muda.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Audio = require(ReplicatedStorage.Shared.Config.Audio)
local Net = require(ReplicatedStorage.Shared.Net)
local UI = require(script.Parent.Parent.Lib.UI)

local AudioController = {}

local volumes = { music = 5, sfx = 8 }
local music = Instance.new("Sound")

-- Loop de sucção: um Sound contínuo cujo pitch/volume seguem a taxa de coleta do próprio
-- jogador. A taxa é estimada pelos PoolDelta recebidos (cada um é uma pegada do servidor) e
-- decai sozinha quando a coleta para; o som só toca enquanto o atributo "Sucking" está ligado.
local suctionSound: Sound? = nil
local suctionRate = 0 -- pegadas por segundo (suavizado)
-- Teto em regime permanente: com +1 por pegada e decaimento x0.75 a cada 0.1s, 5 pegadas/s
-- (uma por tick do servidor) estabilizam a taxa em 1.5; é esse valor que dá força máxima.
local SUCTION_MAX_RATE = 1.5

local function applyMusic()
	music.Volume = Audio.Music.Volume * volumes.music / 10
end

local function updateSuction()
	local cue = Audio.Cues.Suction
	if not cue then
		return
	end
	local sucking = Players.LocalPlayer:GetAttribute("Sucking") == true
	local strength = math.clamp(suctionRate / SUCTION_MAX_RATE, 0, 1)
	if not sucking or strength <= 0.05 or volumes.sfx <= 0 then
		if suctionSound then
			suctionSound:Stop()
		end
		return
	end
	if not suctionSound then
		local sound = Instance.new("Sound")
		sound.Name = "Suction"
		sound.SoundId = cue.Id
		sound.Looped = true
		sound.Parent = SoundService
		suctionSound = sound
	end
	-- pitch/volume sobem com a taxa: mais rápido = sucção mais aguda e mais alta
	suctionSound.PlaybackSpeed = 0.7 + 0.6 * strength
	suctionSound.Volume = cue.Volume * (0.3 + 0.7 * strength) * volumes.sfx / 8 -- 8 é o padrão
	if not suctionSound.IsPlaying then
		suctionSound:Play()
	end
end

local function play(name: string, pitch: number?)
	local cue = Audio.Cues[name]
	if volumes.sfx <= 0 or not cue or cue.Loop then -- loops são gerenciados à parte
		return
	end
	for i, note in cue.Notes do
		task.delay((i - 1) * cue.Gap, function()
			local sound = Instance.new("Sound")
			sound.SoundId = cue.Id
			sound.Volume = cue.Volume * volumes.sfx / 8 -- 8 é o padrão
			sound.PlaybackSpeed = note * (pitch or 1)
			sound.Parent = SoundService
			sound:Play()
			Debris:AddItem(sound, 4)
		end)
	end
end

-- Toca as músicas em sequência; se uma não carregar, passa para a próxima.
local function playlist()
	music.Name = "Music"
	music.Parent = SoundService
	applyMusic()
	local index = 0
	while #Audio.Music.Tracks > 0 do
		index = index % #Audio.Music.Tracks + 1
		music.SoundId = Audio.Music.Tracks[index]
		music.TimePosition = 0
		music:Play()
		local waited = 0
		while not music.IsLoaded and waited < 15 do
			waited += task.wait(0.5)
		end
		if music.IsLoaded then
			music.Ended:Wait()
		end
		task.wait(1)
	end
end

local function settingsWindow(): () -> ()
	local C = UI.Colors
	local window = UI.modal("Settings", "⚙ Som", 420, 240, C.purple)
	UI.menuButton(6, "⚙", "Som", C.purple, window.toggle)

	local redraws: { () -> () } = {}
	local function render()
		for _, redraw in redraws do
			redraw()
		end
	end

	local function row(y: number, key: "music" | "sfx", icon: string, caption: string)
		local card = UI.frame(window.body, UDim2.new(1, 0, 0, 66), UDim2.fromOffset(0, y))
		local name = UI.label(card, UDim2.fromOffset(200, 24), UDim2.fromOffset(12, 6), 17, C.ink, UI.Title)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Text = icon .. "  " .. caption

		local last = if key == "music" then 5 else 8 -- volume para onde volta ao religar
		local toggle: TextButton
		local segments: { TextButton } = {}
		local function set(value: number)
			volumes[key] = value
			if value > 0 then
				last = value
			end
			applyMusic()
			render()
			Net.FireServer("SetSettings", volumes.music, volumes.sfx)
		end
		toggle = UI.button(card, UDim2.fromOffset(100, 26), UDim2.new(1, -110, 0, 6), C.green, function()
			set(if volumes[key] > 0 then 0 else last)
		end)
		toggle.TextSize = 14
		for i = 1, 10 do
			local segment = UI.button(card, UDim2.new(0.1, -5, 0, 22), UDim2.new((i - 1) * 0.1, 6 - i, 0, 36), C.gray, function()
				set(i)
			end)
			segments[i] = segment
		end
		table.insert(redraws, function()
			local value = volumes[key]
			toggle.Text = if value > 0 then "Ligado" else "Desligado"
			toggle.BackgroundColor3 = if value > 0 then C.green else C.red
			for i, segment in segments do
				segment.BackgroundColor3 = if i <= value then C.aqua else C.gray
			end
		end)
	end

	row(0, "music", "🎵", "Música")
	row(76, "sfx", "🔊", "Efeitos")
	render()
	return render
end

function AudioController.Start()
	local render = settingsWindow()
	task.spawn(playlist)

	local lastPop = 0
	Net.OnClientEvent("PoolDelta", function(_, fromPets: boolean)
		local now = os.clock()
		if not fromPets then
			suctionRate += 1 -- cada PoolDelta próprio é uma pegada: alimenta o loop de sucção
		end
		if not fromPets and now - lastPop >= Audio.CollectInterval then
			lastPop = now
			play("Collect", 0.9 + math.random() * 0.35)
		end
	end)

	-- Decai a taxa estimada e reavalia o loop de sucção 10x por segundo.
	task.spawn(function()
		while true do
			task.wait(0.1)
			suctionRate *= 0.75
			updateSuction()
		end
	end)
	Players.LocalPlayer:GetAttributeChangedSignal("Sucking"):Connect(updateSuction)

	local wasFull = false
	local loaded = false
	Net.OnClientEvent("State", function(s: any)
		if not loaded then -- só na entrada: depois quem manda é a janela de ajustes
			loaded = true
			volumes.music, volumes.sfx = s.music, s.sfx
			applyMusic()
			render()
		end
		local full = s.carried >= s.stats.Backpack
		if full and not wasFull then
			play("Full")
		end
		wasFull = full
	end)

	Net.OnClientEvent("Notice", function(kind: string)
		play(kind)
	end)
end

return AudioController
