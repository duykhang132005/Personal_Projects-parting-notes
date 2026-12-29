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

--------------------------------------------------------------------------------
-- Clear combinations and the Audition Ticket clear economy
--------------------------------------------------------------------------------

-- Canonical key for one stage + run difficulty (+ modifiers) combination.
-- Modifiers may be a list of names or a set of name -> true; order does not matter.
function Rules.ClearComboKey(stageId: any, difficulty: any, modifiers: any): string
	local id = tostring(stageId)
	local diff = if typeof(difficulty) == "string" and difficulty ~= "" then string.lower(difficulty) else "normal"
	local mods: { string } = {}
	if typeof(modifiers) == "table" then
		for k, v in modifiers do
			if typeof(k) == "number" then
				if typeof(v) == "string" and v ~= "" then
					table.insert(mods, string.lower(v))
				end
			elseif v == true or (typeof(v) == "string" and v ~= "") or typeof(v) == "number" then
				table.insert(mods, string.lower(tostring(k)))
			end
		end
	elseif typeof(modifiers) == "string" and modifiers ~= "" then
		table.insert(mods, string.lower(modifiers))
	end
	table.sort(mods)
	return id .. "|" .. diff .. "|" .. table.concat(mods, ",")
end

Rules.RepeatClearFraction = 0.5

-- Returns true once every stage in the initial tutorial chapter (1..playtestCount) is cleared.
function Rules.TutorialComplete(cleared: any, playtestCount: number?): boolean
	local count = playtestCount or 5
	if typeof(cleared) ~= "table" then
		return false
	end
	for i = 1, count do
		if cleared[i] ~= true then
			return false
		end
	end
	return true
end

-- Ticket award for clearing a combination.
-- isTutorial: the stage belongs to the 5-stage tutorial chapter.
-- alreadyCleared: this exact combination is already in the profile's ClearedCombos.
-- stageClearedBefore: the stage was cleared before, on any difficulty.
-- The very first clear of a tutorial stage gives no stage tickets; the player gets the
-- one-time 450-ticket gift at the end of the tutorial. Later first clears on other
-- difficulties give the full reward for that difficulty.
-- Returns (tickets, kind) where kind is "tutorial_first", "first_clear" or "repeat_clear".
function Rules.StageClearedBefore(stageId: any, cleared: any, index: number, combos: any): boolean
	if typeof(cleared) == "table" and (cleared[index] == true or cleared[tostring(index)] == true) then
		return true
	end
	if typeof(combos) == "table" then
		local prefix = tostring(stageId) .. "|"
		for key, value in combos do
			if value == true and typeof(key) == "string" and string.sub(key, 1, #prefix) == prefix then
				return true
			end
		end
	end
	return false
end

function Rules.ClearTicketAward(baseReward: number, isTutorial: boolean, alreadyCleared: boolean, stageClearedBefore: boolean?): (number, string)
	local base = math.max(0, math.floor(baseReward))
	if alreadyCleared then
		return math.floor(base * Rules.RepeatClearFraction), "repeat_clear"
	end
	if isTutorial and stageClearedBefore ~= true then
		return 0, "tutorial_first"
	end
	return base, "first_clear"
end

--------------------------------------------------------------------------------
-- Endless Mode (BTD6-style freeplay)
--------------------------------------------------------------------------------

-- Endless is for non-story maps (added later, flagged AllowEndless = true).
-- For now only the Insane rounds offer it.
function Rules.CanEnterEndless(stage: any): boolean
	if typeof(stage) ~= "table" then
		return false
	end
	if stage.AllowEndless == true then
		return true
	end
	local tier = stage.MapTier or stage.Tier
	return typeof(tier) == "string" and string.lower(tier) == "insane"
end

Rules.EndlessSpeedCap = 3.5

-- e is the endless round (1 = first wave after continuing into Endless).
function Rules.EndlessScaling(endlessRound: number): { HpMult: number, SpeedMult: number, GoldMult: number }
	local e = math.max(0, math.floor(endlessRound))
	local hp: number
	if e <= 20 then
		hp = 1 + 0.08 * e
	elseif e <= 44 then
		hp = 2.6 + 0.20 * (e - 20)
	elseif e <= 70 then
		hp = 7.4 + 0.50 * (e - 44)
	else
		hp = 20.4 + 1.00 * (e - 70)
	end
	local speed = math.min(Rules.EndlessSpeedCap, 1 + 0.02 * e)
	local gold: number
	if e <= 10 then
		gold = 0.50
	elseif e <= 25 then
		gold = 0.25
	elseif e <= 50 then
		gold = 0.15
	else
		gold = 0.08
	end
	return { HpMult = hp, SpeedMult = speed, GoldMult = gold }
end

-- Kill gold in Endless: decayed by the freeplay cash multiplier, never below 1.
function Rules.EndlessKillGold(gold: number, endlessRound: number): number
	local mult = Rules.EndlessScaling(endlessRound).GoldMult
	return math.max(1, math.floor(gold * mult))
end

-- Deterministic procedural Endless wave. Entries are { kind, style, count }.
function Rules.BuildEndlessWave(endlessRound: number): any
	local e = math.max(1, math.floor(endlessRound))
	local entries: { { any } } = {}
	local function add(kind: string, style: string, count: number)
		if count > 0 then
			table.insert(entries, { kind, style, count })
		end
	end
	local jazzEvery = if e >= 6 then 2 else 3
	local folkEvery = if e >= 8 then 3 else 4
	local function styleFor(i: number): string
		if e >= 3 and i % folkEvery == 0 then
			return "folk"
		elseif e >= 2 and i % jazzEvery == 0 then
			return "jazz"
		end
		return "normal"
	end

	-- Core notes, shifting toward the tougher half and whole notes as rounds climb.
	add("eighth", styleFor(1), 6 + math.floor(e * 0.8))
	add("quarter", styleFor(2), 4 + math.floor(e * 0.6))
	if e >= 2 then
		add("half", styleFor(3), 1 + math.floor(e * 0.35))
	end
	if e >= 4 then
		add("whole", styleFor(4), 1 + math.floor(e * 0.2))
	end
	add("crescendo", styleFor(5), 1 + math.floor(e / 3))

	-- Special mobs join one by one, then all appear together.
	if e >= 2 then
		add("syncopated", styleFor(6), 2 + math.floor(e / 3))
	end
	if e >= 3 then
		add("ghost", styleFor(7), 2 + math.floor(e / 3))
	end
	if e >= 4 then
		add("rest", styleFor(8), 1 + math.floor(e / 4))
	end
	if e >= 5 then
		add("divisi", styleFor(9), 1 + math.floor(e / 4))
	end
	if e >= 3 then
		add("fermata", styleFor(10), 1 + math.floor(e / 4))
	end

	-- A Dissonant Symphony boss every 5 endless rounds; more bosses at higher rounds.
	if e % 5 == 0 then
		local bosses = 1 + math.floor(e / 20)
		local bossStyle = if e >= 20 then "jazz" elseif e >= 10 then "folk" else "normal"
		add("boss_symphony", bossStyle, bosses)
	end

	local gap = math.max(0.16, 0.5 - 0.008 * (e - 1))
	return { SpawnGap = gap, Entries = entries, EndlessRound = e }
end

return Rules
