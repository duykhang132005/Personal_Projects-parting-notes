-- Ticket cosmetics catalog: SFX themes, home stage backgrounds, and profile titles.
-- Each category has a free default that every player owns and equips at the start.

local Cosmetics = {}

Cosmetics.Categories = { "sfx", "background", "title" }

Cosmetics.EquipKey = {
	sfx = "Sfx",
	background = "Background",
	title = "Title",
}

Cosmetics.Defaults = {
	Sfx = "classic_choir",
	Background = "sanders_crimson",
	Title = "first_year",
}

-- SFX profiles reshape the existing uploaded clips: playback speed, volume, a harmonic
-- layer (second voice at LayerSpeed), and an echo (delayed quieter repeat).
Cosmetics.Items = {
	sfx = {
		{ Id = "classic_choir", Name = "Classic Choir", Cost = 0, Default = true, Description = "The natural choir sound.", Color = { 122, 18, 38 }, Speed = 1, Volume = 1, LayerSpeed = 0, LayerVolume = 0, EchoDelay = 0, EchoVolume = 0 },
		{ Id = "baroque_harpsichord", Name = "Baroque Pluck", Cost = 150, Description = "Bright, crisp, higher register.", Color = { 214, 170, 70 }, Speed = 1.28, Volume = 0.95, LayerSpeed = 0, LayerVolume = 0, EchoDelay = 0, EchoVolume = 0 },
		{ Id = "cathedral_organ", Name = "Cathedral Organ", Cost = 250, Description = "Deep warm lower register with a harmonic layer.", Color = { 92, 58, 120 }, Speed = 0.78, Volume = 1, LayerSpeed = 0.52, LayerVolume = 0.45, EchoDelay = 0.08, EchoVolume = 0.22 },
		{ Id = "jazz_lounge", Name = "Jazz Lounge", Cost = 350, Description = "Punchy mid-register swing feel.", Color = { 150, 80, 200 }, Speed = 1.08, Volume = 1.05, LayerSpeed = 1.5, LayerVolume = 0.28, EchoDelay = 0.14, EchoVolume = 0.18 },
		{ Id = "golden_maestro", Name = "Golden Maestro", Cost = 500, Description = "Sparkling dual-tone fanfare chime.", Color = { 232, 197, 71 }, Speed = 1.16, Volume = 1, LayerSpeed = 1.74, LayerVolume = 0.5, EchoDelay = 0.2, EchoVolume = 0.3 },
	},
	background = {
		{ Id = "sanders_crimson", Name = "Sanders Crimson", Cost = 0, Default = true, Description = "Classic crimson curtains and warm gold.", Color = { 122, 18, 38 }, Curtain = { 122, 18, 38 }, CurtainAlt = { 92, 12, 28 }, Backdrop = { 28, 12, 16 }, Floor = { 34, 20, 16 }, Accent = { 222, 180, 80 }, Light = { 255, 214, 150 }, Beam = { 255, 220, 150 }, BeamTransparency = 0.88 },
		{ Id = "winter_carol", Name = "Winter Carol", Cost = 200, Description = "Frosty midnight blue, silver-gold lights, winter glow.", Color = { 46, 78, 128 }, Curtain = { 28, 48, 92 }, CurtainAlt = { 18, 32, 68 }, Backdrop = { 12, 20, 40 }, Floor = { 28, 36, 52 }, Accent = { 214, 224, 236 }, Light = { 210, 226, 255 }, Beam = { 196, 216, 255 }, BeamTransparency = 0.82 },
		{ Id = "sunset_yard", Name = "Harvard Yard Sunset", Cost = 300, Description = "Warm amber and rose twilight hall.", Color = { 196, 104, 62 }, Curtain = { 150, 62, 58 }, CurtainAlt = { 112, 42, 48 }, Backdrop = { 62, 28, 32 }, Floor = { 58, 32, 24 }, Accent = { 240, 176, 96 }, Light = { 255, 176, 112 }, Beam = { 255, 168, 120 }, BeamTransparency = 0.84 },
		{ Id = "midnight_encore", Name = "Midnight Encore", Cost = 450, Description = "Deep indigo, dramatic spotlight beams, royal gold.", Color = { 36, 32, 88 }, Curtain = { 28, 24, 72 }, CurtainAlt = { 16, 14, 48 }, Backdrop = { 8, 8, 24 }, Floor = { 16, 14, 32 }, Accent = { 232, 197, 71 }, Light = { 255, 220, 140 }, Beam = { 255, 214, 120 }, BeamTransparency = 0.72 },
	},
	title = {
		{ Id = "first_year", Name = "First-Year Chorister", Cost = 0, Default = true, Description = "Where every chorister begins.", Color = { 196, 184, 154 } },
		{ Id = "section_leader", Name = "Section Leader", Cost = 100, Description = "Lead your section with confidence.", Color = { 90, 150, 110 } },
		{ Id = "featured_soloist", Name = "Featured Soloist", Cost = 200, Description = "A featured voice of the concert.", Color = { 90, 130, 190 } },
		{ Id = "glee_veteran", Name = "Glee Club Veteran", Cost = 350, Description = "Seasoned by many concerts.", Color = { 150, 80, 160 } },
		{ Id = "grand_maestro", Name = "Grand Maestro", Cost = 600, Description = "The highest honor of the hall.", Color = { 222, 180, 80 } },
	},
}

function Cosmetics.Get(category: string, id: string): any
	local list = Cosmetics.Items[category]
	if not list then
		return nil
	end
	for _, item in list do
		if item.Id == id then
			return item
		end
	end
	return nil
end

function Cosmetics.Color(rgb: { number }?): Color3
	if not rgb then
		return Color3.fromRGB(222, 180, 80)
	end
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

function Cosmetics.NewOwned(): { [string]: boolean }
	local owned = {}
	for _, category in Cosmetics.Categories do
		for _, item in Cosmetics.Items[category] do
			if item.Default then
				owned[item.Id] = true
			end
		end
	end
	return owned
end

function Cosmetics.NewEquipped(): { [string]: string }
	return {
		Sfx = Cosmetics.Defaults.Sfx,
		Background = Cosmetics.Defaults.Background,
		Title = Cosmetics.Defaults.Title,
	}
end

function Cosmetics.CountOwned(owned: { [string]: boolean }?): number
	local n = 0
	if not owned then
		return 0
	end
	for _, category in Cosmetics.Categories do
		for _, item in Cosmetics.Items[category] do
			if owned[item.Id] then
				n += 1
			end
		end
	end
	return n
end

return Cosmetics
