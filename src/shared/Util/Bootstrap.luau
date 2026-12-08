--!strict
-- Carrega todos os ModuleScripts de um container em ordem alfabética.
-- Contrato de cada módulo: opcionalmente :Init() (sem yield, sem usar outros serviços em uso)
-- e :Start() (pode yield; roda em thread própria). Falhas são logadas e isoladas.

local Logger = require(script.Parent.Logger)

local log = Logger.new("Bootstrap")

type Loaded = { name: string, module: any }

local Bootstrap = {}

function Bootstrap.run(container: Instance, label: string)
	local children = container:GetChildren()
	table.sort(children, function(a, b)
		return a.Name < b.Name
	end)

	local loaded: { Loaded } = {}
	for _, child in children do
		if child:IsA("ModuleScript") then
			local ok, result = pcall(require, child)
			if ok then
				table.insert(loaded, { name = child.Name, module = result })
			else
				log:error(string.format("%s: falha ao carregar %s: %s", label, child.Name, tostring(result)))
			end
		end
	end

	for _, entry in loaded do
		if type(entry.module) == "table" and type(entry.module.Init) == "function" then
			local ok, err = pcall(entry.module.Init, entry.module)
			if not ok then
				log:error(string.format("%s: Init falhou em %s: %s", label, entry.name, tostring(err)))
			end
		end
	end

	for _, entry in loaded do
		if type(entry.module) == "table" and type(entry.module.Start) == "function" then
			task.spawn(function()
				local ok, err = pcall(entry.module.Start, entry.module)
				if not ok then
					log:error(string.format("%s: Start falhou em %s: %s", label, entry.name, tostring(err)))
				end
			end)
		end
	end

	log:info(string.format("%s: %d módulos carregados", label, #loaded))
end

return Bootstrap
