--!strict
-- Runner mínimo para lógica pura. Execução: luau tests/run.luau

local failures = 0
local total = 0

local function test(name: string, fn: () -> ())
	total += 1
	local ok, err = pcall(fn)
	if ok then
		print("PASS " .. name)
	else
		failures += 1
		print("FAIL " .. name .. ": " .. tostring(err))
	end
end

local suites: { (test: (string, () -> ()) -> ()) -> () } = {
	require("./suites/Pool"),
	require("./suites/Game"),
	require("./suites/Persistence"),
	require("./suites/Experience"),
	require("./suites/Competition"),
	require("./suites/Pets"),
	require("./suites/Shop"),
	require("./suites/Plots"),
	require("./suites/Slide"),
	require("./suites/Meta"),
	require("./suites/Statues"),
	require("./suites/Tutorial"),
	require("./suites/Mutations"),
	require("./suites/Social"),
	require("./suites/Rebirth"),
	require("./suites/Trade"),
	require("./suites/Index"),
	require("./suites/SeasonPass"),
	require("./suites/Pacing"),
	require("./suites/Decor"),
	require("./suites/Remotes"),
}

for _, suite in suites do
	suite(test)
end

print(string.format("%d testes, %d falhas", total, failures))
if failures > 0 then
	error("testes falharam")
end
