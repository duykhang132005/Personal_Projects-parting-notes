--!strict
-- Parting Notes music catalog. Fair Harvard is menu-only and never plays during a match.
-- AssetId holds the uploaded Roblox audio id (rbxassetid://...). If an AssetId is ever
-- cleared, Studio falls back to rbxasset://parting-notes/<file> from the Studio content folder.

export type TrackInfo = {
	Id: string,
	File: string,
	Title: string,
	MenuOnly: boolean,
	AssetId: string,
}

local Music = {}

Music.LOCAL_PREFIX = "rbxasset://parting-notes/"

local function track(id: string, file: string, title: string, menuOnly: boolean): TrackInfo
	return { Id = id, File = file, Title = title, MenuOnly = menuOnly, AssetId = "" }
end

Music.Tracks = {
	menu = track("menu", "fair-harvard-menu-bgm.mp3", "Fair Harvard", true),
	approach = track("approach", "approach.mp3", "Lawn Approach", false),
	entrance = track("entrance", "entrance.mp3", "Lobby Threshold", false),
	hallway = track("hallway", "hallway.mp3", "Backstage Hall", false),
	elevator = track("elevator", "elevator.mp3", "Elevator Bank", false),
	finale = track("finale", "finale.mp3", "Stage Curtain", false),
	carol_01 = track("carol_01", "carol-01-truth-from-above.mp3", "Mvt 1: The Truth from Above", false),
	carol_02 = track("carol_02", "carol-02-counting-house.mp3", "Mvt 2: In the Counting-House", false),
	carol_03 = track("carol_03", "carol-03-surplus-population.mp3", "Mvt 3: Surplus Population", false),
	carol_04 = track("carol_04", "carol-04-god-rest-you-merry.mp3", "Mvt 4: God Rest You Merry, Gentlemen", false),
	carol_05 = track("carol_05", "carol-marley.mp3", "Mvt 5: Marley's Ghost", false),
	carol_06 = track("carol_06", "carol-06-mankind-was-my-business.mp3", "Mvt 6: Mankind Was My Business", false),
	carol_07 = track("carol_07", "carol-07-remember.mp3", "Mvt 7: Remember", false),
	carol_08 = track("carol_08", "carol-08-ghost-of-christmas-past.mp3", "Mvt 8: The Ghost of Christmas Past", false),
	carol_09 = track("carol_09", "carol-09-little-fan.mp3", "Mvt 9: Little Fan", false),
	carol_10 = track("carol_10", "carol-10-sussex-carol.mp3", "Mvt 10: Sussex Carol", false),
	carol_11 = track("carol_11", "carol-past.mp3", "Mvt 11: Fezziwig's Ball", false),
	carol_12 = track("carol_12", "carol-12-gain-is-loss.mp3", "Mvt 12: Gain Is Loss", false),
	carol_13 = track("carol_13", "carol-13-auld-lang-syne.mp3", "Mvt 13: Auld Lang Syne", false),
	carol_14 = track("carol_14", "carol-present.mp3", "Mvt 14: The Ghost of Christmas Present", false),
	carol_15 = track("carol_15", "carol-15-christmas-journey.mp3", "Mvt 15: A Christmas Journey", false),
	carol_16 = track("carol_16", "carol-16-a-child-himself.mp3", "Mvt 16: A Child Himself", false),
	carol_17 = track("carol_17", "carol-17-deck-the-halls.mp3", "Mvt 17: Deck the Halls", false),
	carol_18 = track("carol_18", "carol-18-bob-cratchits-house.mp3", "Mvt 18: Bob Cratchit's House", false),
	carol_19 = track("carol_19", "carol-19-silent-night.mp3", "Mvt 19: Silent Night", false),
	carol_20 = track("carol_20", "carol-20-bell-struck-twelve.mp3", "Mvt 20: The Bell Struck Twelve", false),
	carol_21 = track("carol_21", "carol-future.mp3", "Mvt 21: Ghost of the Future", false),
	carol_22 = track("carol_22", "carol-22-body-of-a-man.mp3", "Mvt 22: The Body of a Man", false),
	carol_23 = track("carol_23", "carol-23-spirit-of-tiny-tim.mp3", "Mvt 23: Spirit of Tiny Tim", false),
	carol_24 = track("carol_24", "carol-24-coventry-carol.mp3", "Mvt 24: Coventry Carol", false),
	carol_25 = track("carol_25", "carol-25-spirits-of-all-three.mp3", "Mvt 25: The Spirits of All Three", false),
	carol_26 = track("carol_26", "carol-26-poverty.mp3", "Mvt 26: Poverty", false),
	carol_27 = track("carol_27", "carol-27-christmas-day.mp3", "Mvt 27: Christmas Day", false),
	carol_28 = track("carol_28", "carol-28-back-payments.mp3", "Mvt 28: Back Payments", false),
	carol_29 = track("carol_29", "carol-morning.mp3", "Mvt 29: God Bless Us, Every One", false),
	carol_30 = track("carol_30", "carol-30-midnight-clear.mp3", "Mvt 30: It Came Upon the Midnight Clear", false),
} :: { [string]: TrackInfo }

-- Filename stems and stage ids both resolve to the same track.
local aliases: { [string]: string } = {}
for key, info in Music.Tracks do
	local stem = string.gsub(info.File, "%.mp3$", "")
	aliases[stem] = key
	aliases[key] = key
end

function Music.GetTrack(key: string): TrackInfo?
	if typeof(key) ~= "string" then
		return nil
	end
	local resolved = aliases[key]
	if resolved then
		return Music.Tracks[resolved]
	end
	return nil
end

function Music.CanPlayInGameplay(key: string): boolean
	local info = Music.GetTrack(key)
	if not info then
		return false
	end
	return info.MenuOnly ~= true
end

function Music.ResolveSoundId(key: string, isStudio: boolean): string
	local info = Music.GetTrack(key)
	if not info then
		return ""
	end
	if info.AssetId ~= "" then
		return info.AssetId
	end
	if isStudio then
		return Music.LOCAL_PREFIX .. info.File
	end
	return ""
end

function Music.TrackCount(): number
	local n = 0
	for _ in Music.Tracks do
		n += 1
	end
	return n
end

-- Uploaded Open Cloud asset ids.
Music.Tracks.approach.AssetId = "rbxassetid://94962772609709"
Music.Tracks.carol_01.AssetId = "rbxassetid://133151649156714"
Music.Tracks.carol_02.AssetId = "rbxassetid://131443442816060"
Music.Tracks.carol_03.AssetId = "rbxassetid://87519401062136"
Music.Tracks.carol_04.AssetId = "rbxassetid://112931766150517"
Music.Tracks.carol_05.AssetId = "rbxassetid://98486348798055"
Music.Tracks.carol_06.AssetId = "rbxassetid://83306175124546"
Music.Tracks.carol_07.AssetId = "rbxassetid://116297872597532"
Music.Tracks.carol_08.AssetId = "rbxassetid://108052242932217"
Music.Tracks.carol_09.AssetId = "rbxassetid://72377055315715"
Music.Tracks.carol_10.AssetId = "rbxassetid://95519916363987"
Music.Tracks.carol_11.AssetId = "rbxassetid://78178214657744"
Music.Tracks.carol_12.AssetId = "rbxassetid://88048136411579"
Music.Tracks.carol_13.AssetId = "rbxassetid://111800089724962"
Music.Tracks.carol_14.AssetId = "rbxassetid://86769481272723"
Music.Tracks.carol_15.AssetId = "rbxassetid://135037014892633"
Music.Tracks.carol_16.AssetId = "rbxassetid://72310845420699"
Music.Tracks.carol_17.AssetId = "rbxassetid://81746699006716"
Music.Tracks.carol_18.AssetId = "rbxassetid://98130939734890"
Music.Tracks.carol_19.AssetId = "rbxassetid://82316543254675"
Music.Tracks.carol_20.AssetId = "rbxassetid://130762098081514"
Music.Tracks.carol_21.AssetId = "rbxassetid://88045854188343"
Music.Tracks.carol_22.AssetId = "rbxassetid://133193680108542"
Music.Tracks.carol_23.AssetId = "rbxassetid://123265976897622"
Music.Tracks.carol_24.AssetId = "rbxassetid://84091257633888"
Music.Tracks.carol_25.AssetId = "rbxassetid://81759102511088"
Music.Tracks.carol_26.AssetId = "rbxassetid://74334947160557"
Music.Tracks.carol_27.AssetId = "rbxassetid://98450924075033"
Music.Tracks.carol_28.AssetId = "rbxassetid://71195160101288"
Music.Tracks.carol_29.AssetId = "rbxassetid://93460038149217"
Music.Tracks.carol_30.AssetId = "rbxassetid://99833059863517"
Music.Tracks.elevator.AssetId = "rbxassetid://134750394301247"
Music.Tracks.entrance.AssetId = "rbxassetid://126098639966457"
Music.Tracks.finale.AssetId = "rbxassetid://133192861975566"
Music.Tracks.hallway.AssetId = "rbxassetid://83697490326701"
Music.Tracks.menu.AssetId = "rbxassetid://87869417256482"

-- Synthesized musical sound effects (attack cues per voice register + gameplay cues).
export type SfxInfo = {
	Id: string,
	File: string,
	Title: string,
	AssetId: string,
}

Music.Sfx = {
	attack_soprano = { Id = "attack_soprano", File = "sfx/sfx-attack-soprano.mp3", Title = "Soprano Attack", AssetId = "rbxassetid://132639551868290" },
	attack_alto = { Id = "attack_alto", File = "sfx/sfx-attack-alto.mp3", Title = "Alto Attack", AssetId = "rbxassetid://99891584539040" },
	attack_tenor = { Id = "attack_tenor", File = "sfx/sfx-attack-tenor.mp3", Title = "Tenor Attack", AssetId = "rbxassetid://116062359722817" },
	attack_bass = { Id = "attack_bass", File = "sfx/sfx-attack-bass.mp3", Title = "Bass Attack", AssetId = "rbxassetid://123693086823706" },
	hit = { Id = "hit", File = "sfx/sfx-hit.mp3", Title = "Note Hit", AssetId = "rbxassetid://119639972942057" },
	place = { Id = "place", File = "sfx/sfx-place.mp3", Title = "Place Singer", AssetId = "rbxassetid://112617142966264" },
	upgrade = { Id = "upgrade", File = "sfx/sfx-upgrade.mp3", Title = "Upgrade Singer", AssetId = "rbxassetid://122646993696597" },
	ability = { Id = "ability", File = "sfx/sfx-ability.mp3", Title = "Choir Ability", AssetId = "rbxassetid://115953670758760" },
} :: { [string]: SfxInfo }

local VOICE_SFX_REGISTER: { [string]: string } = {
	soprano = "attack_soprano",
	primadonna = "attack_soprano",
	boysoprano = "attack_soprano",
	flutist = "attack_soprano",
	violinist = "attack_soprano",
	harpist = "attack_soprano",
	concertmaster = "attack_soprano",
	alto = "attack_alto",
	mezzo = "attack_alto",
	clarinetist = "attack_alto",
	frosh = "attack_alto",
	scholar = "attack_alto",
	pageturner = "attack_alto",
	librarian = "attack_alto",
	balladeer = "attack_alto",
	madrigal = "attack_alto",
	scat = "attack_alto",
	tenor = "attack_tenor",
	andy = "attack_tenor",
	countertenor = "attack_tenor",
	lyrictenor = "attack_tenor",
	falsettist = "attack_tenor",
	gospel = "attack_tenor",
	barbershop = "attack_tenor",
	trumpeter = "attack_tenor",
	hornist = "attack_tenor",
	sectionleader = "attack_tenor",
	stagemanager = "attack_tenor",
	bass = "attack_bass",
	baritone = "attack_bass",
	profundo = "attack_bass",
	cantor = "attack_bass",
	beatboxer = "attack_bass",
	cellist = "attack_bass",
	timpanist = "attack_bass",
	organist = "attack_bass",
	harpsichordist = "attack_bass",
	accompanist = "attack_bass",
	choirmaster = "attack_bass",
	grandorganist = "attack_bass",
}

function Music.VoiceAttackSfx(voice: string?): string
	if typeof(voice) == "string" and VOICE_SFX_REGISTER[voice] then
		return VOICE_SFX_REGISTER[voice]
	end
	return "attack_tenor"
end

function Music.ResolveSfxId(key: string, isStudio: boolean): string
	local info = Music.Sfx[key]
	if not info then
		return ""
	end
	if info.AssetId ~= "" then
		return info.AssetId
	end
	if isStudio then
		return Music.LOCAL_PREFIX .. info.File
	end
	return ""
end

return Music
