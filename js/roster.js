/* Roblox-inspired singer roster, audition rules, and loadout persistence. */
(function (global) {
  const RARITIES = [
    { id: 'ensemble', name: 'Ensemble', label: 'Common', chance: 0.55 },
    { id: 'soloist', name: 'Soloist', label: 'Rare', chance: 0.30 },
    { id: 'principal', name: 'Principal', label: 'Epic', chance: 0.12 },
    { id: 'maestro', name: 'Maestro', label: 'Legendary', chance: 0.03 },
  ];

  const DEFAULT_UPGRADES = {
    single: [['Breath', 'Long Line', 'Soaring Phrase'], ['Clear Tone', 'Full Voice', 'Ringing Tone']],
    rapid: [['Quick Breath', 'Light Touch', 'Fleet Voice'], ['Double Note', 'Fast Passage', 'Brilliant Run']],
    gold: [['Sharp Eyes', 'Quick Hands', 'Perfect Timing'], ['Tip Jar', 'Encore Tips', 'Full House Tips']],
    slow: [['Held Note', 'Long Hold', 'Suspended Note'], ['Dragging Beat', 'Slow March', 'Deep Ritardando']],
    splash: [['Wide Sound', 'Open Sound', 'Hall Sound'], ['Louder Chord', 'Full Chord', 'Thunder Chord']],
    aura: [['Warm Up', 'Blend In', 'Section Sound'], ['Encourage', 'Inspire', 'Lead the Section']],
    chain: [['Bright Tone', 'Carrying Tone', 'Ringing Chord'], ['Harmony Echo', 'Chord Echo', 'Full Chord Echo']],
    heavy: [['Steady Beat', 'Strong Beat', 'Driving Beat'], ['Heavy Blow', 'Crushing Blow', 'Armor Breaker']],
    tempo: [['Cue Lights', 'Quick Change', 'Show Time'], ['Stage Cue', 'Blackout Hit', 'Final Cue']],
    baritone: [['Deep Chest', 'Open Throat', 'Resonant Hall'], ['Heavy Step', 'Grounded Tone', 'Foundation']],
    countertenor: [['High Range', 'Clear Air', 'Bell Tone'], ['Quick Trill', 'Ornament', 'Coloratura']],
    accompanist: [['Steady Tempo', 'Allegro', 'Vivace'], ['Full Chords', 'Arpeggio', 'Grand Finale']],
    primadonna: [['Stage Presence', 'Grand Entrance', 'Star Power'], ['Swelling Phrase', 'Climax', 'Ovations']],
  };
  const PATH_LABELS = {
    single: ['Breath', 'Tone'],
    rapid: ['Agility', 'Runs'],
    gold: ['Focus', 'Tips'],
    slow: ['Reach', 'Ritardando'],
    splash: ['Spread', 'Power'],
    aura: ['Support', 'Lead'],
    chain: ['Tone', 'Harmony'],
    heavy: ['Tempo', 'Weight'],
    tempo: ['Cues', 'Calls'],
    baritone: ['Chest', 'Weight'],
    countertenor: ['Range', 'Trill'],
    accompanist: ['Tempo', 'Chords'],
    primadonna: ['Presence', 'Crescendo'],
  };

  // id|name|rarity|cost|range|fire rate|damage|archetype|trill|splash|aura range|aura damage|aura speed|gold/kill
  const DATA = [
    ['soprano', 'Soprano', 'ensemble', 55, 140, .7, 16, 'soprano'],
    ['alto', 'Alto', 'ensemble', 75, 110, 1, 6, 'alto'],
    ['tenor', 'Tenor', 'soloist', 75, 125, 1.25, 20, 'tenor', 0, 58],
    ['bass', 'Bass', 'soloist', 100, Infinity, 1.6, 48, 'bass'],
    ['andy', 'Choir Andy', 'maestro', 190, 250, 2.2, 25, 'andy'],
    ['baritone', 'Baritone', 'soloist', 85, 130, 1.35, 30, 'baritone'],
    ['countertenor', 'Countertenor', 'principal', 115, 170, .55, 6, 'countertenor', 3],
    ['accompanist', 'Accompanist', 'principal', 130, 120, 1.1, 8, 'accompanist', 0, 0, 170, 0, .2],
    ['primadonna', 'Prima Donna', 'maestro', 180, 230, 1.9, 34, 'primadonna', 0, 64],
    ['mezzo', 'Mezzo-Soprano', 'ensemble', 60, 130, .75, 13, 'single'],
    ['frosh', 'Frosh Singer', 'ensemble', 40, 110, .85, 10, 'single'],
    ['scholar', 'Choral Scholar', 'ensemble', 50, 125, .75, 12, 'single'],
    ['boysoprano', 'Boy Soprano', 'ensemble', 50, 150, .65, 6, 'rapid', 2],
    ['pageturner', 'Page Turner', 'ensemble', 65, 100, 1.1, 6, 'gold', 0, 0, 0, 0, 0, 1],
    ['librarian', 'Music Librarian', 'ensemble', 70, 120, 1.15, 9, 'slow'],
    ['balladeer', 'Folk Balladeer', 'ensemble', 70, 135, .85, 15, 'single'],
    ['madrigal', 'Madrigal Singer', 'ensemble', 75, 115, 1.2, 11, 'splash', 0, 40],
    ['sectionleader', 'Section Leader', 'ensemble', 80, 110, 1.3, 7, 'aura', 0, 0, 150, .15, .1],
    ['scat', 'Scat Singer', 'ensemble', 65, 120, .55, 5, 'rapid', 2],
    ['clarinetist', 'Clarinetist', 'ensemble', 70, 130, .75, 13, 'single'],
    ['flutist', 'Flute Soloist', 'ensemble', 75, 145, .6, 6, 'rapid', 2],
    ['lyrictenor', 'Lyric Tenor', 'soloist', 90, 150, .95, 17, 'single'],
    ['beatboxer', 'Beatboxer', 'soloist', 95, 105, .6, 5, 'rapid', 2],
    ['falsettist', 'Falsettist', 'soloist', 100, 165, .85, 6, 'rapid', 3],
    ['gospel', 'Gospel Belter', 'soloist', 105, 120, 1.45, 17, 'splash', 0, 55],
    ['barbershop', 'Barbershop Lead', 'soloist', 95, 125, 1.05, 13, 'chain'],
    ['cellist', 'Concert Cellist', 'soloist', 110, 160, 1.55, 26, 'heavy'],
    ['violinist', 'First Violinist', 'soloist', 100, 150, .65, 7, 'rapid', 2],
    ['trumpeter', 'Brass Trumpeter', 'soloist', 110, Infinity, 1.9, 32, 'heavy'],
    ['stagemanager', 'Stage Manager', 'soloist', 90, 115, 1.25, 6, 'tempo', 0, 0, 150, 0, .12],
    ['profundo', 'Basso Profundo', 'principal', 140, Infinity, 2.1, 48, 'heavy'],
    ['cantor', 'Gregorian Cantor', 'principal', 130, 140, 1.65, 16, 'slow'],
    ['organist', 'Choir Organist', 'principal', 145, 150, 1.35, 14, 'splash', 0, 60],
    ['harpsichordist', 'Harpsichordist', 'principal', 135, 140, .9, 6, 'rapid', 3],
    ['harpist', 'Concert Harpist', 'principal', 135, 155, .95, 11, 'chain'],
    ['hornist', 'French Hornist', 'principal', 140, 170, 1.7, 28, 'heavy'],
    ['timpanist', 'Timpanist', 'principal', 150, 130, 1.85, 18, 'splash', 0, 75],
    ['concertmaster', 'Concertmaster', 'maestro', 200, 190, .9, 8, 'rapid', 3],
    ['choirmaster', 'Choirmaster', 'maestro', 210, 160, 1.55, 10, 'aura', 0, 0, 220, .3, .1],
    ['grandorganist', 'Grand Organist', 'maestro', 220, Infinity, 2, 28, 'splash', 0, 70],
  ];

  const RARITY_COSTS = {
    ensemble: { range: [40, 100, 240], damage: [45, 115, 270] },
    soloist: { range: [50, 130, 310], damage: [55, 150, 350] },
    principal: { range: [65, 170, 410], damage: [75, 195, 460] },
    maestro: { range: [80, 220, 550], damage: [90, 250, 620] },
  };

  const FX = {
    single: {
      range: [{ range: 20 }, { range: 25 }, { range: 35, fireRateMult: .9 }],
      damage: [{ damage: 4 }, { damage: 6 }, { damage: 10, chainJumps: 1, chainRange: 100 }],
    },
    rapid: {
      range: [{ range: 20 }, { range: 25, fireRateMult: .9 }, { range: 30, fireRateMult: .85 }],
      damage: [{ damage: 1 }, { damage: 2, trill: 1 }, { damage: 2 }],
    },
    splash: {
      range: [{ range: 20 }, { range: 25, splash: 8 }, { range: 30, splash: 10 }],
      damage: [{ damage: 5, splash: 6 }, { damage: 8 }, { damage: 12, splashSlowDuration: 1, splashSlowMult: .65 }],
    },
    chain: {
      range: [{ range: 20 }, { range: 25 }, { range: 30 }],
      damage: [{ damage: 3, chainJumps: 1, chainRange: 100 }, { damage: 4, chainJumps: 2, chainRange: 110 }, { damage: 6, chainJumps: 3, chainRange: 125 }],
    },
    heavy: {
      range: [{ fireRateMult: .85 }, { fireRateMult: .85 }, { fireRateMult: .85, chainJumps: 1, chainRange: 90 }],
      damage: [{ damage: 10 }, { damage: 14, hitSlowDuration: .9, hitSlowMult: .7 }, { damage: 20, hitSlowDuration: 1.3, hitSlowMult: .55, knockbackFolk: 30 }],
    },
    slow: {
      range: [{ range: 20 }, { range: 25 }, { range: 30, hitSlowDuration: .8, hitSlowMult: .75 }],
      damage: [{ hitSlowDuration: .8, hitSlowMult: .7 }, { damage: 4, hitSlowDuration: 1.2, hitSlowMult: .6 }, { damage: 8, hitSlowDuration: 1.8, hitSlowMult: .5 }],
    },
    gold: {
      range: [{ range: 20 }, { range: 20, fireRateMult: .9 }, { range: 25, fireRateMult: .85 }],
      damage: [{ goldPerKill: 1 }, { goldPerKill: 2, damage: 2 }, { goldPerKill: 3, damage: 3 }],
    },
    aura: {
      range: [{ auraRange: 25 }, { auraRange: 30, range: 15 }, { auraRange: 40, auraFireRateBonus: .1 }],
      damage: [{ auraDamageBonus: .08 }, { damage: 3, auraDamageBonus: .1 }, { damage: 5, auraDamageBonus: .12 }],
    },
    tempo: {
      range: [{ auraFireRateBonusSet: .08, auraRange: 20 }, { auraFireRateBonusSet: .08 }, { auraFireRateBonusSet: .1, auraRange: 30 }],
      damage: [{ damage: 3 }, { damage: 4, hitSlowDuration: .6, hitSlowMult: .75 }, { damage: 6, hitSlowDuration: 1, hitSlowMult: .65 }],
    },
    baritone: {
      range: [{ range: 20 }, { range: 25, damage: 4 }, { range: 30, splashMax: 40 }],
      damage: [{ damage: 8, hitSlowDuration: .6, hitSlowMult: .75 }, { damage: 12, hitSlowDuration: 1, hitSlowMult: .65 }, { damage: 18, hitSlowDuration: 1.4, hitSlowMult: .55, knockbackFolk: 30 }],
    },
    countertenor: {
      range: [{ range: 20 }, { range: 25 }, { range: 35, chainJumps: 1, chainRange: 90 }],
      damage: [{ damage: 2 }, { damage: 2, trillSet: 4 }, { damage: 3, trillSet: 5 }],
    },
    accompanist: {
      range: [{ auraFireRateBonusSet: .25, auraRange: 20 }, { auraFireRateBonusSet: .3 }, { auraFireRateBonusSet: .35, auraRange: 30 }],
      damage: [{ damage: 4 }, { damage: 5, splashMax: 36 }, { damage: 8, splashMax: 50 }],
    },
    primadonna: {
      range: [{ range: 25 }, { range: 30, splash: 10 }, { range: 40, splashSlowDuration: 1, splashSlowMult: .6 }],
      damage: [{ damage: 10 }, { damage: 14, stunDurationSet: .35 }, { damage: 22, splash: 12, stunDurationSet: .6 }],
    },
  };
  FX.rapid.damage = [{ damage: 1 }, { damage: 2, trill: 1 }, { damage: 2 }];
  FX.rapid.damage[0].damage = 1;
  FX.rapid.damage[1].damage = 2;
  FX.rapid.damage[2].damage = 2;
  FX.rapid.range[0].range = 20;
  FX.rapid.range[1].range = 25;
  FX.rapid.range[2].range = 30;
  FX.rapid.damageBonus = { beatboxer: [2, 2, 3], falsettist: [2, 2, 3], concertmaster: [2, 2, 3] };

  const OVERRIDES = {
    mezzo: [['Breath', 'Long Line', 'Soaring Phrase'], ['Clear Tone', 'Full Voice', 'Ringing Tone']],
    frosh: [['Breath', 'Long Line', 'Soaring Phrase'], ['Clear Tone', 'Full Voice', 'Ringing Tone']],
    scholar: [['Breath', 'Long Line', 'Soaring Phrase'], ['Clear Tone', 'Full Voice', 'Ringing Tone']],
    balladeer: [['Breath', 'Long Line', 'Soaring Phrase'], ['Clear Tone', 'Full Voice', 'Ringing Tone']],
    clarinetist: [['Breath', 'Long Line', 'Soaring Phrase'], ['Clear Tone', 'Full Voice', 'Ringing Tone']],
    lyrictenor: [['Breath', 'Long Line', 'Soaring Phrase'], ['Clear Tone', 'Full Voice', 'Ringing Tone']],
    pageturner: [['Sharp Eyes', 'Quick Hands', 'Perfect Timing'], ['Tip Jar', 'Encore Tips', 'Full House Tips']],
    boysoprano: [['Quick Breath', 'Light Touch', 'Fleet Voice'], ['Double Note', 'Fast Passage', 'Brilliant Run']],
    scat: [['Quick Breath', 'Light Touch', 'Fleet Voice'], ['Double Note', 'Fast Passage', 'Brilliant Run']],
    flutist: [['Quick Breath', 'Light Touch', 'Fleet Voice'], ['Double Note', 'Fast Passage', 'Brilliant Run']],
    beatboxer: [['Quick Breath', 'Light Touch', 'Fleet Voice'], ['Double Note', 'Fast Passage', 'Brilliant Run']],
    falsettist: [['Quick Breath', 'Light Touch', 'Fleet Voice'], ['Double Note', 'Fast Passage', 'Brilliant Run']],
    violinist: [['Quick Breath', 'Light Touch', 'Fleet Voice'], ['Double Note', 'Fast Passage', 'Brilliant Run']],
    harpsichordist: [['Quick Breath', 'Light Touch', 'Fleet Voice'], ['Double Note', 'Fast Passage', 'Brilliant Run']],
    concertmaster: [['Quick Breath', 'Light Touch', 'Fleet Voice'], ['Double Note', 'Fast Passage', 'Brilliant Run']],
    madrigal: [['Wide Sound', 'Open Sound', 'Hall Sound'], ['Louder Chord', 'Full Chord', 'Thunder Chord']],
    gospel: [['Wide Sound', 'Open Sound', 'Hall Sound'], ['Louder Chord', 'Full Chord', 'Thunder Chord']],
    organist: [['Wide Sound', 'Open Sound', 'Hall Sound'], ['Louder Chord', 'Full Chord', 'Thunder Chord']],
    timpanist: [['Wide Sound', 'Open Sound', 'Hall Sound'], ['Louder Chord', 'Full Chord', 'Thunder Chord']],
    grandorganist: [['Wide Sound', 'Open Sound', 'Hall Sound'], ['Louder Chord', 'Full Chord', 'Thunder Chord']],
    barbershop: [['Bright Tone', 'Carrying Tone', 'Ringing Chord'], ['Harmony Echo', 'Chord Echo', 'Full Chord Echo']],
    harpist: [['Bright Tone', 'Carrying Tone', 'Ringing Chord'], ['Harmony Echo', 'Chord Echo', 'Full Chord Echo']],
    cellist: [['Steady Beat', 'Strong Beat', 'Driving Beat'], ['Heavy Blow', 'Crushing Blow', 'Armor Breaker']],
    trumpeter: [['Steady Beat', 'Strong Beat', 'Driving Beat'], ['Heavy Blow', 'Crushing Blow', 'Armor Breaker']],
    profundo: [['Steady Beat', 'Strong Beat', 'Driving Beat'], ['Heavy Blow', 'Crushing Blow', 'Armor Breaker']],
    hornist: [['Steady Beat', 'Strong Beat', 'Driving Beat'], ['Heavy Blow', 'Crushing Blow', 'Armor Breaker']],
    stagemanager: [['Cue Lights', 'Quick Change', 'Show Time'], ['Stage Cue', 'Blackout Hit', 'Final Cue']],
    librarian: [['Held Note', 'Long Hold', 'Suspended Note'], ['Dragging Beat', 'Slow March', 'Deep Ritardando']],
    baritone: [['Deep Chest', 'Open Throat', 'Resonant Hall'], ['Heavy Step', 'Grounded Tone', 'Foundation']],
    countertenor: [['High Range', 'Clear Air', 'Bell Tone'], ['Quick Trill', 'Ornament', 'Coloratura']],
    accompanist: [['Steady Tempo', 'Allegro', 'Vivace'], ['Full Chords', 'Arpeggio', 'Grand Finale']],
    primadonna: [['Stage Presence', 'Grand Entrance', 'Star Power'], ['Swelling Phrase', 'Climax', 'Ovations']],
    cantor: [['Held Note', 'Long Hold', 'Suspended Note'], ['Dragging Beat', 'Slow March', 'Deep Ritardando']],
  };

  const CHARACTERS = DATA.map((row) => {
    const [id, name, rarity, cost, range, fireRate, damage, archetype, trill, splash, auraRange, auraDamageBonus, auraFireRateBonus, goldPerKill] = row;
    const archetypeFx = FX[archetype] || FX.single;
    const fx = {
      range: archetypeFx.range.map((step) => Object.assign({}, step)),
      damage: archetypeFx.damage.map((step) => Object.assign({}, step)),
    };
    const rapidDamage = {
      beatboxer: [2, 2, 3], falsettist: [2, 2, 3], violinist: [2, 2, 3],
      harpsichordist: [2, 2, 3], concertmaster: [2, 2, 3],
    }[id];
    if (rapidDamage) rapidDamage.forEach((value, i) => { fx.damage[i].damage = value; });
    if (['falsettist', 'violinist', 'harpsichordist', 'concertmaster'].includes(id)) fx.damage[2].trill = 1;
    return {
      id, name, rarity, cost, range, fireRate, damage, archetype,
      trill: trill || 0, splash: splash || 0, auraRange: auraRange || 0,
      auraDamageBonus: auraDamageBonus || 0, auraFireRateBonus: auraFireRateBonus || 0,
      goldPerKill: goldPerKill || 0,
      pathLabels: PATH_LABELS[archetype] || PATH_LABELS.single,
      projectileSpeed: ({ soprano: 380, alto: 300, tenor: 340, bass: 520, andy: 420, baritone: 400, countertenor: 460, primadonna: 380 })[id] || 360,
      defaultTarget: ({ tenor: 'closest', bass: 'strongest', accompanist: 'closest', primadonna: 'strongest', countertenor: 'front', trumpet: 'front' })[id] || 'front',
      upgrades: OVERRIDES[id] || DEFAULT_UPGRADES[archetype] || DEFAULT_UPGRADES.single,
      fx,
    };
  });

  const STORAGE_KEY = 'pn_roster_v1';
  const RARITY_ORDER = RARITIES.map((r) => r.id);

  function freshProfile() {
    return {
      tickets: 0,
      owned: { soprano: true, alto: true, tenor: true, bass: true },
      ranks: {},
      duplicates: {},
      sinceRare: 0,
      sinceEpic: 0,
      pulls: 0,
      loadout: ['soprano', 'alto', 'tenor', 'bass', null],
      tutorialGiftClaimed: false,
    };
  }

  function normalizeProfile(value) {
    const p = freshProfile();
    if (!value || typeof value !== 'object') return p;
    p.tickets = Math.max(0, Math.floor(Number(value.tickets) || 0));
    p.sinceRare = Math.max(0, Math.floor(Number(value.sinceRare) || 0));
    p.sinceEpic = Math.max(0, Math.floor(Number(value.sinceEpic) || 0));
    p.pulls = Math.max(0, Math.floor(Number(value.pulls) || 0));
    p.tutorialGiftClaimed = !!value.tutorialGiftClaimed;
    const known = new Set(CHARACTERS.map((c) => c.id));
    if (value.owned && typeof value.owned === 'object') {
      Object.keys(value.owned).forEach((id) => {
        if (known.has(id) && value.owned[id]) p.owned[id] = true;
      });
    }
    ['ranks', 'duplicates'].forEach((key) => {
      if (value[key] && typeof value[key] === 'object') {
        Object.keys(value[key]).forEach((id) => {
          if (known.has(id)) p[key][id] = Math.max(0, Math.floor(Number(value[key][id]) || 0));
        });
      }
    });
    if (Array.isArray(value.loadout)) {
      p.loadout = Array.from({ length: 5 }, (_, i) => {
        const id = value.loadout[i];
        return typeof id === 'string' && known.has(id) && p.owned[id] ? id : null;
      });
      const seen = new Set();
      p.loadout = p.loadout.map((id) => {
        if (!id || seen.has(id)) return null;
        seen.add(id);
        return id;
      });
      p.loadout = p.loadout.map((id) => {
        if (id) return id;
        const replacement = DATA.find(([id]) => p.owned[id] && !seen.has(id));
        if (!replacement) return null;
        seen.add(replacement[0]);
        return replacement[0];
      });
    }
    return p;
  }

  function load() {
    try {
      const raw = global.localStorage && global.localStorage.getItem(STORAGE_KEY);
      return normalizeProfile(raw ? JSON.parse(raw) : null);
    } catch (error) {
      console.error('Unable to load singer collection:', error);
      return freshProfile();
    }
  }

  let profile = load();
  function save() {
    try {
      global.localStorage.setItem(STORAGE_KEY, JSON.stringify(profile));
      return true;
    } catch (error) {
      console.error('Unable to save singer collection:', error);
      return false;
    }
  }

  function character(id) { return CHARACTERS.find((c) => c.id === id) || null; }
  function rank(id) { return Math.min(5, 1 + (profile.ranks[id] || 0)); }
  function rarityIndex(id) { return RARITY_ORDER.indexOf(id); }
  function rollRarity() {
    const roll = Math.random();
    let total = 0;
    for (let i = 0; i < RARITIES.length; i++) {
      total += RARITIES[i].chance;
      if (roll < total) return i;
    }
    return RARITIES.length - 1;
  }
  function pullOne() {
    let tier = rollRarity();
    let pity = '';
    if (profile.sinceEpic + 1 >= 10 && tier < 2) {
      tier = Math.random() < .2 ? 3 : 2;
      pity = 'Epic pity';
    } else if (profile.sinceRare + 1 >= 5 && tier < 1) {
      tier = 1;
      pity = 'Rare pity';
    }
    const pool = CHARACTERS.filter((c) => rarityIndex(c.rarity) === tier);
    const c = pool[Math.floor(Math.random() * pool.length)];
    profile.pulls++;
    profile.sinceRare = tier >= 1 ? 0 : profile.sinceRare + 1;
    profile.sinceEpic = tier >= 2 ? 0 : profile.sinceEpic + 1;
    let outcome;
    let refund = 0;
    if (!profile.owned[c.id]) {
      profile.owned[c.id] = true;
      profile.ranks[c.id] = 0;
      profile.duplicates[c.id] = 0;
      outcome = 'new';
    } else if (rank(c.id) >= 5) {
      refund = 35;
      profile.tickets += refund;
      outcome = 'refund';
    } else {
      const currentRank = rank(c.id);
      const count = (profile.duplicates[c.id] || 0) + 1;
      const needed = [0, 5, 10, 15, 20][currentRank];
      if (count >= needed) {
        profile.ranks[c.id] = (profile.ranks[c.id] || 0) + 1;
        profile.duplicates[c.id] = 0;
        outcome = 'rank-up';
      } else {
        profile.duplicates[c.id] = count;
        outcome = 'duplicate';
      }
    }
    const currentRank = rank(c.id);
    return {
      character: c,
      rarity: RARITIES[rarityIndex(c.rarity)],
      outcome,
      rank: currentRank,
      duplicates: profile.duplicates[c.id] || 0,
      needed: currentRank < 5 ? [0, 5, 10, 15, 20][currentRank] : 0,
      refund,
      pity,
    };
  }

  function pull(count) {
    const cost = count === 5 ? 450 : count === 1 ? 100 : 0;
    if (!cost) return { ok: false, message: 'Choose one or five auditions.' };
    if (profile.tickets < cost) return { ok: false, message: 'You need ' + cost + ' tickets.' };
    profile.tickets -= cost;
    const results = Array.from({ length: count }, pullOne);
    save();
    return { ok: true, cost, ticketsRemaining: profile.tickets, results };
  }

  function equip(slot, id) {
    if (slot < 0 || slot > 4 || !profile.owned[id]) return false;
    const previous = profile.loadout[slot];
    const existing = profile.loadout.indexOf(id);
    profile.loadout[slot] = id;
    if (existing >= 0 && existing !== slot) profile.loadout[existing] = previous;
    save();
    return true;
  }

  function unlock(id) {
    if (!character(id)) return false;
    profile.owned[id] = true;
    if (!profile.loadout.includes(id)) {
      const empty = profile.loadout.indexOf(null);
      if (empty >= 0) profile.loadout[empty] = id;
    }
    save();
    return true;
  }

  function loadout() { return profile.loadout.slice(); }
  function shopIds() { return profile.loadout.filter((id) => id && profile.owned[id]); }
  function addClearReward(levelId) {
    let reward = 100;
    if (!profile.tutorialGiftClaimed) {
      profile.tutorialGiftClaimed = true;
      reward += 450;
    }
    profile.tickets += reward;
    save();
    return reward;
  }

  global.PNRoster = {
    CHARACTERS, RARITIES, RARITY_COSTS, DATA, FX, STORAGE_KEY,
    character, rank, loadout, shopIds, pull, equip, unlock, addClearReward,
    get profile() { return profile; },
    save,
  };
})(typeof window !== 'undefined' ? window : globalThis);
