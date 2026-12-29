--!strict
-- Parting Notes (Roblox): Auditions (gacha) and the Roster loadout.
-- Pure data and rules, no Instances, so everything here is unit-testable under Lune.
-- Currency is Audition Tickets, an in-game currency only (no Robux).
-- To add a new character later: add one row to Gacha.Characters.

local Gacha = {}

Gacha.StartTickets = 0
Gacha.PullCost = 100
Gacha.FivePullCost = 450
Gacha.WaveClearTickets = 0
Gacha.WaveTicketReward = 0
Gacha.VictoryTickets = 100
Gacha.DuplicateRefund = 35
Gacha.MaxRank = 5
Gacha.RankDamageBonus = 0.05
Gacha.LoadoutSize = 5
Gacha.RarePity = 5 -- every 5th pull without a Rare or better is Rare or better
Gacha.EpicPity = 10 -- every 10th pull without an Epic or better is Epic or better
Gacha.UnlockAllTickets = 5000

-- Rarity tiers, lowest to highest, with published odds.
Gacha.Rarities = {
	{ Id = "ensemble", Name = "Ensemble", Label = "Common", Stars = 1, Chance = 0.55, Color = Color3.fromRGB(150, 140, 120) },
	{ Id = "soloist", Name = "Soloist", Label = "Rare", Stars = 2, Chance = 0.30, Color = Color3.fromRGB(70, 130, 200) },
	{ Id = "principal", Name = "Principal", Label = "Epic", Stars = 3, Chance = 0.12, Color = Color3.fromRGB(150, 80, 200) },
	{ Id = "maestro", Name = "Maestro", Label = "Legendary", Stars = 5, Chance = 0.03, Color = Color3.fromRGB(222, 170, 50) },
}

-- The pullable pool. Core = true marks the 5 tutorial singers.
Gacha.Characters = {
	{ Id = "soprano", Name = "Soprano", Rarity = "ensemble", Core = true },
	{ Id = "alto", Name = "Alto", Rarity = "ensemble", Core = true },
	{ Id = "tenor", Name = "Tenor", Rarity = "soloist", Core = true },
	{ Id = "bass", Name = "Bass", Rarity = "soloist", Core = true },
	{ Id = "baritone", Name = "Baritone", Rarity = "soloist", Core = false },
	{ Id = "countertenor", Name = "Countertenor", Rarity = "principal", Core = false },
	{ Id = "accompanist", Name = "Accompanist", Rarity = "principal", Core = false },
	{ Id = "andy", Name = "Choir Andy", Rarity = "maestro", Core = true },
	{ Id = "primadonna", Name = "Prima Donna", Rarity = "maestro", Core = false },
	-- 31 collectible characters added to reach 40.
	{ Id = "mezzo", Name = "Mezzo-Soprano", Rarity = "ensemble", Core = false },
	{ Id = "frosh", Name = "Frosh Singer", Rarity = "ensemble", Core = false },
	{ Id = "scholar", Name = "Choral Scholar", Rarity = "ensemble", Core = false },
	{ Id = "boysoprano", Name = "Boy Soprano", Rarity = "ensemble", Core = false },
	{ Id = "pageturner", Name = "Page Turner", Rarity = "ensemble", Core = false },
	{ Id = "librarian", Name = "Music Librarian", Rarity = "ensemble", Core = false },
	{ Id = "balladeer", Name = "Folk Balladeer", Rarity = "ensemble", Core = false },
	{ Id = "madrigal", Name = "Madrigal Singer", Rarity = "ensemble", Core = false },
	{ Id = "sectionleader", Name = "Section Leader", Rarity = "ensemble", Core = false },
	{ Id = "scat", Name = "Scat Singer", Rarity = "ensemble", Core = false },
	{ Id = "clarinetist", Name = "Clarinetist", Rarity = "ensemble", Core = false },
	{ Id = "flutist", Name = "Flute Soloist", Rarity = "ensemble", Core = false },
	{ Id = "lyrictenor", Name = "Lyric Tenor", Rarity = "soloist", Core = false },
	{ Id = "beatboxer", Name = "Beatboxer", Rarity = "soloist", Core = false },
	{ Id = "falsettist", Name = "Falsettist", Rarity = "soloist", Core = false },
	{ Id = "gospel", Name = "Gospel Belter", Rarity = "soloist", Core = false },
	{ Id = "barbershop", Name = "Barbershop Lead", Rarity = "soloist", Core = false },
	{ Id = "cellist", Name = "Concert Cellist", Rarity = "soloist", Core = false },
	{ Id = "violinist", Name = "First Violinist", Rarity = "soloist", Core = false },
	{ Id = "trumpeter", Name = "Brass Trumpeter", Rarity = "soloist", Core = false },
	{ Id = "stagemanager", Name = "Stage Manager", Rarity = "soloist", Core = false },
	{ Id = "profundo", Name = "Basso Profundo", Rarity = "principal", Core = false },
	{ Id = "cantor", Name = "Gregorian Cantor", Rarity = "principal", Core = false },
	{ Id = "organist", Name = "Choir Organist", Rarity = "principal", Core = false },
	{ Id = "harpsichordist", Name = "Harpsichordist", Rarity = "principal", Core = false },
	{ Id = "harpist", Name = "Concert Harpist", Rarity = "principal", Core = false },
	{ Id = "hornist", Name = "French Hornist", Rarity = "principal", Core = false },
	{ Id = "timpanist", Name = "Timpanist", Rarity = "principal", Core = false },
	{ Id = "concertmaster", Name = "Concertmaster", Rarity = "maestro", Core = false },
	{ Id = "choirmaster", Name = "Choirmaster", Rarity = "maestro", Core = false },
	{ Id = "grandorganist", Name = "Grand Organist", Rarity = "maestro", Core = false },
}

Gacha.DefaultLoadout = { "soprano", "alto", "tenor", "bass", "andy" }

export type Profile = {
	Tickets: number,
	Owned: { [string]: boolean },
	Ranks: { [string]: number },
	SinceRare: number,
	SinceEpic: number,
	Pulls: number,
	Loadout: { string },
	TutorialGiftClaimed: boolean,
	ClearedCombos: { [string]: boolean },
}

function Gacha.RarityIndex(rarity: string): number
	for i, r in Gacha.Rarities do
		if r.Id == rarity then
			return i
		end
	end
	return 0
end

function Gacha.RarityOf(id: string): any
	for _, c in Gacha.Characters do
		if c.Id == id then
			for _, r in Gacha.Rarities do
				if r.Id == c.Rarity then
					return r
				end
			end
		end
	end
	return nil
end

function Gacha.Character(id: string): any
	for _, c in Gacha.Characters do
		if c.Id == id then
			return c
		end
	end
	return nil
end

function Gacha.NewProfile(): Profile
	return {
		Tickets = Gacha.StartTickets,
		Owned = {},
		Ranks = {},
		SinceRare = 0,
		SinceEpic = 0,
		Pulls = 0,
		Loadout = table.clone(Gacha.DefaultLoadout),
		TutorialGiftClaimed = false,
		ClearedCombos = {},
	}
end

local function poolFor(minIndex: number, exact: boolean): { any }
	local pool = {}
	for _, c in Gacha.Characters do
		local idx = Gacha.RarityIndex(c.Rarity)
		if (exact and idx == minIndex) or (not exact and idx >= minIndex) then
			table.insert(pool, c)
		end
	end
	return pool
end

-- Picks a rarity tier from the published odds. roll is in [0, 1).
local function rollRarity(roll: number): number
	local acc = 0
	for i, r in Gacha.Rarities do
		acc += r.Chance
		if roll < acc then
			return i
		end
	end
	return #Gacha.Rarities
end

-- Performs one pull without charging tickets. rng returns a number in [0, 1).
-- Returns { Id, Rarity, New, Rank, Refund, Pity } where Pity is "rare", "epic" or nil.
function Gacha.PullOne(profile: Profile, rng: () -> number): any
	local tier = rollRarity(rng())
	local pity: string? = nil
	if profile.SinceEpic + 1 >= Gacha.EpicPity and tier < 3 then
		tier = if rng() < 0.2 then 4 else 3
		pity = "epic"
	elseif profile.SinceRare + 1 >= Gacha.RarePity and tier < 2 then
		tier = 2
		pity = "rare"
	end

	local pool = poolFor(tier, true)
	if #pool == 0 then
		pool = poolFor(tier, false)
	end
	local pick = pool[math.clamp(math.floor(rng() * #pool) + 1, 1, #pool)]

	profile.Pulls += 1
	if tier >= 2 then
		profile.SinceRare = 0
	else
		profile.SinceRare += 1
	end
	if tier >= 3 then
		profile.SinceEpic = 0
	else
		profile.SinceEpic += 1
	end

	local result = { Id = pick.Id, Rarity = pick.Rarity, New = false, Rank = 0, Refund = 0, Pity = pity }
	if not profile.Owned[pick.Id] then
		profile.Owned[pick.Id] = true
		profile.Ranks[pick.Id] = 0
		result.New = true
	else
		local rank = profile.Ranks[pick.Id] or 0
		if rank < Gacha.MaxRank then
			rank += 1
			profile.Ranks[pick.Id] = rank
		else
			profile.Tickets += Gacha.DuplicateRefund
			result.Refund = Gacha.DuplicateRefund
		end
	end
	result.Rank = profile.Ranks[pick.Id] or 0
	return result
end

-- Spends tickets and pulls count times (1 or 5). Returns results, or nil and a reason.
function Gacha.Pull(profile: Profile, count: number, rng: () -> number): ({ any }?, string?)
	if count ~= 1 and count ~= 5 then
		return nil, "badcount"
	end
	local cost = if count == 5 then Gacha.FivePullCost else Gacha.PullCost
	if profile.Tickets < cost then
		return nil, "tickets"
	end
	profile.Tickets -= cost
	local results = {}
	for _ = 1, count do
		table.insert(results, Gacha.PullOne(profile, rng))
	end
	return results, nil
end

-- Damage multiplier from Encore Rank: +5% per rank, up to +25%.
function Gacha.RankMultiplier(profile: Profile, id: string): number
	local rank = profile.Ranks[id] or 0
	return 1 + Gacha.RankDamageBonus * math.clamp(rank, 0, Gacha.MaxRank)
end

-- Validates a loadout: 1 to 5 distinct known characters, each owned (or all owned when unlockAll).
function Gacha.LoadoutIssue(profile: Profile, loadout: any, unlockAll: boolean): string?
	if typeof(loadout) ~= "table" then
		return "bad"
	end
	local n = #loadout
	if n < 1 or n > Gacha.LoadoutSize then
		return "size"
	end
	local seen = {}
	for i = 1, n do
		local id = loadout[i]
		if typeof(id) ~= "string" or not Gacha.Character(id) then
			return "unknown"
		end
		if seen[id] then
			return "duplicate"
		end
		seen[id] = true
		if not unlockAll and not profile.Owned[id] then
			return "locked"
		end
	end
	return nil
end

-- Equips id into slot (1 to 5). If id is already equipped elsewhere, the two slots swap.
function Gacha.Equip(profile: Profile, slot: number, id: string, unlockAll: boolean): string?
	if slot ~= math.floor(slot) or slot < 1 or slot > Gacha.LoadoutSize then
		return "slot"
	end
	if not Gacha.Character(id) then
		return "unknown"
	end
	if not unlockAll and not profile.Owned[id] then
		return "locked"
	end
	local loadout = table.clone(profile.Loadout)
	local existing = table.find(loadout, id)
	local previous = loadout[slot]
	if existing then
		if previous then
			loadout[existing] = previous
		else
			table.remove(loadout, existing)
		end
	end
	loadout[slot] = id
	-- Ownership of id was already verified above; validate structure and uniqueness
	-- without letting unowned default placeholders in untouched slots block equipping.
	local issue = Gacha.LoadoutIssue(profile, loadout, true)
	if issue then
		return issue
	end
	profile.Loadout = loadout
	return nil
end

-- Marks every character owned (Unlock All test mode does not change ranks).
function Gacha.OwnAll(profile: Profile)
	for _, c in Gacha.Characters do
		profile.Owned[c.Id] = true
		profile.Ranks[c.Id] = profile.Ranks[c.Id] or 0
	end
end

return Gacha
