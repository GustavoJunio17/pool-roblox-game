--!strict
local Config = require("../../src/shared/Config/Game")
local Slide = require("../../src/shared/Logic/Slide")

local spec = Config.World.Slide

return function(test: (string, () -> ()) -> ())
	test("toboágua desce do topo até a bacia", function()
		local _, top = Slide.point(spec, 0)
		local _, bottom = Slide.point(spec, 1)
		assert(math.abs(top - spec.Height) < 1e-6 and math.abs(bottom - spec.Bottom) < 1e-6)
		assert(Slide.length(spec) > spec.Radius * spec.Sweep)
	end)

	test("quem está em cima é achado no ponto certo, mesmo com voltas empilhadas", function()
		for _, t in { 0, 0.1, 0.35, 0.6, 0.9 } do
			local x, y, z = Slide.point(spec, t)
			local found = Slide.locate(spec, x, y + 3, z)
			assert(found and math.abs(found - t) < 0.02, "t=" .. t)
		end
	end)

	test("no chão, na cabana ou na escada ninguém escorrega", function()
		assert(Slide.locate(spec, spec.X, 36, spec.Z) == nil)
		assert(Slide.locate(spec, spec.X - 7.5, 20, spec.Z) == nil)
		local x, _, z = Slide.point(spec, 0.5)
		assert(Slide.locate(spec, x, 3, z) == nil)
	end)
end
