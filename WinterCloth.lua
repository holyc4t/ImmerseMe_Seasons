-- ImmerseMe: Seasons - localized, high-resolution cloth deformation.
-- The original painting is partitioned into four fixed strips and a small mesh
-- around the pennant. All regions use the original TGA at native resolution.
local _, ns = ...
local sin, pi, sqrt, min, max = math.sin, math.pi, math.sqrt, math.min, math.max
local SIZE = 1024
local STEP = 1 / 30

-- Measured in the normalized 1024px faction textures. The four polygon points
-- trace the fabric (not the metal pole), clockwise from its top-left attachment.
local GEOMETRY = {
	-- Both: the measurements on the painted art, moved by tools/frame_warp.py's SLIM
	-- (frame_warp.target_point), since the textures are slimmed or thickened when built.
	alliance = {
		x = { 63, 101, 134, 174, 214, 253, 302 },
		y = { 272, 309, 342, 380, 417, 453, 489, 530 },
		polygon = { { 142, 309 }, { 268, 290 }, { 245, 427 }, { 103, 487 } },
	},
	horde = {
		x = { 86, 114, 136, 161, 187, 220, 280 },
		y = { 296, 335, 365, 396, 431, 465, 500, 539 },
		polygon = { { 149, 344 }, { 253, 306 }, { 220, 456 }, { 109, 510 } },
	},
}

local function Geometry(key)
	local faction = key and key:match("_(%a+)$")
	return faction and GEOMETRY[faction]
end

local function clamp(x, lo, hi) return max(lo, min(hi, x)) end
local function distance(x, y, a, b)
	local dx, dy = b[1]-a[1], b[2]-a[2]
	local t = clamp(((x-a[1])*dx + (y-a[2])*dy) / (dx*dx+dy*dy), 0, 1)
	return sqrt((x-a[1]-t*dx)^2 + (y-a[2]-t*dy)^2)
end

local function Node(x, y, poly, fixed)
	local node = { x = x, y = y, dx = 0, dy = 0, weight = 0 }
	if fixed then return node end
	local inside, dist = false, math.huge
	for i, a in ipairs(poly) do
		local b = poly[i % #poly + 1]
		dist = min(dist, distance(x, y, a, b))
		if (a[2] > y) ~= (b[2] > y) and x < (b[1]-a[1]) * (y-a[2]) / (b[2]-a[2]) + a[1] then
			inside = not inside
		end
	end
	local topA, topB = poly[1], poly[2]
	local bottomA, bottomB = poly[4], poly[3]
	local top = topA[2] + (topB[2]-topA[2]) * clamp((x-topA[1]) / (topB[1]-topA[1]), 0, 1)
	local bottom = bottomA[2] + (bottomB[2]-bottomA[2]) * clamp((x-bottomA[1]) / (bottomB[1]-bottomA[1]), 0, 1)
	-- The rod never moves. Fade gently beyond the textile contour so adjacent
	-- metal stays fixed and the edge can flex without gaps or duplicated pixels.
	local depth = clamp((y-top-8) / (bottom-top-8), 0, 1)
	local edge = inside and 1 or clamp(1-dist/22, 0, 1)
	node.depth, node.weight = depth, depth^1.45 * edge
	return node
end

function ns.NewWinterCloth(rim, fallback)
	local self = { active = false, regions = {}, nodes = {}, key = nil, size = 0, t = 0, acc = 0 }
	local clock = CreateFrame("Frame", nil, rim)
	clock:EnableMouse(false)
	clock:Hide()
	local function NewRegion()
		local tex = rim:CreateTexture(nil, "OVERLAY", nil, 0)
		tex:Hide()
		if tex.SetSnapToPixelGrid then pcall(tex.SetSnapToPixelGrid, tex, false) end
		if tex.SetTexelSnappingBias then pcall(tex.SetTexelSnappingBias, tex, 0) end
		return tex
	end
	local probe = NewRegion()
	self.regions[1] = probe
	local supported = type(probe.SetVertexOffset) == "function"

	local function Place(region, x0, y0, x1, y1, nodes)
		region.x0, region.y0, region.x1, region.y1 = x0, y0, x1, y1
		region.nodes = nodes or false
		region:SetTexture(ns.MEDIA .. self.key)
		region:SetTexCoord(x0/SIZE, x1/SIZE, y0/SIZE, y1/SIZE)
		for i = 1, 4 do region:SetVertexOffset(i, 0, 0) end
	end
	local function Layout()
		local k = self.size / SIZE
		for _, r in ipairs(self.regions) do
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", rim, "CENTER", (r.x0-SIZE/2)*k, (SIZE/2-r.y0)*k)
			r:SetSize((r.x1-r.x0)*k, (r.y1-r.y0)*k)
		end
	end
	local function Build(key)
		self.key, self.nodes = key, {}
		local g = Geometry(key)
		local xs, ys = g.x, g.y
		local x0, x1, y0, y1 = xs[1], xs[#xs], ys[1], ys[#ys]
		local count = 0
		local function region(a,b,c,d,nodes)
			count = count + 1
			local r = self.regions[count] or NewRegion()
			self.regions[count] = r
			Place(r,a,b,c,d,nodes)
		end
		-- Seamless, immobile geometry outside the cloth's bounding rectangle.
		region(0,0,x0,SIZE)
		region(x1,0,SIZE,SIZE)
		region(x0,0,x1,y0)
		region(x0,y1,x1,SIZE)
		local grid = {}
		for j, y in ipairs(ys) do
			grid[j] = {}
			for i, x in ipairs(xs) do
				local n = Node(x,y,g.polygon,i==1 or i==#xs or j==1 or j==#ys)
				grid[j][i] = n
				self.nodes[#self.nodes+1] = n
			end
		end
		for j = 1, #ys-1 do
			for i = 1, #xs-1 do
				region(xs[i],ys[j],xs[i+1],ys[j+1],
					{ grid[j][i],grid[j+1][i],grid[j][i+1],grid[j+1][i+1] })
			end
		end
		Layout()
	end
	local function Animate()
		local phase = self.t * (2*pi/4.8)
		local k = self.size / SIZE
		for _, n in ipairs(self.nodes) do
			if n.weight > 0 then
				-- A travelling fold follows a slower broad sway. The hem leads
				-- the amplitude, the pole stays pinned, and all shared mesh
				-- vertices are given exactly the same offsets.
				local d = n.depth
				n.dx = k*n.weight*(8*sin(phase-2.8*d)+3.5*sin(2*phase-5*d+n.x*.015))
				n.dy = k*n.weight*(2.8*sin(phase-3.4*d+n.x*.01))
			end
		end
		for _, r in ipairs(self.regions) do
			if r.nodes then
				for i, n in ipairs(r.nodes) do
					if n.weight > 0 then r:SetVertexOffset(i, n.dx, n.dy) end
				end
			end
		end
	end
	local function Disable()
		clock:Hide()
		for _, r in ipairs(self.regions) do r:Hide() end
		self.active = false
	end
	local function Fail()
		-- Some clients or combat restrictions may reject vertex deformation.
		-- Never leave a half-built mesh visible or lose the original painting.
		supported = false
		Disable()
		if fallback and self.key then fallback:Show() end
	end
	clock:SetScript("OnUpdate", function(_, elapsed)
		if not self.active or not rim:IsVisible() then return end
		self.t = (self.t + elapsed) % 4.8
		self.acc = self.acc + elapsed
		if self.acc < STEP then return end
		self.acc = self.acc % STEP
		if not pcall(Animate) then Fail() end
	end)
	function self:IsActive() return self.active end
	function self:Draw(key, enabled, size)
		if not supported or not enabled or not Geometry(key) then
			if self.active then Disable() end
			return false
		end
		local resized = self.size ~= size
		self.size = size
		if self.key ~= key then
			if not pcall(Build, key) then Fail() return false end
		elseif resized then
			if not pcall(Layout) then Fail() return false end
		end
		if not self.active then
			self.t, self.acc = 0, 0
			clock:Show()
			for _, r in ipairs(self.regions) do r:Show() end
		end
		self.active = true
		if not pcall(Animate) then Fail() return false end
		return true
	end
	return self
end
