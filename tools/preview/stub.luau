-- Imitação mínima do Roblox para montar os modelos fora do Studio (só para gerar imagens de prévia).
local V = {}
V.__index = function(v, k)
	if k == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	elseif k == "Unit" then
		local m = v.Magnitude
		return Vector3.new(v.X / m, v.Y / m, v.Z / m)
	end
	return V[k]
end
local function vec(x, y, z)
	return setmetatable({ X = x, Y = y, Z = z }, V)
end
V.__add = function(a, b) return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__unm = function(a) return vec(-a.X, -a.Y, -a.Z) end
V.__mul = function(a, b)
	if type(a) == "number" then return vec(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return vec(a.X * b, a.Y * b, a.Z * b) end
	return vec(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V.__div = function(a, b) return vec(a.X / b, a.Y / b, a.Z / b) end
function V:Cross(b) return vec(self.Y * b.Z - self.Z * b.Y, self.Z * b.X - self.X * b.Z, self.X * b.Y - self.Y * b.X) end
function V:Lerp(b, t) return self + (b - self) * t end
Vector3 = { new = function(x, y, z) return vec(x or 0, y or 0, z or 0) end, one = vec(1, 1, 1), zero = vec(0, 0, 0) }
Vector2 = { new = function(x, y) return { X = x, Y = y } end }

local CF = {}
local function cframe(p, r)
	return setmetatable({ p = p, r = r }, CF)
end
local function mm(a, b)
	local o = {}
	for i = 0, 2 do
		for j = 0, 2 do
			o[i * 3 + j + 1] = a[i * 3 + 1] * b[j + 1] + a[i * 3 + 2] * b[3 + j + 1] + a[i * 3 + 3] * b[6 + j + 1]
		end
	end
	return o
end
local function mv(r, v)
	return vec(r[1] * v.X + r[2] * v.Y + r[3] * v.Z, r[4] * v.X + r[5] * v.Y + r[6] * v.Z, r[7] * v.X + r[8] * v.Y + r[9] * v.Z)
end
local function transpose(r)
	return { r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9] }
end
local I = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
CF.__index = function(c, k)
	if k == "Position" then return c.p end
	if k == "Rotation" then return cframe(vec(0, 0, 0), c.r) end
	return CF[k]
end
CF.__mul = function(a, b)
	if getmetatable(b) == V then return a.p + mv(a.r, b) end
	return cframe(a.p + mv(a.r, b.p), mm(a.r, b.r))
end
CF.__add = function(a, v) return cframe(a.p + v, a.r) end
function CF:PointToWorldSpace(v) return self.p + mv(self.r, v) end
function CF:PointToObjectSpace(v) return mv(transpose(self.r), v - self.p) end
CFrame = {
	identity = cframe(vec(0, 0, 0), I),
	new = function(x, y, z)
		if type(x) == "table" then return cframe(x, I) end
		return cframe(vec(x or 0, y or 0, z or 0), I)
	end,
	Angles = function(x, y, z)
		local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
		local rx = { 1, 0, 0, 0, cx, -sx, 0, sx, cx }
		local ry = { cy, 0, sy, 0, 1, 0, -sy, 0, cy }
		local rz = { cz, -sz, 0, sz, cz, 0, 0, 0, 1 }
		return cframe(vec(0, 0, 0), mm(mm(rx, ry), rz))
	end,
	lookAt = function(at, target)
		local look = (target - at).Unit
		local right = look:Cross(vec(0, 1, 0))
		right = if right.Magnitude < 1e-6 then vec(1, 0, 0) else right.Unit
		local up = right:Cross(look)
		return cframe(at, { right.X, up.X, -look.X, right.Y, up.Y, -look.Y, right.Z, up.Z, -look.Z })
	end,
}

local C = {}
C.__index = C
local function color(r, g, b) return setmetatable({ R = r, G = g, B = b }, C) end
C.__eq = function(a, b) return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 1e-6 end
function C:Lerp(b, t) return color(self.R + (b.R - self.R) * t, self.G + (b.G - self.G) * t, self.B + (b.B - self.B) * t) end
Color3 = {
	new = function(r, g, b) return color(r or 0, g or 0, b or 0) end,
	fromRGB = function(r, g, b) return color(r / 255, g / 255, b / 255) end,
	fromHSV = function(h, s, v)
		local i = math.floor(h * 6)
		local f = h * 6 - i
		local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
		local m = ({ { v, t, p }, { q, v, p }, { p, v, t }, { p, q, v }, { t, p, v }, { v, p, q } })[i % 6 + 1]
		return color(m[1], m[2], m[3])
	end,
}

local anything
anything = setmetatable({}, { __index = function() return anything end, __call = function() return anything end })
NumberSequence, ColorSequence, ColorSequenceKeypoint, NumberRange, UDim2, UDim = anything, anything, anything, anything, anything, anything
Enum = setmetatable({}, { __index = function(_, group)
	return setmetatable({}, { __index = function(_, name) return group .. "." .. name end })
end })

Random = {
	new = function(seed)
		local state = (seed or 1) % 2147483647
		if state <= 0 then state += 2147483646 end
		local function next01()
			state = (state * 48271) % 2147483647
			return state / 2147483647
		end
		return {
			NextNumber = function(_, a, b) return if a then a + next01() * (b - a) else next01() end,
			NextInteger = function(_, a, b) return a + math.floor(next01() * (b - a + 1)) end,
		}
	end,
}

INSTANCES = {}
local methods = {}
function methods:GetChildren()
	local out = {}
	for _, other in INSTANCES do
		if other.Parent == self then table.insert(out, other) end
	end
	return out
end
function methods:IsA(name)
	return self.ClassName == name or (name == "BasePart" and (self.ClassName == "Part" or self.ClassName == "WedgePart"))
end
function methods:Destroy() self.Parent = nil end
function methods:Connect() end
Instance = {
	new = function(class)
		local object = setmetatable({ ClassName = class, Transparency = 0, Triggered = { Connect = function() end } }, { __index = methods })
		table.insert(INSTANCES, object)
		return object
	end,
}

function EXPORT(name)
	for _, object in INSTANCES do
		if object.ClassName == "SpecialMesh" and object.Parent then object.Parent.Ellipsoid = true end
	end
	print("TILE " .. name)
	for _, o in INSTANCES do
		if o:IsA("BasePart") and o.CFrame and o.Transparency < 0.99 then
			local kind = if o.ClassName == "WedgePart" then "wedge" elseif o.Ellipsoid then "ellipsoid"
				elseif o.Shape == "PartType.Cylinder" then "cylinder" elseif o.Shape == "PartType.Ball" then "ball" else "box"
			local c, r, s, k = o.CFrame.p, o.CFrame.r, o.Size, o.Color
			print(string.format("%s %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %f %d", kind,
				s.X, s.Y, s.Z, c.X, c.Y, c.Z, r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9],
				k.R, k.G, k.B, o.Transparency, if o.Material == "Material.Neon" then 1 else 0))
		end
	end
	table.clear(INSTANCES)
end
