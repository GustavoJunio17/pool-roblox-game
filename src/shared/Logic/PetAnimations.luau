--!strict
-- Animações dos pets, uma por espécie. Puro (só números, sem CFrame nem `game`),
-- para rodar nos testes puros como PetRules e StatueRules.
--
-- Por que o modelo inteiro, e não peça por peça: os pets são montados por código
-- em PetModels com peças Anchored e sem rig (D-019). Não há asa, rabo ou tentáculo
-- com nome para girar sozinho — remontar os 9 modelos com welds seria outro projeto.
-- Então cada espécie anima o modelo inteiro de um jeito próprio: balanço, inclinação,
-- giro, altura de voo e mergulho. É barato (só um CFrame por quadro) e funciona
-- igual no celular, só com amplitude menor.
--
-- Pose: offsets em studs (x/y/z) e radianos (pitch/yaw/roll), relativos ao ponto
-- de seguimento do pet. `amp` escala só a parte oscilante, nunca o `hover`.

local PetAnimations = {}

export type Pose = { x: number, y: number, z: number, pitch: number, yaw: number, roll: number }
export type Profile = {
	bobAmp: number, -- altura do balanço, em studs
	bobHz: number,
	swayAmp: number, -- vai-e-vem lateral, em studs
	swayHz: number,
	pitchAmp: number, -- graus
	pitchHz: number,
	yawAmp: number, -- graus
	yawHz: number,
	rollAmp: number, -- graus
	rollHz: number,
	hover: number, -- altura extra constante (voa / flutua alto)
	bounce: boolean, -- balanço quicado (|seno|) em vez de suave
	divePitch: number, -- graus ao mergulhar (negativo = de cabeça para baixo)
	diveRoll: number, -- graus ao mergulhar
	diveSpin: number, -- graus por segundo ao mergulhar
	trickPeriod: number, -- segundos entre um truque e outro
	trickDuration: number, -- duração do truque, em segundos
	trickY: number, -- pulo extra do truque, em studs
	trickX: number,
	trickZ: number,
	trickPitch: number, -- graus somados no truque
	trickYaw: number,
	trickRoll: number,
}

local function profile(
	bobAmp: number, bobHz: number,
	swayAmp: number, swayHz: number,
	pitchAmp: number, pitchHz: number,
	yawAmp: number, yawHz: number,
	rollAmp: number, rollHz: number,
	hover: number, bounce: boolean,
	divePitch: number, diveRoll: number, diveSpin: number,
	trickPeriod: number, trickDuration: number,
	trickY: number, trickX: number, trickZ: number,
	trickPitch: number, trickYaw: number, trickRoll: number
): Profile
	return {
		bobAmp = bobAmp, bobHz = bobHz,
		swayAmp = swayAmp, swayHz = swayHz,
		pitchAmp = pitchAmp, pitchHz = pitchHz,
		yawAmp = yawAmp, yawHz = yawHz,
		rollAmp = rollAmp, rollHz = rollHz,
		hover = hover, bounce = bounce,
		divePitch = divePitch, diveRoll = diveRoll, diveSpin = diveSpin,
		trickPeriod = trickPeriod, trickDuration = trickDuration,
		trickY = trickY, trickX = trickX, trickZ = trickZ,
		trickPitch = trickPitch, trickYaw = trickYaw, trickRoll = trickRoll,
	}
end

-- Cada linha é o jeito de andar/nadar/voar do bicho:
-- Patinho balança de um lado para o outro (waddle) e dá pulinhos de quack.
-- Peixinho nada em S, balançando o rabo (yaw), e dá um dardo para frente.
-- Caranguejo anda de lado, aos solavancos, e dá uma disparada lateral.
-- Polvo flutua devagar, pulsando, e mergulha a jato.
-- Tartaruga desliza lenta e estável, quase sem balanço, e se encolhe no truque.
-- Foca quica como bola, gira de barriga e mergulha de barriga (flop).
-- Tubarão cruza reto e firme, só com o vai-e-vem da cauda, e mergulha em dardo.
-- Baleia flutua majestosa e lenta, e mergulha em arco profundo com jato.
-- Dragão voa alto batendo asa (pitch + roll rápidos) e faz um looping.
local PROFILES: { [string]: Profile } = {
	Patinho = profile(0.18, 2.6, 0.25, 2.6, 4, 2.6, 6, 1.3, 14, 2.6, 0, false, -35, 0, 360, 7, 0.6, 0.6, 0, 0, -12, 0, 0),
	Peixinho = profile(0.10, 3.2, 0.12, 3.2, 5, 3.2, 20, 3.2, 6, 3.2, 0.2, false, -30, 0, 180, 8, 0.5, 0, 0, -1.0, 0, 0, 0),
	Caranguejo = profile(0.08, 1.8, 0.50, 1.8, 3, 1.8, 8, 0.9, 8, 1.8, 0, false, -25, 55, 0, 9, 0.5, 0, 0.9, 0, 0, 0, 0),
	Polvo = profile(0.25, 0.8, 0.15, 0.8, 8, 0.8, 10, 0.8, 10, 0.8, 0.3, false, -50, 0, 240, 9, 0.8, 0.4, 0, 0, 0, 0, 25),
	["Tartaruga"] = profile(0.06, 0.7, 0.08, 0.7, 2, 0.7, 4, 0.7, 3, 0.7, 0, false, -20, 0, 60, 11, 0.7, 0.15, 0, 0, -10, 0, 0),
	Foca = profile(0.40, 1.6, 0.18, 1.6, 10, 1.6, 8, 0.8, 12, 1.6, 0, true, -70, 0, 180, 6, 0.9, 0.7, 0, 0, 0, 0, 360),
	["Tubarão"] = profile(0.12, 1.2, 0.10, 1.2, 3, 1.2, 12, 1.2, 5, 1.2, 0.1, false, -55, 0, 90, 10, 0.5, 0, 0, -1.2, 0, 0, 0),
	Baleia = profile(0.30, 0.5, 0.12, 0.5, 6, 0.5, 5, 0.5, 4, 0.5, 0.5, false, -60, 0, 45, 12, 1.0, 0.9, 0, 0, -15, 0, 0),
	["Dragão"] = profile(0.35, 2.8, 0.20, 1.4, 16, 2.8, 10, 1.4, 14, 2.8, 0.9, false, -45, 0, 120, 8, 1.0, 0.5, 0, 0, 360, 0, 0),
}

local IDS = { "Patinho", "Peixinho", "Caranguejo", "Polvo", "Tartaruga", "Foca", "Tubarão", "Baleia", "Dragão" }

function PetAnimations.list(): { string }
	return table.clone(IDS)
end

-- Perfil da espécie; desconhecido cai no genérico (o do Patinho sem truque).
function PetAnimations.profile(id: string): Profile
	local found = PROFILES[id]
	if found then
		return found
	end
	return profile(0.15, 2, 0.15, 2, 3, 2, 5, 2, 5, 2, 0, false, -35, 0, 180, 999, 0.5, 0, 0, 0, 0, 0, 0)
end

local function wave(phase: number): number
	return math.sin(phase * math.pi * 2)
end

-- Quanto do truque já passou: 0 fora do truque, 0..1 dentro dele.
function PetAnimations.trickProgress(id: string, t: number, index: number): number
	local p = PetAnimations.profile(id)
	if p.trickPeriod <= 0 or p.trickDuration <= 0 then
		return 0
	end
	local cycle = (t + index * 2.3) % p.trickPeriod
	if cycle >= p.trickDuration then
		return 0
	end
	return cycle / p.trickDuration
end

-- Pose de seguimento no instante `t` (segundos). `index` dessincroniza os pets
-- para não balançarem todos juntos. `amp` (0..1) escala a oscilação; o hover fica.
function PetAnimations.pose(id: string, t: number, index: number, amp: number?): Pose
	local p = PetAnimations.profile(id)
	local a = amp or 1
	local phase = t + index * 1.7
	local bob = wave(phase * p.bobHz)
	if p.bounce then
		bob = math.abs(bob)
	end
	local pose: Pose = {
		x = p.swayAmp * a * wave(phase * p.swayHz),
		y = p.hover + p.bobAmp * a * bob,
		z = 0,
		pitch = math.rad(p.pitchAmp * a * wave(phase * p.pitchHz)),
		yaw = math.rad(p.yawAmp * a * wave(phase * p.yawHz)),
		roll = math.rad(p.rollAmp * a * wave(phase * p.rollHz)),
	}
	local progress = PetAnimations.trickProgress(id, t, index)
	if progress > 0 then
		local lift = math.sin(progress * math.pi)
		pose.y += p.trickY * lift
		pose.x += p.trickX * lift
		pose.z += p.trickZ * lift
		pose.pitch += math.rad(p.trickPitch * progress)
		pose.yaw += math.rad(p.trickYaw * progress)
		pose.roll += math.rad(p.trickRoll * progress)
	end
	return pose
end

-- Pose do mergulho: a idade vai de 0 até a duração do mergulho. O giro (yaw)
-- cresce com a idade — é o que faz o polvo girar a jato e a foca dar a cambalhota.
function PetAnimations.dive(id: string, age: number): Pose
	local p = PetAnimations.profile(id)
	return {
		x = 0, y = 0, z = 0,
		pitch = math.rad(p.divePitch),
		yaw = math.rad(p.diveSpin * age),
		roll = math.rad(p.diveRoll),
	}
end

return PetAnimations
