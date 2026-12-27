# Parting Notes for Roblox (Splash, Home screen, between rounds and larger maps)

A 3D top-down Roblox version of Parting Notes. The first 5 adventure stages are a tutorial.
Checkpoint 3 adds compact upgrade descriptions, gold for clearing each wave, Auditions
(a gacha) with a Roster and Loadout, 4 new playable singers, and a concert-hall loading screen.
This update changes what happens between rounds and makes the surroundings of every stage
much larger. The game now opens on a live 3D splash screen and a card-style Home screen
instead of starting straight in Stage 1 with tutorial tips. Everything is built by scripts when you press Play.

## 1. Play

1. Double-click `PartingNotes.rbxlx`. It opens in Roblox Studio.
2. Press **Play** (F5). The crimson curtains open on the splash screen.
3. Splash screen: a live 3D concert diorama with the R15 choir (Soprano, Alto, Tenor, Bass)
   and Conductor Andy, a curved walnut and crimson riser, velvet curtains, golden spotlights
   and floating notes. The camera drifts slowly. The **Parting Notes** emblem reads
   "Choir vs. Notes". Press **PLAY**, click, or press **Space** or **Enter** to continue.
   To use a custom 2D splash image instead, set `Config.SPLASH_IMAGE_ID` in
   ReplicatedStorage/PartingNotes/Config.
4. Home screen: the diorama stays softly visible behind four mode cards.
   - **Play Stages** opens the Concert Hall stage selector (Stages 1 to 5), including the
     **Unlock All (Test)** toggle. Picking a stage plays the curtain transition and starts play.
   - **Auditions** opens Auditions, where you can pull 1x or 5x with Tickets.
   - **Roster & Loadout** opens the Roster so you can set your 5-singer loadout.
   - **Guide** opens How to Play: controls, singers, the 3/2 crosspath limit, Jazz and Folk
     notes, and 2x speed.
   The header shows Tickets, the unlocked singer count, and **Mute**.
5. Controls during play:
   - **1** to **5** pick the singer in that shop slot. The shop shows your loadout.
   - Click a shop card, then click the floor. Right-click or **Esc** cancels.
   - **Start** or **Space** starts the wave, then switches **1x** / **2x**.
   - Click a placed singer to upgrade, change targeting, or sell. **,** left path, **.** right path, **S** sell.
   - Hold **Shift** to read full upgrade descriptions.
   - **Home** in the top bar, or on the Victory or Defeat card, returns to the Home screen
     and resets the current run.

The Tutorial Coach Card no longer pops up during stages. Its tips are in the Guide card.

## 2. Checkpoint 3 features

### Compact upgrade descriptions

Upgrade cards in the singer panel show only the upgrade name and cost. Hold **Left Shift** or
**Right Shift** to show the full descriptions while held. On touch screens, tap the **?** button
in the singer panel header to turn details on or off. A small hint reads
"Hold Shift or tap ? for details".

### Wave-clear gold

The web game has no wave-clear bonus, so this uses a BTD6-style formula in `Rules.luau`:
`20 + 5 x wave number`. Wave 1 pays 25 gold, wave 10 pays 70. The final wave of a stage also
pays. A short "+25g Wave Clear!" banner appears on the HUD.

### Auditions (gacha) and Roster

- Currency: **Audition Tickets**, in-game only, no Robux. Each session starts with 500.
  Every cleared wave gives 15, and every stage victory gives 100 more.
- Click **Auditions** in the top bar (it shows your Tickets).
- **Auditions** tab: published drop rates, pity progress, **Pull 1x (100)** and **Pull 5x (450)**.
  Each result card shows the singer, rarity, role, and NEW!, Encore +1, or the refund.
- Drop rates: Ensemble (Common) 55%, Soloist (Rare) 30%, Principal (Epic) 12%, Maestro (Legendary) 3%.
- Pity: the 5th pull without a Rare or better is Rare or better. The 10th pull without an
  Epic or better is Epic or better.
- Duplicates raise that singer's **Encore Rank** by 1 star, +5% damage per rank, up to rank 5.
  Duplicates after rank 5 refund 35 Tickets.
- **Roster & Loadout** tab: all 9 singers with rarity color, locked or unlocked, and Encore stars.
  Pick a shop slot (1 to 5), then press **Equip** on a singer. If that singer is already in the
  shop, the two slots swap. The right shop column updates right away.
- Pulling a core singer unlocks it early if the tutorial has not unlocked it yet.
- **Unlock All (Test)** in the Stages menu unlocks all 9 singers and tops Tickets up to 5000.
- Progress lasts for the current Play session only.

| Singer | Rarity | Cost | Role |
|--------|--------|------|------|
| Soprano | Ensemble | 55 | Solo lead with Echo bounces |
| Alto | Ensemble | 75 | Chip damage, bonus gold, damage aura |
| Tenor | Soloist | 75 | Splash damage |
| Bass | Soloist | 100 | Whole-board heavy shots, slow |
| Baritone | Soloist | 85 | Mid-range anchor, heavy hits that slow, knocks Folk notes back |
| Countertenor | Principal | 115 | Fast 3-note trills (up to 5) that shred Jazz notes |
| Accompanist | Principal | 130 | Piano tempo support, nearby singers fire 20% faster (35% upgraded) |
| Choir Andy | Maestro | 190 | Conductor, cues freeze notes |
| Prima Donna | Maestro | 180 | Huge range, crescendo blasts, stun on upgrades |

New singer looks:

- **Baritone:** burgundy and slate vest, bronze stole, neatly combed hair, thick concert binder.
- **Countertenor:** royal violet and silver robe and stole, lifted chin when singing, silver music scroll.
- **Accompanist:** teal waistcoat at a miniature glossy black and brass upright piano, cyan and gold tempo ring.
- **Prima Donna:** crimson and gold velvet gown, sparkling tiara, wide singing pose, golden spotlight aura.

All 9 are full R15 rigs with `Config.APPEARANCE` clothing slots.

To add another character later: add its stats to `Config.Singers`, a row to `Gacha.Characters`,
a look in `SingerModels.luau`, and an `APPEARANCE` slot.

### Loading screen

A `ScreenGui` named `PartingNotesLoading` (DisplayOrder 50) shows crimson curtains with gold
trim, the Parting Notes title and musical crest, a progress bar, status steps
("Tuning the choir...", "Setting up the concert hall...", "Raising the curtain...") and rotating tips.
It waits for the game modules, remotes and the first server state, stays up at least 1.4 seconds,
and offers **Skip** after a short moment. Then the curtains part to reveal the stage.
Switching stages in the Stages menu plays a short curtain close and open (about 0.5 seconds).

## 3. The 5 tutorial stages

Paths, scenery tiles, lives, gold, delays and waves come from `js/levels.js` in the web game.

| # | Stage | Lives | Gold | Waves | Look |
|---|-------|-------|------|-------|------|
| 1 | Lawn Approach | 20 | 130 | 6 | Grass lawn, stone path, trees and bushes, concert hall facade |
| 2 | Lobby Threshold | 18 | 115 | 8 | Wood lobby floor, crimson carpet runner, plants and benches |
| 3 | Backstage Hall | 16 | 110 | 8 | Dark wood corridor, costume racks and crates |
| 4 | Elevator Bank | 15 | 110 | 9 | Marble floor, steel path, elevator doors at the exit |
| 5 | Stage Curtain | 12 | 120 | 10 | Carpeted aisle, crimson runner, stage platform at the exit |

Tutorial lessons:

- **Stage 1, Lawn Approach:** place Soprano and Bass, read the green and red range rings,
  start a wave with Start or Space, and use 2x speed.
- **Stage 2, Lobby Threshold:** Alto joins. Alto earns bonus gold on every defeat and gives
  nearby singers a damage boost. Select Alto to see its golden aura ring. Also teaches
  targeting modes and Sell (50 percent).
- **Stage 3, Backstage Hall:** Tenor joins, with splash damage shown as a warm amber ring.
  Also teaches the two upgrade paths and the crosspath limit: 3/2 or 2/3 at most.
- **Stage 4, Elevator Bank:** Jazz notes (purple and gold shimmer, each hit capped at 10
  damage, so fast or multi-hit singers shine) and Folk notes (armored brown, hits under 20
  damage do nothing, so heavy hits or the Alto aura shine).
- **Stage 5, Stage Curtain:** all four voices, crosspaths, Jazz and Folk together.
  Clearing it shows **Choir Andy Unlocked!**. Andy then stays in the shop (hotkey 5)
  for any stage during the session.

Note: in the web game Jazz first appears on stage 6 and Folk on stage 9. To teach both
inside the tutorial, a few notes in the later waves of Stages 4 and 5 are marked Jazz or
Folk. Wave counts and timing are unchanged. In the web game Andy unlocks after Closing
Night; here Andy unlocks after Stage 5, as requested for the tutorial.

## 4. Singers

All stats and both upgrade paths match `js/towers.js`. Upgrade costs are 30 / 65 / 120 on
the left path and 35 / 75 / 135 on the right path.

- **Soprano** (55 gold): solo lead. Left path Breath adds range; right path Tone adds
  damage and Echo bounces to 1, 2, then 3 nearby notes.
- **Alto** (75): steady chip damage, +1 gold per defeat (+2 with Articulate), and a damage
  aura (+25 percent) for singers in range. Harmony helps against Jazz and Folk.
- **Tenor** (75): splash damage around the target. Countermelody rewards clusters,
  Crescendo amplifies every 4th splash.
- **Bass** (100): reaches the whole board with slow, heavy shots. Drone and Fermata slow
  the notes they hit.
- **Choir Andy** (190): conductor support. Each cue freezes notes near the target in an
  icy-blue ring.

## 5. Singers: R15 rigs, re-skinning and animation

All 5 singers are real Roblox R15 rigs built by `SingerModels.luau`: Humanoid (RigType R15),
Animator, BodyColors, Shirt, Pants, the 16 standard parts and the 15 standard Motor6D joints.

- **Soprano:** crimson gown and stole, folder.
- **Alto:** emerald and gold robe and stole, shoulder-length wavy hair with a gold side clip,
  leather hymnal, and a subtle golden aura ring on the riser. Upgrades add glowing cuffs and
  aura motes.
- **Tenor:** amber blazer with burgundy lapels and stole, swept hair, open music folio, and an
  emphatic arm lift when singing. Upgrades add an amber and gold resonant crest on the riser.
- **Bass:** dark suit, music stand.
- **Choir Andy:** black and crimson tailcoat, white tie, glasses, silver hair, baton in the
  right hand, and a brass and crimson podium with an open score. When conducting, the baton
  sweeps and the cue freezes notes with an icy-blue ring.

To re-skin with Roblox clothing, fill in `Config.APPEARANCE` in
`ReplicatedStorage > PartingNotes > Config`:

    Config.APPEARANCE = {
        soprano = { ShirtId = "rbxassetid://YOUR_SHIRT_ID", PantsId = "rbxassetid://YOUR_PANTS_ID" },
        alto = { ShirtId = "", PantsId = "" },
        tenor = { ShirtId = "", PantsId = "" },
        bass = { ShirtId = "", PantsId = "" },
        andy = { ShirtId = "", PantsId = "" },
    }

## 6. Stage music

The game is silent until you add music, and it runs fine without it. Only
`assets/approach.mp3` (the Lawn Approach loop) is kept in this folder.

1. In Studio open **View > Asset Manager**, click **Import**, and choose the loop.
2. After moderation, copy its asset id.
3. Open `ReplicatedStorage > PartingNotes > Config` and paste it into the table:

    Config.BGM_ASSET_IDS = {
        approach = "rbxassetid://YOUR_ID_HERE",
        entrance = "",
        hallway = "",
        elevator = "",
        finale = "",
    }

A stage with an empty id keeps playing whatever loop is already playing, so one id in
`approach` plays through all 5 stages. The **Mute** button turns music off and on.

## 7. Code layout

```
src/
  ReplicatedStorage/PartingNotes/Config.luau        singers, upgrade trees, notes, appearance, music ids
  ReplicatedStorage/PartingNotes/Levels.luau        the 5 stages, themes, tutorial tips, unlock stages
  ReplicatedStorage/PartingNotes/Rules.luau         placement, 3/2 crosspath cap, Jazz/Folk damage, sell refund, wave-clear gold
  ReplicatedStorage/PartingNotes/Gacha.luau         Auditions: tickets, odds, pity, Encore Rank, loadout rules
  ReplicatedStorage/PartingNotes/SingerModels.luau  the 5 R15 rigs, animations, upgrade visuals, ghost
  ServerScriptService/GameServer.server.luau        stage loading, 3D environments, waves, combat, progression
  StarterPlayer/StarterPlayerScripts/GameClient.client.luau   camera, HUD, tutorial card, stage select, input
```

- **Studio Script Sync:** right-click a script in the Explorer and sync it with the matching
  file in `src/`.
- **Rojo:** from this folder run `rojo serve default.project.json`, then connect the Rojo
  plugin in Studio. To rebuild the place file: `rojo build default.project.json -o PartingNotes.rbxlx`.

This is a single-player build. The server keeps one shared game state, and progress is not saved.
