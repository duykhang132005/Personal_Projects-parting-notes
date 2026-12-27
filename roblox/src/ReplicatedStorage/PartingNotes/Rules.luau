--!strict
-- Parting Notes (Roblox): shared pure rules.
-- Placement, the 3/2 crosspath cap, Jazz and Folk damage filtering, and sell refunds.
-- No Instances are created here, so these rules run the same on the server, the client
-- preview, and in the Lune unit tests.

local Rules = {}

Rules.UpgradeMax = 3
Rules.CrossCap = 2
Rules.SellRefund = 0.5

-- enemies.js: Jazz caps each hit at 10; Folk ignores hits below 20.
Rules.JazzCap = 10
Rules.FolkMin = 20

export type StageLike = {
	PathCells: { { number } },
	Scenery: { { number } },
}

export type BoardLike = {
	Cols: number,
	Rows: number,
	Tile: number,
	PathWidth: number,
	SingerRadius: number,
	SceneryRadius: number,
}

function Rules.CellToWorld(board: BoardLike, col: number, row: number): (number, number)
	local x = (col - (board.Cols - 1) / 2) * board.Tile
	local z = ((board.Rows - 1) / 2 - row) * board.Tile
	return x, z
end

local function distToSegment(px: number, pz: number, ax: number, az: number, bx: number, bz: number): number
	local vx, vz = bx - ax, bz - az
	local len2 = vx * vx + vz * vz
	local t = 0
	if len2 > 0 then
		t = math.clamp(((px - ax) * vx + (pz - az) * vz) / len2, 0, 1)
	end
	local cx, cz = ax + vx * t, az + vz * t
	local dx, dz = px - cx, pz - cz
	return math.sqrt(dx * dx + dz * dz)
end

-- Returns nil when a singer can stand at (x, z), otherwise "out", "blocked" or "occupied".
-- singers is a list of positions with X and Z fields.
function Rules.PlacementIssue(board: BoardLike, stage: StageLike, x: number, z: number, singers: { any }): string?
	local halfW = board.Cols * board.Tile / 2
	local halfD = board.Rows * board.Tile / 2
	local r = board.SingerRadius
	if x - r < -halfW or x + r > halfW or z - r < -halfD or z + r > halfD then
		return "out"
	end

	-- Path: distance to any segment between consecutive path cells, plus the entry and exit
	-- stubs that run off the board edges.
	local pts: { { number } } = {}
	for _, cell in stage.PathCells do
		local cx, cz = Rules.CellToWorld(board, cell[1], cell[2])
		table.insert(pts, { cx, cz })
	end
	local clearance = board.PathWidth / 2 + r
	if #pts == 1 then
		local dx, dz = x - pts[1][1], z - pts[1][2]
		if math.sqrt(dx * dx + dz * dz) < clearance then
			return "blocked"
		end
	end
	for i = 1, #pts - 1 do
		if distToSegment(x, z, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2]) < clearance then
			return "blocked"
		end
	end
	-- Entry and exit stubs: extend the first and last segments to the board edge and beyond.
	local function stub(a: { number }, b: { number }): boolean
		local dx, dz = a[1] - b[1], a[2] - b[2]
		local len = math.sqrt(dx * dx + dz * dz)
		if len < 0.001 then
			return false
		end
		local ex, ez = a[1] + dx / len * board.Tile * 1.5, a[2] + dz / len * board.Tile * 1.5
		return distToSegment(x, z, a[1], a[2], ex, ez) < clearance
	end
	if #pts >= 2 then
		if stub(pts[1], pts[2]) or stub(pts[#pts], pts[#pts - 1]) then
			return "blocked"
		end
	end

	for _, cell in stage.Scenery do
		local cx, cz = Rules.CellToWorld(board, cell[1], cell[2])
		local dx, dz = x - cx, z - cz
		if math.sqrt(dx * dx + dz * dz) < board.SceneryRadius + r then
			return "blocked"
		end
	end

	for _, s in singers do
		local sx = if s.X ~= nil then s.X else s.Position.X
		local sz = if s.Z ~= nil then s.Z else s.Position.Z
		local dx, dz = x - sx, z - sz
		if math.sqrt(dx * dx + dz * dz) < 2 * r + 0.2 then
			return "occupied"
		end
	end

	return nil
end

function Rules.PlacementMessage(issue: string?): string
	if issue == "out" then
		return "Off the board."
	elseif issue == "blocked" then
		return "Singers stand on open floor, not on the path or scenery."
	elseif issue == "occupied" then
		return "Another singer is already there."
	elseif issue == "gold" then
		return "Not enough gold."
	elseif issue == "locked" then
		return "That singer is not unlocked yet."
	end
	return ""
end

-- Crosspath rule from towers.js: each path max 3 tiers; after any upgrade
-- min(leftTier, rightTier) <= 2, so the deepest crosspaths are 3/2 or 2/3.
-- Returns nil if allowed, otherwise a short reason.
function Rules.UpgradeIssue(left: number, right: number, path: string): string?
	local newLeft, newRight = left, right
	if path == "left" then
		newLeft += 1
	elseif path == "right" then
		newRight += 1
	else
		return "unknown"
	end
	if newLeft > Rules.UpgradeMax or newRight > Rules.UpgradeMax then
		return "maxed"
	end
	if math.min(newLeft, newRight) > Rules.CrossCap then
		return "crosspath"
	end
	return nil
end

function Rules.UpgradeMessage(issue: string?): string
	if issue == "maxed" then
		return "That path is fully upgraded."
	elseif issue == "crosspath" then
		return "Crosspath limit: one path can reach 3 only if the other stays at 2 or less."
	end
	return ""
end

-- Jazz cap / Folk threshold, mirroring filterDamage() in js/enemies.js.
-- opts: { JazzCapBonus: number?, FolkAssist: number? }
function Rules.FilterDamage(style: string, amount: number, opts: any): number
	if amount <= 0 then
		return 0
	end
	local o = opts or {}
	if style == "jazz" then
		return math.min(amount, Rules.JazzCap + (o.JazzCapBonus or 0))
	elseif style == "folk" then
		if amount < Rules.FolkMin then
			if amount + (o.FolkAssist or 0) >= Rules.FolkMin then
				return amount
			end
			return 0
		end
	end
	return amount
end

function Rules.SellValue(invested: number): number
	return math.floor(invested * Rules.SellRefund)
end

-- Wave-clear gold. The web game (js/waves.js) has no wave-clear bonus, so this uses a
-- BTD6-style formula: 20 + 5 per wave number, so wave 1 pays 25 and wave 10 pays 70.
function Rules.WaveClearGold(waveIndex: number): number
	return 20 + math.max(1, math.floor(waveIndex)) * 5
end

-- Between rounds: at 2x speed the next wave starts by itself after this many real seconds.
-- At 1x speed the game waits until the player presses Next or Space.
Rules.AutoNextDelay = 3

return Rules
