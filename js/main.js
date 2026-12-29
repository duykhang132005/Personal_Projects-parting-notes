/* Parting Notes: title / adventure / play loop */
(function () {
  const canvas = document.getElementById('game');
  const ctx = canvas.getContext('2d');

  let map = null;
  let director = null;
  let currentLevel = null;
  let pendingNextLevelId = null;
  const effects = [];
  const TIPS_KEY = 'parting-notes-seen-tips';

  function audio() {
    return typeof PNAudio !== 'undefined' ? PNAudio : null;
  }

  function spawnFloat(x, y, text, color, life) {
    effects.push({
      kind: 'float',
      x: x,
      y: y,
      text: text,
      color: color || '#f3efe4',
      life: life != null ? life : 0.7,
      maxLife: life != null ? life : 0.7,
      vy: -28,
    });
  }

  function tipsSeen() {
    try {
      return localStorage.getItem(TIPS_KEY) === '1';
    } catch (_) {
      return false;
    }
  }

  function markTipsSeen() {
    try {
      localStorage.setItem(TIPS_KEY, '1');
    } catch (_) {}
  }

  // The Music and Effects volume sliders use arrow, Home/End and Page keys themselves, so game
  // hotkeys stay quiet while either has focus (Esc still works).
  function isVolumeSlider(el) {
    return !!(el && el.matches && el.matches('[data-music-volume], [data-sfx-volume]'));
  }

  function isPlayHelpOpen() {
    const ov = document.getElementById('play-help-overlay');
    return !!(ov && !ov.hidden);
  }

  function isSettingsOpen() {
    const ov = document.getElementById('settings-overlay');
    return !!(ov && !ov.hidden);
  }

  // Where keyboard focus was before a dialog opened, so closing it can put focus back.
  let playHelpReturnFocus = null;
  let settingsReturnFocus = null;
  // Encore best when the current run began; decides "New best!" on the results screen.
  let encoreStartBest = 0;
  let onboardReturnFocus = null;

  function restoreFocus(el) {
    if (el && el.isConnected && !el.disabled && typeof el.focus === 'function') el.focus();
  }

  function openPlayHelp() {
    const ov = document.getElementById('play-help-overlay');
    if (!ov) return;
    if (ov.hidden) playHelpReturnFocus = document.activeElement;
    ov.hidden = false;
    const closeBtn = document.getElementById('btn-play-help-close');
    if (closeBtn) closeBtn.focus();
  }

  function closePlayHelp() {
    const ov = document.getElementById('play-help-overlay');
    if (!ov) return;
    const wasOpen = !ov.hidden;
    hideResetConfirm(false);
    const status = document.getElementById('help-reset-status');
    if (status) status.textContent = '';
    ov.hidden = true;
    if (wasOpen) {
      restoreFocus(playHelpReturnFocus);
      playHelpReturnFocus = null;
    }
  }

  function openSettings() {
    const ov = document.getElementById('settings-overlay');
    if (!ov) return;
    if (ov.hidden) settingsReturnFocus = document.activeElement;
    ov.hidden = false;
    document.getElementById('btn-settings-close')?.focus();
  }

  function closeSettings() {
    const ov = document.getElementById('settings-overlay');
    if (!ov || ov.hidden) return;
    ov.hidden = true;
    restoreFocus(settingsReturnFocus);
    settingsReturnFocus = null;
  }

  let recordsReturnFocus = null;

  function isRecordsOpen() {
    const ov = document.getElementById('records-overlay');
    return !!(ov && !ov.hidden);
  }

  function openRecords() {
    const ov = document.getElementById('records-overlay');
    if (!ov) return;
    PNUI.renderRecords();
    if (ov.hidden) recordsReturnFocus = document.activeElement;
    ov.hidden = false;
    document.getElementById('btn-records-close')?.focus();
  }

  function closeRecords() {
    const ov = document.getElementById('records-overlay');
    if (!ov || ov.hidden) return;
    ov.hidden = true;
    restoreFocus(recordsReturnFocus);
    recordsReturnFocus = null;
  }

  function isResetConfirmOpen() {
    const box = document.getElementById('help-reset-confirm');
    return !!(box && !box.hidden);
  }

  function showResetConfirm() {
    const box = document.getElementById('help-reset-confirm');
    const btn = document.getElementById('btn-help-reset-stats');
    const status = document.getElementById('help-reset-status');
    if (!box || !btn) return;
    if (status) status.textContent = '';
    btn.hidden = true;
    box.hidden = false;
    document.getElementById('btn-help-reset-cancel')?.focus();
  }

  function hideResetConfirm(refocus) {
    const box = document.getElementById('help-reset-confirm');
    const btn = document.getElementById('btn-help-reset-stats');
    if (box) box.hidden = true;
    if (btn) {
      btn.hidden = false;
      if (refocus) btn.focus();
    }
  }

  /** Shared by the Help reset and the debug reset: clears stats and the Encore best, then refreshes readouts. */
  function resetStats() {
    PNStats.resetAll();
    encoreStartBest = 0;
    if (PNUI.refreshEncoreBest) PNUI.refreshEncoreBest();
    if (state.screen === 'adventure') PNUI.renderAdventure(startLevel);
    if (state.screen === 'play' && director) PNUI.renderHud(state, director);
  }

  function isOnboardingOpen() {
    const ov = document.getElementById('onboard-overlay');
    return !!(ov && !ov.hidden);
  }

  function hideOnboarding() {
    const ov = document.getElementById('onboard-overlay');
    if (ov) {
      const wasOpen = !ov.hidden;
      ov.hidden = true;
      ov.classList.remove('visible');
      if (wasOpen) {
        restoreFocus(onboardReturnFocus);
        onboardReturnFocus = null;
      }
    }
  }

  function showOnboardingIfNeeded(level) {
    if (!level || level.id !== 'approach') return;
    if (tipsSeen()) return;
    const ov = document.getElementById('onboard-overlay');
    if (!ov) return;
    onboardReturnFocus = document.activeElement;
    ov.hidden = false;
    ov.classList.add('visible');
    const tipNextBtn = document.getElementById('btn-tip-next');
    if (tipNextBtn) tipNextBtn.focus();
    // Reset to first step
    ov.querySelectorAll('[data-tip-step]').forEach(function (el, i) {
      el.hidden = i !== 0;
    });
    ov.dataset.step = '0';
    const nextBtn = document.getElementById('btn-tip-next');
    if (nextBtn) nextBtn.textContent = 'Next';
  }


  const state = {
    screen: 'title',
    lives: 20,
    gold: 100,
    enemies: [],
    towers: [],
    projectiles: [],
    occupied: Object.create(null),
    selectedType: null,
    hoverCell: null,
    selectedTower: null,
    paused: false,
    speed: 1,
    status: 'playing',
    message: '',
    // Game-time seconds since the first wave started (scaled by speed, frozen while paused).
    runTime: 0,
  };

  let last = performance.now();
  let raf = 0;

  // Living notes, built at most once until something changes: update() clears it each frame,
  // and spawns, leaks and kills clear it too, so every caller sees exactly what a fresh filter
  // would give (same combat), without a new array per tower and per projectile.
  let livingCache = null;
  function livingEnemies() {
    if (!livingCache) livingCache = state.enemies.filter((e) => e.alive);
    return livingCache;
  }
  function invalidateLiving() {
    livingCache = null;
  }

  function focusPrimary(el) {
    if (!el || el.hidden || el.disabled || typeof el.focus !== 'function') return;
    try {
      el.focus({ focusVisible: true });
    } catch (_) {
      el.focus();
    }
  }

  function isFocusedInside(id) {
    const el = document.getElementById(id);
    return !!(el && !el.hidden && el.contains(document.activeElement));
  }

  // True when an end or win screen held focus as it closed, so the next screen can place it sensibly.
  let endFocusPending = false;
  function noteEndFocus() {
    if (isFocusedInside('end-overlay') || isFocusedInside('screen-transition') || isFocusedInside('screen-congrats')) {
      endFocusPending = true;
    }
  }
  function hideEnd() {
    noteEndFocus();
    const ov = document.getElementById('end-overlay');
    if (ov) {
      ov.hidden = true;
      ov.classList.remove('visible');
    }
  }

  // After an end or win screen closes: next stage / Retry lands on Start wave, Adventure on the map node, Title on Play.
  function settleEndFocus(target) {
    if (!endFocusPending) return;
    endFocusPending = false;
    if (target && typeof target.focus === 'function') target.focus();
  }

  function showEnd(kind, text) {
    const ov = document.getElementById('end-overlay');
    const title = document.getElementById('end-title');
    const msg = document.getElementById('end-msg');
    const again = document.getElementById('btn-restart');
    if (title) title.textContent = kind;
    if (msg) msg.textContent = text;
    // "Play again" after a win (Carol finale too), "Retry" after a loss or Encore over.
    if (again) again.textContent = PNRules.endPrimaryLabel(kind);
    if (ov) {
      ov.hidden = false;
      ov.classList.add('visible');
    }
    // Keyboard and screen reader users land on the first action; its description reads the result.
    focusPrimary(again);
    const a = audio();
    if (a) {
      if (kind === 'Victory') a.win();
      else if (kind === 'Defeat') a.lose();
    }
  }

  function goTitle() {
    closePlayHelp();
    noteEndFocus();
    state.screen = 'title';
    state.paused = true;
    hideOnboarding();
    PNUI.showScreen('title');
    const a = audio();
    if (a && a.bgmStart) a.bgmStart('title');
    settleEndFocus(document.getElementById('btn-adventure'));
  }

  // keepPage: coming back from the Dictionary keeps the page the player was on. Otherwise the map
  // opens on the page with the next uncleared stage (highlighted, without moving focus).
  function goAdventure(keepPage) {
    closePlayHelp();
    state.screen = 'adventure';
    state.paused = true;
    hideOnboarding();
    hideEnd(); // before the screen swap, so a focused end card hands focus to the map
    PNUI.showScreen('adventure');
    if (keepPage !== true && PNUI.selectNextUnclearedPage) PNUI.selectNextUnclearedPage();
    PNUI.renderAdventure(startLevel);
    playMapMusic();
    const mapEl = document.getElementById('adv-map');
    settleEndFocus(mapEl && (mapEl.querySelector('.adv-node.is-focused') || mapEl.querySelector('.adv-node:not(:disabled)')));
  }

  // Each map page has its own excerpt; paging switches it (same file: no restart).
  function playMapMusic() {
    const a = audio();
    if (!a || !a.bgmStart) return;
    const page = PNUI.getAdventurePage ? PNUI.getAdventurePage() : 0;
    const track = PNLevels.pageTrackUrl ? PNLevels.pageTrackUrl(page) : null;
    a.bgmStart('adventure', track ? { track } : null);
  }

  let dictReturn = 'title';

  function goDictionary(from) {
    dictReturn = from === 'adventure' ? 'adventure' : 'title';
    state.screen = 'dictionary';
    state.paused = true;
    hideOnboarding();
    PNUI.showScreen('dictionary');
    const a = audio();
    if (a && a.bgmStart) a.bgmStart('title');
    PNUI.renderDictionary({ tab: 'singers' });
  }

  function leaveDictionary() {
    if (dictReturn === 'adventure') goAdventure(true);
    else goTitle();
  }

  // "New record!" line on the win screens (stage transition and the Closing Night congrats).
  function setRecordBadge(improved) {
    let text = '';
    if (improved && improved.length) {
      const what = improved.length === 2
        ? 'Best lives left and best time.'
        : improved[0] === 'lives' ? 'Best lives left.' : 'Best time.';
      text = 'New record! ' + what;
    }
    document.querySelectorAll('[data-record-badge]').forEach((el) => {
      el.textContent = text;
      el.hidden = !text;
    });
  }

  function showLevelTransition(cleared, next, ticketReward) {
    pendingNextLevelId = next ? next.id : null;
    hideEnd();
    state.screen = 'transition';
    state.paused = true;
    const ax = audio();
    if (ax) {
      ax.win();
    }
    const kicker = document.getElementById('transition-kicker');
    const title = document.getElementById('transition-title');
    const fromEl = document.getElementById('transition-from');
    const toName = document.getElementById('transition-to-name');
    const body = document.getElementById('transition-body');
    const cont = document.getElementById('btn-transition-continue');
    if (kicker) {
      kicker.textContent = cleared && cleared.act && next && next.act
        ? 'Stave ' + (cleared.actIndex + 1) + ' → ' + (next.actIndex + 1)
        : 'Movement ' + ((cleared && cleared.index) + 1) + ' → ' + ((next && next.index) + 1);
    }
    if (title) title.textContent = 'Stage cleared';
    if (fromEl) fromEl.textContent = cleared ? cleared.name + ': done' : '';
    if (toName) toName.textContent = next ? next.name : '';
    if (body) {
      body.textContent = next ? (next.blurb || 'The path continues.') : '';
      if (ticketReward) body.textContent += ' Earned ' + ticketReward + ' audition tickets.';
    }
    if (cont) {
      cont.hidden = !next;
      cont.textContent = next ? 'Enter ' + next.name : 'Continue';
    }
    PNUI.showScreen('transition');
    endFocusPending = false;
    focusPrimary(cont && !cont.hidden ? cont : document.getElementById('btn-transition-adventure'));
  }

  function goCongrats(ticketReward) {
    state.screen = 'congrats';
    state.paused = true;
    hideEnd();
    // Closing Night opens Choir Andy in both the collection and the shop.
    if (PNLevels.unlockTower) PNLevels.unlockTower('andy');
    if (window.PNRoster) PNRoster.unlock('andy');
    const body = document.querySelector('.congrats-body');
    if (body) {
      body.textContent =
        'You walked the choir from the lawn to Closing Night and held the stage ' +
        'against jazz, folk, and conductor Andy Clark. Andy joins the choir: ' +
        'hire him from the shop on your next run. The house is on its feet. ' +
        'A Christmas Carol is now open on the next map page.' +
        (ticketReward ? ' You earned ' + ticketReward + ' audition tickets.' : '');
    }
    PNUI.showScreen('congrats');
    endFocusPending = false;
    focusPrimary(document.getElementById('btn-congrats-adventure'));
    const a = audio();
    if (a) {
      if (a.bgmStart) a.bgmStart('title');
      a.win();
    }
  }

  // ---- Board fit and the shop drawer ----
  // The board takes the height left under the header and controls (width follows, 6:5).
  function fitBoard() {
    const scr = document.getElementById('screen-play');
    const stack = canvas.parentElement;
    if (!scr || scr.hidden || !stack) return;
    const top = stack.getBoundingClientRect().top + window.scrollY;
    const h = Math.max(240, Math.floor(window.innerHeight - top - 14));
    scr.style.setProperty('--board-h', h + 'px');
  }
  window.addEventListener('resize', fitBoard);
  // The header and controls can wrap mid-run (longer HUD text, narrow phones), which moves the
  // board without a window resize. Watch them, at most one refit per frame. fitBoard only sets
  // the board height, which does not resize these bars, so it cannot loop.
  if (typeof ResizeObserver === 'function') {
    let fitQueued = false;
    const ro = new ResizeObserver(() => {
      if (fitQueued) return;
      fitQueued = true;
      requestAnimationFrame(() => {
        fitQueued = false;
        fitBoard();
      });
    });
    document.querySelectorAll('#screen-play .top-bar').forEach((el) => ro.observe(el, { box: 'border-box' }));
  }

  function isNarrow() {
    return !!(window.matchMedia && window.matchMedia('(max-width: 720px)').matches);
  }

  let drawerOpen = true;
  function setDrawer(open, focusToggle) {
    drawerOpen = !!open;
    const drawer = document.getElementById('play-drawer');
    const body = document.getElementById('drawer-body');
    const btn = document.getElementById('btn-drawer');
    if (!drawer || !body || !btn) return;
    // Closing while focus is inside: put focus on the toggle so it is not lost.
    if (!drawerOpen && body.contains(document.activeElement)) focusToggle = true;
    body.hidden = !drawerOpen;
    drawer.classList.toggle('is-open', drawerOpen);
    btn.setAttribute('aria-expanded', drawerOpen ? 'true' : 'false');
    const label = btn.querySelector('[data-drawer-label]');
    if (label) label.textContent = drawerOpen ? 'Hide shop' : 'Show shop';
    if (focusToggle) btn.focus();
  }

  function startLevel(levelId) {
    const level = PNLevels.getLevel(levelId);
    if (!level) return;
    currentLevel = level;
    map = PNMap.createMap(level);
    canvas.width = map.width;
    canvas.height = map.height;
    encoreStartBest = level.endless && window.PNStats ? PNStats.getEncoreBest() : 0;
    if (PNUI.refreshEncoreBest) PNUI.refreshEncoreBest();
    director = PNWaves.createDirector(level.waves, {
      betweenDelay: level.betweenDelay || 5,
      generate: level.endless ? level.generateWave : null,
    });

    state.screen = 'play';
    state.lives = level.lives;
    state.gold = level.gold;
    state.enemies = [];
    invalidateLiving();
    state.towers = [];
    state.projectiles = [];
    state.occupied = Object.create(null);
    state.selectedTower = null;
    state.selectedType = null;
    state.paused = false;
    state.speed = 1;
    state.status = 'playing';
    state.message = '';
    state.runTime = 0;
    resetLivesAnnouncer();
    setRecordBadge(null);
    effects.length = 0;
    hideRestartConfirm(false);
    hideEnd();

    const title = document.getElementById('level-title');
    if (title) title.textContent = level.name;

    PNUI.resetShopIcons();
    PNUI.showScreen('play');
    fitBoard();
    // Phones start with the sheet open too, so the shop is easy to find.
    setDrawer(true);
    const aBgm = audio();
    if (aBgm && aBgm.bgmStart) {
      const bed = level && (level.id === 'closing' || level.index === 9) ? 'closing' : 'play';
      // Every stage brings its own excerpt (Carol staves their movement); it loads only now,
      // and a missing file falls back to the play bed, never to the menu theme.
      const track = PNLevels.trackUrl ? PNLevels.trackUrl(level) : null;
      aBgm.bgmStart(bed, track ? { track } : null);
    }
    PNUI.renderHud(state, director);
    PNUI.syncShop(state);
    PNUI.syncControls(state, director);
    const a = audio();
    if (a) {
      a.syncMuteButtons();
    }
    showOnboardingIfNeeded(level);
    if (isOnboardingOpen()) endFocusPending = false;
    else settleEndFocus(document.getElementById('btn-round'));
  }

  // Mid-run restart asks first; restart from a win or loss screen (Retry) does not.
  let restartWasPaused = false;

  function isRestartConfirmOpen() {
    const ov = document.getElementById('restart-overlay');
    return !!(ov && !ov.hidden);
  }

  function requestRestart() {
    if (!currentLevel) return;
    if (state.status !== 'playing') {
      restartLevel();
      return;
    }
    const ov = document.getElementById('restart-overlay');
    if (!ov || !ov.hidden) return;
    restartWasPaused = state.paused;
    state.paused = true;
    ov.hidden = false;
    PNUI.syncControls(state, director);
    document.getElementById('btn-restart-cancel')?.focus();
  }

  function hideRestartConfirm(refocus) {
    const ov = document.getElementById('restart-overlay');
    if (!ov || ov.hidden) return;
    ov.hidden = true;
    if (refocus) restoreFocus(document.getElementById('btn-restart-stage'));
  }

  function cancelRestart() {
    if (!isRestartConfirmOpen()) return;
    hideRestartConfirm(true);
    state.paused = restartWasPaused;
    if (director) PNUI.syncControls(state, director);
  }

  function confirmRestart() {
    hideRestartConfirm(false);
    restartLevel();
    restoreFocus(document.getElementById('btn-restart-stage'));
  }

  function restartLevel() {
    if (!currentLevel) return;
    startLevel(currentLevel.id);
  }

  function spawnNote(spawn) {
    let typeId = 'quarter';
    let style = 'normal';
    if (typeof spawn === 'string') {
      typeId = spawn;
    } else if (spawn && typeof spawn === 'object') {
      typeId = spawn.type || 'quarter';
      style = spawn.style || 'normal';
    }
    const enemy = PNEnemies.createEnemy(typeId, map.waypoints, style);
    // Encore (endless) waves scale HP and kill gold per wave.
    if (spawn && typeof spawn === 'object') {
      if (spawn.hpMult && spawn.hpMult !== 1) {
        enemy.maxHp = Math.max(1, Math.round(enemy.maxHp * spawn.hpMult));
        enemy.hp = enemy.maxHp;
      }
      if (spawn.goldMult && spawn.goldMult !== 1) {
        enemy.gold = Math.max(1, Math.round((enemy.gold || 0) * spawn.goldMult));
      }
    }
    state.enemies.push(enemy);
    invalidateLiving();
  }

  function isEndlessRun() {
    return !!(currentLevel && currentLevel.endless);
  }

  // Encore (endless) game over: results with waves survived and the best run.
  function endEndlessRun() {
    const survived = director ? director.wavesCleared() : 0;
    if (PNStats.submitEncoreWaves(survived) && PNUI.refreshEncoreBest) PNUI.refreshEncoreBest();
    // Compare with the best from when this run began (mid-run saves already raised the stored one).
    // Debug runs never save, so they never claim a new best.
    const newBest = PNStats.canWrite() && survived > encoreStartBest;
    const best = Math.max(PNStats.getEncoreBest(), PNStats.canWrite() ? survived : 0);
    state.message =
      'You held the stage for ' + survived + (survived === 1 ? ' wave' : ' waves') + '. ' +
      (newBest ? 'New best!' : 'Best: ' + best + (best === 1 ? ' wave.' : ' waves.'));
    showEnd('Encore over', state.message);
    const a = audio();
    if (a) a.lose();
  }

  /** Gold bonus from living singers with a gold-per-kill effect. */
  function singerGoldBonus() {
    let n = 0;
    for (const t of state.towers) {
      if (!t) continue;
      const s = PNTowers.combatStats ? PNTowers.combatStats(t) : null;
      n += s && s.goldPerKill ? s.goldPerKill : 0;
    }
    return n;
  }

  function applyDamage(enemy, amount, meta) {
    if (!enemy || !enemy.alive) return false;
    const raw = amount;
    let assist = { jazzCapBonus: 0, folkAssist: 0 };
    if (meta && meta.fromTower && PNTowers.harmonyAssists) {
      assist = PNTowers.harmonyAssists(meta.fromTower, state.towers);
    }
    const filterOpts = {
      jazzCapBonus: assist.jazzCapBonus || 0,
      folkAssist: assist.folkAssist || 0,
    };
    const filtered = PNEnemies.filterDamage
      ? PNEnemies.filterDamage(enemy, amount, filterOpts)
      : amount;
    const part = (meta && (meta.kind || (meta.fromTower && meta.fromTower.kind))) || null;
    const a = audio();
    const fxX = enemy.x + (Math.random() * 10 - 5);
    const fxY = enemy.y - 12;

    // Jazz cap / folk block feedback
    const jazzCap = (PNEnemies.JAZZ_CAP || 10) + (filterOpts.jazzCapBonus || 0);
    let specialSfx = false;
    if (!enemy.isBoss && enemy.style === 'jazz' && raw > jazzCap) {
      spawnFloat(fxX, fxY - 8, 'CAP', '#e8c547', 0.75);
      if (a) a.jazzCapped();
      specialSfx = true;
    } else if (!enemy.isBoss && enemy.style === 'folk' && filtered <= 0 && raw > 0) {
      spawnFloat(fxX, fxY - 8, 'BLOCK', '#a67c52', 0.75);
      if (a) a.folkBlocked();
      return false;
    }

    if (filtered <= 0) return false;

    if (a && !specialSfx) a.hit(part);
    // Light optional damage number (skip when CAP floater already up)
    if (!specialSfx && filtered >= 8) {
      spawnFloat(fxX + 6, fxY + 4, String(Math.round(filtered)), '#f3efe4', 0.55);
    }

    const hit = PNRules.applyHit(enemy, filtered);
    if (!hit.applied) return false;
    if (hit.killed) {
      invalidateLiving();
      state.gold += (enemy.gold || 0) + singerGoldBonus();
      if (a) a.kill();
    }
    return true; // damage applied
  }

  function nearestOther(fromEnemy, excludeSet, range, preferDifferent) {
    let best = null;
    let bestD = range + 1;
    let bestDiff = null;
    let bestDiffD = range + 1;
    for (const e of livingEnemies()) {
      if (excludeSet.has(e)) continue;
      const d = Math.hypot(e.x - fromEnemy.x, e.y - fromEnemy.y);
      if (d > range) continue;
      if (d < bestD) {
        bestD = d;
        best = e;
      }
      if (preferDifferent && e.type !== fromEnemy.type && d < bestDiffD) {
        bestDiffD = d;
        bestDiff = e;
      }
    }
    if (preferDifferent && bestDiff) return bestDiff;
    return best;
  }

  function isHeavyTarget(enemy) {
    return !!(enemy && (enemy.isBoss || enemy.type === 'andy' || enemy.type === 'whole'));
  }

  function hitDamageFor(p, enemy) {
    let dmg = p.damage;
    if ((p.heavyBonusMult || 1) > 1 && isHeavyTarget(enemy)) {
      dmg *= p.heavyBonusMult;
    }
    return dmg;
  }

  function knockbackFolk(enemy, distance) {
    if (!enemy || enemy.style !== 'folk' || !map || !map.waypoints) return;
    let remaining = distance;
    while (remaining > 0 && enemy.wpIndex > 0) {
      const previous = map.waypoints[enemy.wpIndex];
      const dx = previous.x - enemy.x;
      const dy = previous.y - enemy.y;
      const d = Math.hypot(dx, dy);
      if (d >= remaining) {
        enemy.x += dx / (d || 1) * remaining;
        enemy.y += dy / (d || 1) * remaining;
        return;
      }
      enemy.x = previous.x;
      enemy.y = previous.y;
      enemy.wpIndex -= 1;
      remaining -= d;
    }
  }

  function onProjectileHit(p) {
    const hit = p.target && p.target.alive ? p.target : null;
    const splashR = p.splash || 0;
    const meta = { kind: p.kind, fromTower: p.fromTower };
    let damagedCount = 0;

    if (splashR > 0) {
      effects.push({ x: p.x, y: p.y, r: splashR, life: 0.25, color: p.color });
      const inSplash = [];
      for (const e of livingEnemies()) {
        if (Math.hypot(e.x - p.x, e.y - p.y) <= splashR) inSplash.push(e);
      }
      let splashDmgMult = 1;
      if (p.clusterMin > 0 && inSplash.length >= p.clusterMin) {
        splashDmgMult = p.clusterMult || 1.25;
      }
      for (const e of inSplash) {
        if (applyDamage(e, hitDamageFor(p, e) * splashDmgMult, meta)) {
          damagedCount += 1;
          knockbackFolk(e, p.knockbackFolk || 0);
          if (p.stunDuration > 0) PNEnemies.applyStun(e, p.stunDuration);
        }
        if (p.splashSlowDuration > 0 && PNEnemies.applySlow) {
          PNEnemies.applySlow(e, p.splashSlowDuration, p.splashSlowMult || 0.65);
        }
      }
    } else if (hit) {
      if (applyDamage(hit, hitDamageFor(p, hit), meta)) {
        damagedCount += 1;
        knockbackFolk(hit, p.knockbackFolk || 0);
        if (p.stunDuration > 0) PNEnemies.applyStun(hit, p.stunDuration);
      }
      if (p.hitSlowDuration > 0 && PNEnemies.applySlow) {
        PNEnemies.applySlow(hit, p.hitSlowDuration, p.hitSlowMult || 0.7);
      }
    }

    // Choir Andy cue pulse: stun notes near impact (not towers).
    if ((p.kind === 'andy' || (p.fromTower && p.fromTower.kind === 'andy')) &&
        (p.cueRadius > 0) && PNEnemies.applyStun) {
      const cueR = p.cueRadius || 80;
      const cueD = p.cueStunDuration || 0.6;
      const ix = hit ? hit.x : p.x;
      const iy = hit ? hit.y : p.y;
      effects.push({ x: ix, y: iy, r: cueR, life: 0.28, color: 'rgba(232,197,71,0.55)' });
      for (const e of livingEnemies()) {
        if (Math.hypot(e.x - ix, e.y - iy) <= cueR) {
          PNEnemies.applyStun(e, cueD);
        }
      }
    }

    // Crescendo: splash that damages ≥1 builds streak; empty splash / no target resets.
    if (p.crescendo && p.fromTower) {
      if (splashR > 0 && damagedCount >= 1) {
        p.fromTower.crescendoStreak = (p.fromTower.crescendoStreak || 0) + 1;
      } else {
        p.fromTower.crescendoStreak = 0;
      }
    }

    if (p.chainLeft > 0 && hit) {
      const seen = new Set([hit]);
      let cursor = hit;
      let dmg = p.damage * (p.chainDamageScale || 0.7);
      let left = p.chainLeft;
      const preferDiff = !!p.chainPreferDifferent;
      while (left > 0) {
        const next = nearestOther(cursor, seen, p.chainRange || 100, preferDiff);
        if (!next) break;
        seen.add(next);
        state.projectiles.push(
          PNProjectiles.createProjectile({
            x: cursor.x,
            y: cursor.y,
            tx: next.x,
            ty: next.y,
            target: next,
            speed: (p.speed || 380) * 1.1,
            damage: dmg,
            color: p.color,
            chainLeft: 0,
            chainPreferDifferent: preferDiff,
            fromTower: p.fromTower,
            kind: 'soprano',
          })
        );
        cursor = next;
        dmg *= p.chainDamageScale || 0.7;
        left -= 1;
      }
    }
  }

  function tryPlace(c, r) {
    if (state.status !== 'playing' || !map) return;
    const type = state.selectedType;
    const def = PNTowers.DEFS[type];
    if (!def) return;
    if (PNLevels.isTowerUnlocked && !PNLevels.isTowerUnlocked(type)) return;
    const key = PNTowers.cellKey(c, r);
    const issue = PNRules.placementIssue(map, c, r, !!state.occupied[key], state.gold, def.cost);
    if (issue) {
      announcePlacement(PNRules.placementMessage(issue));
      return;
    }

    const tower = PNTowers.createTower(type, c, r, map.TILE);
    if (!tower) return;
    state.gold -= def.cost;
    state.towers.push(tower);
    state.occupied[key] = tower;
    state.selectedTower = tower;
    state.selectedType = null;
    const a = audio();
    if (a) a.place();
    announcePlacement('Placed ' + tower.name + '.');
  }

  // Polite status for screen readers: placed, or why a drop or click did not place a singer.
  function announcePlacement(msg) {
    const el = document.getElementById('place-live');
    if (!el) return;
    el.textContent = '';
    setTimeout(() => { el.textContent = msg; }, 40);
  }

  // ---- Drag a singer from the shop onto the board (mouse and touch) ----
  // A plain click or tap still selects the singer, then a click on the grass places her. A drag
  // starts after a few pixels of movement: the ghost and its range follow the pointer, red where
  // she cannot stand, and letting go on a valid, affordable spot places her. Anywhere else cancels.
  const DRAG_MOUSE_PX = 6;
  const DRAG_TOUCH_PX = 8;
  // A fingertip hides the ghost, so touch drags hold it this far above the finger.
  const TOUCH_LIFT_PX = 56;
  let drag = null;
  let suppressShopClickUntil = 0;

  function dragTarget(ev) {
    const lift = drag.touch ? TOUCH_LIFT_PX : 0;
    const p = PNRules.boardPoint(ev.clientX, ev.clientY - lift, canvas.getBoundingClientRect(), canvas);
    return {
      x: p.x,
      y: p.y,
      inside: p.x >= 0 && p.y >= 0 && p.x < canvas.width && p.y < canvas.height,
      c: Math.floor(p.x / map.TILE),
      r: Math.floor(p.y / map.TILE),
    };
  }

  function endDragTracking() {
    window.removeEventListener('pointermove', onDragMove);
    window.removeEventListener('pointerup', onDragEnd);
    window.removeEventListener('pointercancel', onDragCancel);
    document.getElementById('play-drawer')?.classList.remove('is-dragging');
    document.body.classList.remove('is-dragging-singer');
    drag = null;
  }

  function cancelDrag(msg) {
    if (!drag) return;
    const was = drag.active;
    if (was) {
      suppressShopClickUntil = performance.now() + 350;
      state.selectedType = null;
      announcePlacement(msg || 'Cancelled.');
    }
    endDragTracking();
    if (was) PNUI.syncShop(state);
  }

  function onShopPointerDown(ev) {
    if (ev.pointerType === 'mouse' && ev.button !== 0) return;
    const btn = ev.currentTarget;
    if (drag || btn.disabled || state.screen !== 'play' || state.status !== 'playing' || !map) return;
    const id = btn.getAttribute('data-tower');
    if (!PNTowers.DEFS[id]) return;
    if (PNLevels.isTowerUnlocked && !PNLevels.isTowerUnlocked(id) &&
      !(window.PNRoster && PNRoster.profile.owned[id])) return;
    drag = {
      id,
      pointerId: ev.pointerId,
      x0: ev.clientX,
      y0: ev.clientY,
      touch: ev.pointerType !== 'mouse',
      active: false,
      target: null,
    };
    window.addEventListener('pointermove', onDragMove);
    window.addEventListener('pointerup', onDragEnd);
    window.addEventListener('pointercancel', onDragCancel);
  }

  function onDragMove(ev) {
    if (!drag || ev.pointerId !== drag.pointerId) return;
    if (!drag.active) {
      const dx = ev.clientX - drag.x0;
      const dy = ev.clientY - drag.y0;
      const dist = Math.hypot(dx, dy);
      // The phone shop is a strip that scrolls sideways, so there only an upward pull starts a drag.
      const stripScrolls = drag.touch && isNarrow();
      const go = stripScrolls
        ? dist >= DRAG_TOUCH_PX && Math.abs(dy) > Math.abs(dx)
        : dist >= (drag.touch ? DRAG_TOUCH_PX : DRAG_MOUSE_PX);
      if (!go) return;
      drag.active = true;
      state.selectedTower = null;
      state.selectedType = drag.id;
      // On phones the sheet would cover the board, so it fades out while the ghost is held.
      document.getElementById('play-drawer')?.classList.add('is-dragging');
      document.body.classList.add('is-dragging-singer');
      PNUI.syncShop(state);
    }
    drag.target = dragTarget(ev);
    ev.preventDefault();
  }

  function onDragEnd(ev) {
    if (!drag || ev.pointerId !== drag.pointerId) return;
    if (!drag.active) {
      endDragTracking();
      return;
    }
    const id = drag.id;
    const t = dragTarget(ev);
    suppressShopClickUntil = performance.now() + 350;
    endDragTracking();
    if (state.status !== 'playing' || !map) {
      state.selectedType = null;
      PNUI.syncShop(state);
      return;
    }
    if (!t.inside) {
      state.selectedType = null;
      announcePlacement('Cancelled.');
    } else {
      // tryPlace checks everything again and announces the result.
      state.selectedType = id;
      tryPlace(t.c, t.r);
      if (state.selectedType) {
        // Not placed: a drag that misses cancels instead of leaving the singer picked.
        state.selectedType = null;
      }
    }
    PNUI.syncShop(state);
  }

  function onDragCancel(ev) {
    if (!drag || ev.pointerId !== drag.pointerId) return;
    cancelDrag('Cancelled.');
  }

  // What to draw under the pointer: the dragged singer, or the picked singer on mouse hover.
  function placementGhost() {
    if (state.status !== 'playing' || !map) return null;
    if (drag && drag.active && drag.target) {
      const t = drag.target;
      if (!t.inside) {
        // Off the board: the ghost stays at the nearest edge, red, so a drop here reads as cancel.
        const x = Math.max(0, Math.min(canvas.width, t.x));
        const y = Math.max(0, Math.min(canvas.height, t.y));
        return { type: drag.id, c: x / map.TILE - 0.5, r: y / map.TILE - 0.5, valid: false, snap: false };
      }
      return { type: drag.id, c: t.c, r: t.r, valid: ghostValid(drag.id, t.c, t.r), snap: true };
    }
    if (state.hoverCell && state.selectedType) {
      const { c, r } = state.hoverCell;
      return { type: state.selectedType, c, r, valid: ghostValid(state.selectedType, c, r), snap: true };
    }
    return null;
  }

  function ghostValid(type, c, r) {
    const def = PNTowers.DEFS[type];
    if (!def) return false;
    const occupied = !!state.occupied[PNTowers.cellKey(c, r)];
    return !PNRules.placementIssue(map, c, r, occupied, state.gold, def.cost);
  }

  function sellSelected() {
    const t = state.selectedTower;
    if (!t || state.status !== 'playing') return;
    const key = PNTowers.cellKey(t.c, t.r);
    state.gold += PNTowers.sellValue(t);
    state.towers = state.towers.filter((x) => x !== t);
    delete state.occupied[key];
    state.selectedTower = null;
    const a = audio();
    if (a) a.sell();
  }

  function buySelectedUpgrade(path) {
    const t = state.selectedTower;
    if (!t || state.status !== 'playing') return false;
    if (!PNTowers.buyUpgrade) return false;
    const result = PNTowers.buyUpgrade(t, path, state.gold);
    if (!result.ok) return false;
    state.gold = result.gold;
    const a = audio();
    if (a) a.uiClick();
    return true;
  }

  function cellFromEvent(ev) {
    const { x, y } = PNRules.boardPoint(ev.clientX, ev.clientY, canvas.getBoundingClientRect(), canvas);
    return {
      c: Math.floor(x / map.TILE),
      r: Math.floor(y / map.TILE),
    };
  }

  canvas.addEventListener('mousemove', (ev) => {
    if (!map || state.screen !== 'play') return;
    const { c, r } = cellFromEvent(ev);
    state.hoverCell =
      c >= 0 && c < map.COLS && r >= 0 && r < map.ROWS ? { c, r } : null;
  });
  canvas.addEventListener('mouseleave', () => {
    state.hoverCell = null;
  });
  canvas.addEventListener('click', (ev) => {
    if (state.screen !== 'play' || state.status !== 'playing' || !map) return;
    const { c, r } = cellFromEvent(ev);
    const key = PNTowers.cellKey(c, r);
    if (state.occupied[key]) {
      state.selectedTower = state.occupied[key];
      state.selectedType = null;
      // Upgrades live in the drawer; open it when a placed singer is picked.
      if (!drawerOpen) setDrawer(true);
      PNUI.syncShop(state);
      return;
    }
    if (state.selectedType) tryPlace(c, r);
    else state.selectedTower = null;
    PNUI.syncShop(state);
  });

  function startWaveIfReady() {
    if (state.status !== 'playing' || !director) return false;
    let started = false;
    if (director.phase === 'between') {
      director.skipBetween();
      started = true;
    } else if (director.phase === 'ready') {
      director.begin();
      started = true;
    }
    if (started) {
      const a = audio();
      if (a) a.startWave();
    }
    PNUI.syncControls(state, director);
    return started;
  }

  // Lives announcements for screen readers: only when lives drop, and several leaks close
  // together (or a boss leak) become one message instead of a burst.
  let livesAnnounced = null;
  let livesAnnounceTimer = 0;

  function resetLivesAnnouncer() {
    clearTimeout(livesAnnounceTimer);
    livesAnnounceTimer = 0;
    livesAnnounced = state.lives;
    const live = document.getElementById('lives-live');
    if (live) live.textContent = '';
  }

  function queueLivesAnnouncement() {
    if (livesAnnounced !== null && state.lives >= livesAnnounced) return;
    if (livesAnnounceTimer) return;
    livesAnnounceTimer = setTimeout(() => {
      livesAnnounceTimer = 0;
      if (livesAnnounced !== null && state.lives >= livesAnnounced) return;
      livesAnnounced = state.lives;
      const live = document.getElementById('lives-live');
      if (live) live.textContent = 'Lives: ' + state.lives;
    }, 400);
  }

  // Focusable controls inside a dialog, in tab order, skipping hidden and disabled ones.
  function dialogFocusables(root) {
    const sel = 'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])';
    return Array.from(root.querySelectorAll(sel)).filter((el) =>
      !el.disabled && el.getClientRects().length > 0 && getComputedStyle(el).visibility !== 'hidden');
  }

  // Restart confirmation sits above Settings and other game dialogs.
  function openTrapDialog() {
    const ids = ['audition-overlay', 'restart-overlay', 'settings-overlay', 'onboard-overlay', 'end-overlay', 'play-help-overlay', 'records-overlay'];
    for (const id of ids) {
      const ov = document.getElementById(id);
      if (ov && !ov.hidden && ov.getClientRects().length > 0) return ov.querySelector('[role="dialog"]') || ov;
    }
    return null;
  }

  function togglePause() {
    if (state.status !== 'playing') return;
    state.paused = !state.paused;
    PNUI.syncControls(state, director);
  }

  function toggleSpeed() {
    state.speed = state.speed === 1 ? 2 : 1;
    PNUI.syncControls(state, director);
  }

  function bindControls() {
    document.getElementById('btn-adventure')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      goAdventure();
    });
    document.getElementById('btn-title-dictionary')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      goDictionary('title');
    });
    document.getElementById('btn-title-records')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      openRecords();
    });
    document.getElementById('btn-records-close')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      closeRecords();
    });
    document.getElementById('records-overlay')?.addEventListener('click', (ev) => {
      if (ev.target && ev.target.id === 'records-overlay') closeRecords();
    });
    // Shared Tab trap for game dialogs.
    document.addEventListener('keydown', (ev) => {
      if (ev.key !== 'Tab' || ev.ctrlKey || ev.metaKey || ev.altKey) return;
      const dlg = openTrapDialog();
      if (!dlg) return;
      const items = dialogFocusables(dlg);
      if (!items.length) {
        ev.preventDefault();
        return;
      }
      const first = items[0];
      const lastEl = items[items.length - 1];
      const active = document.activeElement;
      if (!dlg.contains(active)) {
        ev.preventDefault();
        (ev.shiftKey ? lastEl : first).focus();
      } else if (ev.shiftKey && active === first) {
        ev.preventDefault();
        lastEl.focus();
      } else if (!ev.shiftKey && active === lastEl) {
        ev.preventDefault();
        first.focus();
      }
    }, true);
    // Hidden tab or minimized window: pause an active run. Resuming stays manual.
    document.addEventListener('visibilitychange', () => {
      if (!document.hidden) return;
      // Restart confirm already holds a pause; make Cancel keep it instead of resuming.
      if (isRestartConfirmOpen()) {
        restartWasPaused = true;
        return;
      }
      if (state.screen !== 'play' || state.status !== 'playing' || state.paused) return;
      if (!director || !director.started) return;
      togglePause();
    });
    document.addEventListener('keydown', (ev) => {
      if (ev.key === 'Escape' && PNUI.isAuditionOpen && PNUI.isAuditionOpen()) {
        ev.preventDefault();
        PNUI.closeAuditionResults();
        return;
      }
      if (ev.key === 'Escape' && isRecordsOpen()) {
        ev.preventDefault();
        closeRecords();
      }
    });
    document.getElementById('btn-adv-dictionary')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      goDictionary('adventure');
    });
    document.getElementById('btn-adv-roster')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      state.screen = 'roster';
      state.paused = true;
      PNUI.showScreen('roster');
      PNUI.renderRoster();
      focusPrimary(document.getElementById('btn-roster-back'));
    });
    document.getElementById('btn-roster-back')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      goAdventure(true);
    });
    document.getElementById('roster-loadout')?.addEventListener('click', (ev) => {
      const slot = ev.target instanceof Element ? ev.target.closest('[data-roster-slot]') : null;
      if (!slot) return;
      PNUI.selectRosterSlot(Number(slot.getAttribute('data-roster-slot')));
    });
    document.getElementById('roster-catalog')?.addEventListener('click', (ev) => {
      const card = ev.target instanceof Element ? ev.target.closest('[data-roster-singer]') : null;
      if (!card || card.disabled) return;
      const id = card.getAttribute('data-roster-singer');
      if (!PNRoster.equip(PNUI.getRosterSlot(), id)) return;
      PNUI.renderRoster(PNRoster.character(id).name + ' equipped in slot ' + (PNUI.getRosterSlot() + 1) + '.');
      PNUI.populateShop();
    });
    function audition(count) {
      const result = PNRoster.pull(count);
      if (!result.ok) {
        PNUI.renderRoster(result.message);
        return;
      }
      PNUI.renderRoster('Audition complete. Revealing your results.');
      PNUI.populateShop();
      PNUI.showAuditionResults(result.results, result.cost, result.ticketsRemaining);
    }
    document.getElementById('btn-audition-one')?.addEventListener('click', () => audition(1));
    document.getElementById('btn-audition-five')?.addEventListener('click', () => audition(5));
    document.getElementById('btn-audition-close')?.addEventListener('click', () => {
      PNUI.closeAuditionResults();
    });
    document.getElementById('btn-dict-back')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      leaveDictionary();
    });
    const dictTabs = Array.from(document.querySelectorAll('[data-dict-tab]'));
    function activateDictTab(btn) {
      const tab = btn.getAttribute('data-dict-tab');
      PNUI.setDictionaryTab(tab);
      requestAnimationFrame(() => PNUI.paintDictionaryIcons());
    }
    dictTabs.forEach((btn, i) => {
      btn.addEventListener('click', () => {
        const a = audio();
        if (a) a.uiClick();
        activateDictTab(btn);
      });
      // Tablist keyboard pattern: Left/Right wrap, Home/End jump; focus follows selection.
      btn.addEventListener('keydown', (ev) => {
        let next = -1;
        if (ev.key === 'ArrowRight') next = (i + 1) % dictTabs.length;
        else if (ev.key === 'ArrowLeft') next = (i - 1 + dictTabs.length) % dictTabs.length;
        else if (ev.key === 'Home') next = 0;
        else if (ev.key === 'End') next = dictTabs.length - 1;
        if (next < 0) return;
        ev.preventDefault();
        const target = dictTabs[next];
        if (target === btn) return;
        const a = audio();
        if (a) a.uiClick();
        activateDictTab(target);
        target.focus();
      });
    });
    document.getElementById('btn-map-prev')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      PNUI.adventurePageDelta(-1);
      playMapMusic();
    });
    document.getElementById('btn-map-next')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      PNUI.adventurePageDelta(1);
      playMapMusic();
    });
    document.getElementById('btn-adv-back')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      goTitle();
    });
    document.getElementById('btn-play-back')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      goAdventure();
    });
    document.getElementById('btn-play-help')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      openPlayHelp();
    });
    document.getElementById('btn-play-help-close')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      closePlayHelp();
    });
    document.getElementById('btn-settings')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      openSettings();
    });
    document.getElementById('btn-settings-close')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      closeSettings();
    });
    document.getElementById('settings-overlay')?.addEventListener('click', (ev) => {
      if (ev.target && ev.target.id === 'settings-overlay') closeSettings();
    });
    document.getElementById('btn-help-reset-stats')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      showResetConfirm();
    });
    document.getElementById('btn-help-reset-cancel')?.addEventListener('click', () => {
      hideResetConfirm(true);
    });
    document.getElementById('btn-help-reset-confirm')?.addEventListener('click', () => {
      resetStats();
      hideResetConfirm(true);
      const status = document.getElementById('help-reset-status');
      if (status) status.textContent = 'Stats cleared';
    });
    document.getElementById('play-help-overlay')?.addEventListener('click', (ev) => {
      if (ev.target && ev.target.id === 'play-help-overlay') closePlayHelp();
    });

    document.getElementById('btn-to-adventure')?.addEventListener('click', goAdventure);
    document.getElementById('btn-congrats-adventure')?.addEventListener('click', goAdventure);
    document.getElementById('btn-congrats-title')?.addEventListener('click', goTitle);
    document.getElementById('btn-transition-continue')?.addEventListener('click', () => {
      if (pendingNextLevelId) startLevel(pendingNextLevelId);
      else goAdventure();
    });
    document.getElementById('btn-transition-adventure')?.addEventListener('click', goAdventure);
    document.getElementById('btn-restart')?.addEventListener('click', restartLevel);

    document.querySelectorAll('[data-mute-btn]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const a = audio();
        if (!a) return;
        a.toggleMute();
      });
    });

    document.querySelectorAll('[data-music-volume]').forEach((input) => {
      input.addEventListener('input', () => {
        const a = audio();
        if (a && a.setMusicVolume) a.setMusicVolume(Number(input.value));
      });
    });
    document.querySelectorAll('[data-sfx-volume]').forEach((input) => {
      input.addEventListener('input', () => {
        const a = audio();
        if (a && a.setSfxVolume) a.setSfxVolume(Number(input.value), true);
      });
    });
    const aVol = audio();
    if (aVol && aVol.syncVolumeSliders) aVol.syncVolumeSliders();

    document.getElementById('btn-tip-next')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      const ov = document.getElementById('onboard-overlay');
      if (!ov) return;
      const steps = Array.from(ov.querySelectorAll('[data-tip-step]'));
      let i = parseInt(ov.dataset.step || '0', 10);
      if (i < steps.length - 1) {
        steps[i].hidden = true;
        i += 1;
        steps[i].hidden = false;
        ov.dataset.step = String(i);
        const nextBtn = document.getElementById('btn-tip-next');
        if (nextBtn && i === steps.length - 1) nextBtn.textContent = 'Got it';
      } else {
        hideOnboarding();
      }
    });
    document.getElementById('btn-tip-dismiss')?.addEventListener('click', () => {
      hideOnboarding();
    });
    document.getElementById('btn-tip-never')?.addEventListener('click', () => {
      markTipsSeen();
      hideOnboarding();
    });

    document.querySelectorAll('[data-tower]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const id = btn.getAttribute('data-tower');
        if (!PNTowers.DEFS[id]) return;
        if (PNLevels.isTowerUnlocked && !PNLevels.isTowerUnlocked(id) &&
          !(window.PNRoster && PNRoster.profile.owned[id])) return;
        const a = audio();
        if (a) a.uiClick();
        state.selectedType = state.selectedType === id ? null : id;
        if (state.selectedType) state.selectedTower = null;
        // On phones the sheet covers the board, so tuck it away once a singer is picked.
        if (state.selectedType && isNarrow()) setDrawer(false, true);
        PNUI.syncShop(state);
      });
      btn.addEventListener('pointerdown', onShopPointerDown);
    });
    // A drag that ends on the shop card it started from would otherwise also count as a click.
    document.addEventListener('click', (ev) => {
      if (performance.now() < suppressShopClickUntil && ev.target instanceof Element && ev.target.closest('[data-tower]')) {
        ev.stopImmediatePropagation();
        ev.preventDefault();
      }
    }, true);

    document.getElementById('btn-drawer')?.addEventListener('click', () => setDrawer(!drawerOpen));

    document.querySelectorAll('[data-target-mode]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const mode = btn.getAttribute('data-target-mode');
        if (!state.selectedTower || !mode) return;
        const a = audio();
        if (a) a.uiClick();
        state.selectedTower.targetMode = mode;
        PNUI.syncShop(state);
      });
    });

    document.querySelectorAll('[data-upgrade]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const path = btn.getAttribute('data-upgrade');
        if (!path) return;
        buySelectedUpgrade(path);
        PNUI.syncShop(state);
        PNUI.renderHud(state, director);
      });
    });

    // The round button does what Space does: start the next wave, else toggle fast-forward.
    document.getElementById('btn-round')?.addEventListener('click', () => {
      const started = startWaveIfReady();
      if (!started && state.status === 'playing') toggleSpeed();
    });

    document.getElementById('btn-pause')?.addEventListener('click', togglePause);

    document.getElementById('btn-restart-stage')?.addEventListener('click', () => {
      const a = audio();
      if (a) a.uiClick();
      requestRestart();
    });
    document.getElementById('btn-restart-cancel')?.addEventListener('click', cancelRestart);
    document.getElementById('btn-restart-confirm')?.addEventListener('click', confirmRestart);
    document.getElementById('restart-overlay')?.addEventListener('click', (ev) => {
      if (ev.target && ev.target.id === 'restart-overlay') cancelRestart();
    });

    // Sell and "Back to shop" hide the singer panel, so focus moves to the shop instead of vanishing.
    const focusShop = () => document.querySelector('#play-drawer .shop-btn:not([hidden]):not(:disabled)')?.focus();
    document.getElementById('btn-sell')?.addEventListener('click', () => {
      sellSelected();
      PNUI.syncShop(state);
      focusShop();
    });
    document.getElementById('btn-deselect')?.addEventListener('click', () => {
      state.selectedTower = null;
      PNUI.syncShop(state);
      focusShop();
    });

    // Debug tools (off unless the page URL has ?debug): Choir Andy is unlocked without touching
    // the saved progress, and the adventure map can jump to the next uncleared stage.
    if (PNLevels.isDebug && PNLevels.isDebug()) {
      const keyN = document.getElementById('help-key-debug');
      if (keyN) keyN.hidden = false;
      const bar = document.querySelector('#screen-adventure .adv-header-bar');
      if (bar) {
        const dbg = document.createElement('button');
        dbg.type = 'button';
        dbg.className = 'ctrl-btn';
        dbg.id = 'btn-adv-debug-next';
        dbg.title = 'Debug: jump to the next uncleared stage (N)';
        dbg.textContent = 'Debug: next stage';
        dbg.addEventListener('click', () => PNUI.jumpToNextUncleared());
        bar.appendChild(dbg);
        // Debug runs never write stats; this clears real stats and the Encore best on request.
        const reset = document.createElement('button');
        reset.type = 'button';
        reset.className = 'ctrl-btn';
        reset.id = 'btn-adv-debug-reset-stats';
        reset.textContent = 'Debug: reset stats';
        reset.title = 'Debug: clear stage stats and the Encore best (progress is kept)';
        reset.addEventListener('click', () => {
          if (!window.confirm('Clear all stage stats and the Encore best? Progress is kept.')) return;
          resetStats();
        });
        bar.appendChild(reset);
      }
      document.title += ' (debug)';
      document.addEventListener('keydown', (ev) => {
        if (state.screen !== 'adventure' || ev.ctrlKey || ev.metaKey || ev.altKey) return;
        if (isVolumeSlider(ev.target)) return;
        if (ev.key === 'n' || ev.key === 'N') PNUI.jumpToNextUncleared();
      });
      console.info('[Parting Notes] debug mode on: Choir Andy unlocked, press N on the map for the next uncleared stage.');
    }

    // A focused button would also react to Space on key release. Space belongs to the game while
    // playing, unless a dialog is open and the player is using its buttons.
    document.addEventListener('keyup', (ev) => {
      if (state.screen !== 'play' || state.status !== 'playing' || ev.key !== ' ') return;
      if (isPlayHelpOpen() || isSettingsOpen() || isOnboardingOpen() || isRestartConfirmOpen()) return;
      ev.preventDefault();
    });

    document.addEventListener('keydown', (ev) => {
      if (state.screen !== 'play') return;
      // Esc during a drag cancels the drag only; it does not also pause.
      if (ev.key === 'Escape' && drag && drag.active) {
        ev.preventDefault();
        cancelDrag('Cancelled.');
        return;
      }
      if (isVolumeSlider(ev.target) && ev.key !== 'Escape') return;
      // First-run tips: Space presses the focused tip button instead of starting the wave.
      if (ev.key === ' ' && isOnboardingOpen()) return;
      // Restart confirm is modal: Esc cancels it, other hotkeys wait.
      if (isRestartConfirmOpen()) {
        if (ev.key === 'Escape') {
          ev.preventDefault();
          cancelRestart();
        }
        return;
      }
      if (ev.key === 'Escape') {
        if (isResetConfirmOpen()) {
          hideResetConfirm(true);
          return;
        }
        if (isPlayHelpOpen()) {
          closePlayHelp();
          return;
        }
        if (isSettingsOpen()) {
          closeSettings();
          return;
        }
        if (isOnboardingOpen()) {
          hideOnboarding();
          return;
        }
        togglePause();
      }
      // Help and Settings are modal: no build, sell or wave hotkeys behind them.
      if (isPlayHelpOpen() || isSettingsOpen()) return;
      // End card is up: let Space/Enter activate its buttons and keep play hotkeys quiet.
      if (state.status !== 'playing') return;
      const hotkeys = { '1': 'soprano', '2': 'alto', '3': 'tenor', '4': 'bass', '5': 'andy' };
      if (hotkeys[ev.key]) {
        const id = hotkeys[ev.key];
        if (PNLevels.isTowerUnlocked && !PNLevels.isTowerUnlocked(id)) {
          /* locked */
        } else {
          state.selectedType = state.selectedType === id ? null : id;
          if (state.selectedType) state.selectedTower = null;
          // Same as tapping the shop: on phones the sheet tucks away so the board is clear.
          // Focus stays put unless it was inside the sheet (then it moves to the toggle).
          if (state.selectedType && isNarrow()) setDrawer(false);
          PNUI.syncShop(state);
        }
      }
      if (ev.key === ' ') {
        ev.preventDefault();
        if (isPlayHelpOpen()) return;
        const started = startWaveIfReady();
        if (!started && state.status === 'playing') toggleSpeed();
      }
      if (ev.key === 's' || ev.key === 'S') sellSelected();
      if ((ev.key === 'b' || ev.key === 'B') && !PNRules.isTextEntry(ev.target)) setDrawer(!drawerOpen);
      // "," and "." buy the selected singer's next left or right upgrade, like the buttons.
      if (PNRules.upgradeByKey && !PNRules.isTextEntry(ev.target)) {
        const up = PNRules.upgradeByKey(state, ev.key, PNTowers);
        if (up) {
          ev.preventDefault();
          if (up.ok) {
            const a = audio();
            if (a) a.uiClick();
          }
          if (up.message) announce(up.message);
          PNUI.renderHud(state, director);
        }
      }
      PNUI.syncShop(state);
      if (director) PNUI.syncControls(state, director);
    });
  }

  function update(dt) {
    if (state.screen !== 'play' || !map || !director) return;
    if (state.status !== 'playing' || state.paused) {
      PNUI.renderHud(state, director);
      PNUI.syncControls(state, director);
      return;
    }

    const scaled = dt * state.speed;
    if (director.started) state.runTime += scaled;
    invalidateLiving();
    const dir = director.update(scaled, livingEnemies().length);
    if (dir.spawned) spawnNote(dir.spawned);
    // Save the Encore best as each wave is cleared, so quitting mid-run keeps it.
    if (dir.waveClear && isEndlessRun() && window.PNStats) {
      if (PNStats.submitEncoreWaves(director.wavesCleared()) && PNUI.refreshEncoreBest) PNUI.refreshEncoreBest();
    }
    if (dir.victory) {
      state.status = 'won';
      state.message = currentLevel
        ? currentLevel.name + ' cleared!'
        : 'The phrase is broken.';
      let ticketReward = 0;
      if (currentLevel) {
        PNLevels.markCleared(currentLevel.id);
        if (window.PNRoster) ticketReward = PNRoster.addClearReward(currentLevel.id);
      }
      if (ticketReward) state.message += ' +' + ticketReward + ' audition tickets.';
      if (currentLevel && window.PNStats) {
        const before = PNStats.get(currentLevel.id);
        setRecordBadge(PNStats.winImprovements(before, state.lives, state.runTime));
        PNStats.recordWin(currentLevel.id, state.lives, state.runTime);
      }
      // Final stage → full congratulations screen
      if (currentLevel && (currentLevel.id === 'closing' || currentLevel.index === 9)) {
        goCongrats(ticketReward);
      } else {
        const next = PNLevels.getNextLevel(currentLevel.id);
        if (next) showLevelTransition(currentLevel, next, ticketReward);
        else {
          if (currentLevel.act) state.message = 'God bless us, every one. A Christmas Carol is complete.';
          showEnd('Victory', state.message);
        }
      }
    }

    for (const e of state.enemies) {
      if (!e.alive) continue;
      const beforeEnd = e.reachedEnd;
      PNEnemies.updateEnemy(e, map.waypoints, scaled);
      if (e.reachedEnd && !beforeEnd) {
        // Boss leaking costs more lives
        state.lives = PNRules.applyLifeLeak(state.lives, e.isBoss);
        queueLivesAnnouncement();
        const a = audio();
        if (a) a.lifeLeak();
        if (state.lives <= 0 && state.status === 'playing') {
          state.status = 'lost';
          if (isEndlessRun()) {
            endEndlessRun();
          } else {
            if (currentLevel && window.PNStats) PNStats.recordLoss(currentLevel.id, director.currentDisplay());
            state.message = e.isBoss
              ? 'Andy Clark took the podium.'
              : 'The notes reached the stage.';
            showEnd('Defeat', state.message);
          }
        }
      }
      // Conductor cue: stronger 0.4s wind-up flash + stun
      if (PNEnemies.tickBossSing && PNEnemies.tickBossSing(e, scaled)) {
        e.singFlash = Math.max(e.singFlash || 0, 0.4);
        PNTowers.stunAll(state.towers, e.stunDuration || 0.5);
        effects.push({
          kind: 'baton',
          x: e.x,
          y: e.y - 20,
          life: 0.4,
          maxLife: 0.4,
          color: '#e8c547',
        });
        const a = audio();
        if (a) a.andyCue();
      }
    }

    // Leaks above set alive = false; rebuild once for the singers and projectiles below.
    invalidateLiving();
    for (const t of state.towers) {
      PNTowers.updateTower(
        t,
        scaled,
        livingEnemies(),
        state.towers,
        state.projectiles,
        map.waypoints
      );
    }

    for (const p of state.projectiles) {
      if (!p.alive) continue;
      PNProjectiles.updateProjectile(p, scaled, livingEnemies(), onProjectileHit);
    }
    state.projectiles = state.projectiles.filter((p) => p.alive);
    state.enemies = state.enemies.filter((e) => e.alive);
    invalidateLiving();

    for (let i = effects.length - 1; i >= 0; i--) {
      const fx = effects[i];
      fx.life -= scaled;
      if (fx.kind === 'float') {
        fx.y += (fx.vy || -28) * scaled;
      }
      if (fx.life <= 0) effects.splice(i, 1);
    }

    PNUI.renderHud(state, director);
    PNUI.syncShop(state);
    PNUI.syncControls(state, director);
  }

  // Speak a short message through the shared live region (cleared first so repeats are read).
  let announceTimer = 0;
  function announce(text) {
    const live = document.getElementById('lives-live');
    if (!live || !text) return;
    clearTimeout(announceTimer);
    live.textContent = '';
    announceTimer = setTimeout(() => {
      live.textContent = text;
    }, 40);
  }

  // Selected singer: badges over everyone its effects reach, and the same list as text.
  let announcedSelection = null;
  function drawSelectionStatuses() {
    const sel = state.selectedTower && state.towers.includes(state.selectedTower) ? state.selectedTower : null;
    if (!sel || !PNRules.selectionStatuses) {
      PNUI.syncStatusPanel(null, []);
      announcedSelection = null;
      return;
    }
    const st = PNRules.selectionStatuses(sel, state.towers, state.enemies, PNTowers);
    const lines = PNRules.statusSummary(sel, st);
    if (PNSprites.drawStatusRow) {
      // Stunned already has its own badge from drawTower, so rows skip it.
      const selfIds = st.self.map((x) => x.id).filter((id) => id !== 'stunned');
      if (selfIds.length) PNSprites.drawStatusRow(ctx, selfIds, sel.x, sel.y - 40, 14);
      st.allies.forEach((a) => PNSprites.drawStatusRow(ctx, a.statuses.map((x) => x.id), a.tower.x, a.tower.y - 40, 14));
      st.enemies.forEach((e) => PNSprites.drawStatusRow(ctx, e.statuses.map((x) => x.id), e.enemy.x, e.enemy.y - 26, 12));
    }
    PNUI.syncStatusPanel(sel, lines);
    if (announcedSelection !== sel) {
      announcedSelection = sel;
      announce(sel.name + ' selected. ' + (lines.length ? lines.map((l) => l.text).join('. ') + '.' : 'No effects in range.'));
    }
  }

  function draw() {
    if (state.screen !== 'play' || !map) return;
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    map.draw(ctx);

    for (const t of state.towers) {
      PNTowers.drawTower(ctx, t, t === state.selectedTower);
    }

    const ghost = placementGhost();
    if (ghost) {
      ctx.save();
      if (ghost.snap) map.drawPlacementHint(ctx, ghost.c, ghost.r, ghost.valid);
      PNTowers.drawGhost(ctx, ghost.type, ghost.c, ghost.r, map.TILE, ghost.valid);
      ctx.restore();
    }

    for (const e of state.enemies) PNEnemies.drawNote(ctx, e);
    for (const p of state.projectiles) PNProjectiles.drawProjectile(ctx, p);
    drawSelectionStatuses();

    for (const fx of effects) {
      if (fx.kind === 'float') {
        const maxL = fx.maxLife || 0.7;
        const a = Math.max(0, fx.life / maxL);
        ctx.save();
        ctx.globalAlpha = Math.min(1, a * 1.2);
        ctx.font = 'bold 13px Georgia, system-ui, sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.lineWidth = 3;
        ctx.strokeStyle = 'rgba(20,10,8,0.85)';
        ctx.strokeText(fx.text, fx.x, fx.y);
        ctx.fillStyle = fx.color || '#f3efe4';
        ctx.fillText(fx.text, fx.x, fx.y);
        ctx.restore();
        continue;
      }
      if (fx.kind === 'baton') {
        const maxL = fx.maxLife || 0.4;
        const a = Math.max(0, fx.life / maxL);
        const pulse = 70 + (1 - a) * 30;
        const g = ctx.createRadialGradient(fx.x, fx.y, 2, fx.x, fx.y, pulse);
        g.addColorStop(0, 'rgba(255,240,180,' + (0.7 * a) + ')');
        g.addColorStop(0.45, 'rgba(232,197,71,' + (0.35 * a) + ')');
        g.addColorStop(1, 'rgba(255,240,180,0)');
        ctx.fillStyle = g;
        ctx.beginPath();
        ctx.arc(fx.x, fx.y, pulse, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = 'rgba(232,197,71,' + (0.85 * a) + ')';
        ctx.lineWidth = 3;
        ctx.beginPath();
        ctx.arc(fx.x, fx.y, 28 + (1 - a) * 28, 0, Math.PI * 2);
        ctx.stroke();
        ctx.strokeStyle = 'rgba(255,255,255,' + (0.45 * a) + ')';
        ctx.lineWidth = 2;
        ctx.beginPath();
        ctx.arc(fx.x, fx.y, 18 + (1 - a) * 12, 0, Math.PI * 2);
        ctx.stroke();
        ctx.font = 'bold 17px Georgia, system-ui, sans-serif';
        ctx.textAlign = 'center';
        ctx.fillStyle = 'rgba(243,239,228,' + a + ')';
        ctx.fillText('♪ Cue!', fx.x, fx.y - 40);
        continue;
      }
      const a = Math.max(0, fx.life / 0.25);
      ctx.strokeStyle = fx.color;
      ctx.globalAlpha = 0.35 + 0.4 * a;
      ctx.lineWidth = 3;
      ctx.beginPath();
      ctx.arc(fx.x, fx.y, (fx.r || 40) * (1.15 - 0.15 * a), 0, Math.PI * 2);
      ctx.stroke();
      ctx.globalAlpha = 1;
    }

    if (state.paused && state.status === 'playing') {
      ctx.fillStyle = 'rgba(26, 31, 22, 0.5)';
      ctx.fillRect(0, 0, canvas.width, canvas.height);
      ctx.font = 'bold 32px Georgia, system-ui, sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.lineWidth = 4;
      ctx.strokeStyle = 'rgba(26, 16, 8, 0.9)';
      ctx.strokeText('Paused', canvas.width / 2, canvas.height / 2);
      ctx.fillStyle = '#f3efe4';
      ctx.fillText('Paused', canvas.width / 2, canvas.height / 2);
    }
  }

  function frame(now) {
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    update(dt);
    draw();
    raf = requestAnimationFrame(frame);
  }

  function startLoadingIntro() {
    const overlay = document.getElementById('loading-screen');
    const status = document.getElementById('loading-status');
    const track = overlay.querySelector('.loading-track');
    const fill = document.getElementById('loading-fill');

    const started = performance.now();
    let opening = false;
    const openCurtains = () => {
      if (opening || overlay.hidden) return;
      opening = true;
      overlay.classList.add('is-opening');
      overlay.setAttribute('aria-hidden', 'true');
      window.setTimeout(() => {
        overlay.hidden = true;
      }, window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 50 : 850);
    };
    const finishLoading = () => {
      if (opening || overlay.hidden) return;
      fill.style.width = '100%';
      track.setAttribute('aria-valuenow', '100');
      status.textContent = 'The hall is ready.';
      window.setTimeout(openCurtains, Math.max(0, 950 - (performance.now() - started)));
    };

    if (document.readyState === 'complete') finishLoading();
    else window.addEventListener('load', finishLoading, { once: true });
  }

  bindControls();
  goTitle();
  startLoadingIntro();
  raf = requestAnimationFrame(frame);
})();
