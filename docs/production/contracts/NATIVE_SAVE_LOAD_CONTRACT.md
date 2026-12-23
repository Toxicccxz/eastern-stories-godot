# Native Save / Load Contract

This document defines the persistence guarantees consumed by later work and the owner's development
save-support policy. Reliability within the supported contract is distinct from compatibility between
development versions. Historical phase reports remain evidence for their own implemented boundaries.

## Development save policy

**OWNER APPROVED — 2026-09-26.** Development saves are mechanism-verification material; the project
currently has no formal player progression that must survive every development change. This is a
long-lived operational policy, not a gameplay substitution or authorization to implement the next slice.

1. **No development-version backward-compatibility promise.** A real incompatibility in world content,
   data structure or rule contract may require New Game. Do not build migration features merely to
   retain historical test progress. Nor does this require invalidating otherwise compatible saves.
2. **Current-contract Save/Continue remains strict.** Save and restore legal Player, NPC, item, corpse
   and world state; preserve semantic identity and correct death/removal records. Retain complete
   state consistency, atomic file replacement, staged candidate Session publication and rollback,
   zero gameplay RNG consumption on restore, no fresh initialization of saved entities, existing
   Save eligibility and fail-closed validation. Dropping historical compatibility cannot excuse
   partial restore, missing entities, revived enemies or weakened current regression coverage.
3. **Keep lightweight format/content identification.** Identifiers establish the currently supported
   contract; they do not promise multiple product worlds. Change the relevant identifier only for
   an actual incompatibility. Git commits are not automatic save cutoffs; documentation or compatible
   changes do not require a new game. A content change does not automatically require both root and
   embedded item schema changes. Determine which boundary changed and document the supported set.
4. **Reject incompatible files explicitly.** Future affected implementation must use the existing
   typed error/presentation path to explain: “此存档来自不兼容的开发版本，请开始新游戏。” Do not
   silently add missing NPCs, reroll attributes, replace worlds, resurrect enemies, fall back to
   New Game or label failed loading successful. Explicit backup/temp recovery must satisfy the same
   version and integrity contract; it is not a compatibility bypass.
5. **Invalid does not mean deleted.** Do not automatically delete, migrate, rewrite or promote old
   files. Keep existing New Game/overwrite confirmation, explicit manual Save and backup handling.
   An owner's later real Save may replace a file through that normal confirmed flow; this policy
   update performs no file operation on saves or backups.
6. **No historical product-world obligation.** Do not retain old NPC catalogs, closed-map boundaries,
   feature switches or historical runtime branches solely for obsolete test saves. Future authorized
   work may minimally remove/simplify affected compatibility paths. This is not a repository-wide
   cleanup instruction and does not remove any code by documenting it.
7. **Preserve useful tests, not obsolete promises.** Historical fixtures still testing formulas,
   identity, transactions and failure protection remain valuable. An obsolete requirement that an
   unsupported old save must load is no longer a product obligation. Replace affected success
   expectations with honest incompatible-save rejection where appropriate, retaining current-state
   roundtrip, corruption, rollback and RNG regressions. Do not delete valid coverage wholesale.
8. **Set formal player-save support separately.** Before external long-term testing or formal release,
   the owner must establish a supported player-save baseline and evolution policy. This neither
   promises compatibility with all development history nor permits arbitrary loss of released progress.

### Policy versus implementation snapshot

The current public content is the newest `WorldContentRevision` value, `CURRENT_PUBLIC` (a package that changes what a save is checked against adds a revision and moves this marker — the enum in `world_content_revision.gd` is the list; `tests/core/world_revision_test.gd` fails when the fingerprint of the content facts Continue checks a save against changes without a new revision and its row in `tests/fixtures/world_revisions.json`)
with root schema 4 and item schema 3: every region's maps, with one NPC record per authored spawn point
(see below). P2B first published this shape with SOURCE_ENTRY_LAKE_V1 and ten NPC slots; each
later world publication added one revision. Placement validation, physical body binding and full
current capture/restore are published together.

Recognized unsupported content (every earlier revision, LEGACY_OLDPINE_V1 included) uses
`INCOMPATIBLE_DEVELOPMENT_CONTRACT` and the explicit Chinese New Game message; unknown content
uses `UNKNOWN_WORLD_REVISION`; current corruption remains a validation failure. I/O and unsupported
schemas retain separate typed outcomes. The public repository checks support before nested decode
and validates the complete current production ledger before Save or accepting canonical/backup/temp.
Unsupported primary content cannot be masked by backup content. Recovery remains explicit, with no
automatic load/promotion/rewrite, default entity repair or automatic New Game.

Current restoration preserves living/wounded/dead slots, corpses, inventories, allocator and all
three RNG streams without rerunning fresh NPC factories. Physical placement includes Lake's solid
water/perimeter and the shared half-open River/Lake seam. No combat Save was added. Internal LEGACY
regression fixtures use the base repository and current catalog explicitly; they are not a retained
five-human product world. Historical schema readers do not grant old public-world compatibility.
See [P2B evidence](../../migration/PHASE_OLDPINE_LAKE_SERPENT_PRODUCTION_P2B_RUNTIME.md).
Cold-process Continue (Lake five-alive and mixed death/corpse) was verified in
[P2C](../../migration/PHASE_OLDPINE_LAKE_SERPENT_PRODUCTION_P2C_ACCEPTANCE.md).

This policy does not rewrite the historical NGE/S6B approvals in DECISIONS. The
[STATUS](../STATUS.md) and the [project roadmap](../ROADMAP.md) distinguish current facts,
planned content and future authorization.

## Authority and identity

The following version-specific details are the current implementation snapshot described above.

- `GameSaveSnapshot` is the only root native-save authority.
- Its `NativeItemStateSnapshot` v3 member is the only item-persistence authority. Inventory, stacks,
  Equipment, Armor and typed food/liquid records compose through this format; no second Inventory
  save model exists. Embedded v1 has no food/liquid; v2 includes food but no liquid; v3 requires both
  arrays. Each version has a strict key set. Legal v1/v2 decode into v3 without granting/refilling
  consumables; definition validation rejects a food/liquid item missing its required state. Liquid
  records contain only stable item ID, typed content and remaining (empty0 is live). Root schema 4 /
  `WorldContentRevision.CURRENT_PUBLIC` is the current public content marker (one per package since SOURCE_ENTRY_OLDPINE_TRAIL_V1); schema 3 (DECISIONS「昼夜」) adds the
  root's required `day_seconds`, schema 4 (DECISIONS「天气」) the root's required `sky_level` and
  `sky_minutes_left`; an older file is refused. See
  [S6B](../../migration/PHASE_SNOW_TOWN_CORE_HUB_FRESH_WATER_SUPPLY_LOOP.md).
- `WorldItemInstanceIndex` is derived from restored Inventory and is never serialized as authority.
- Semantic character, item, NPC, corpse, spawn, and world identities persist across Load. Runtime Godot
  object identities are fresh.
- Dynamic item identity uses the session allocator's durable `{scope, next_dynamic_sequence}`. Restore
  never decreases the sequence and advances beyond represented same-scope IDs; ObjectID and gameplay RNG
  are not identity sources.
- One NPC record per authored spawn point. A dead NPC stays a tombstone until its room resets
  (`std/room.c` reset()); then the record holds the next generation (`<point>.character.<n>`) and the
  tombstone is gone. A corpse may name an earlier generation; it is checked against the NPC's
  definition. A living NPC record and its tombstone may not coexist. A saved NPC stands on its spawn's
  map, not necessarily in its home zone (random_move, DECISIONS 4D). Room reset schedules are not saved.

## Durable world boundary

- Player location is the sole saved active-map authority and includes region, map, zone, combat-location,
  and physical position. Restore rejects unknown or contradictory placement of the player instead of
  guessing or clamping it.
- Everyone and everything else (NPCs, corpses, dropped items) is saved and restored by one check,
  `MapPlacementValidator` (a character's footprint; a corpse's own footprint, or a body's where none
  fits near it). Save writes a thing off such a spot on the nearest spot that is one; Continue moves
  one a save put wrong (an older save, a redrawn map) to the nearest such spot, or leaves it where it
  was saved when none is near, and logs it — it never refuses a save for a non-player position
  (全项目审查「存得进去、读不出来」, 2026-11-10).
- What refuses a save and what does not (DECISIONS「存档只为要紧的事拒收」, 2026-12-23). Save and Continue
  share one check (`OldPineWorldRestoreComposition`), so whatever it refuses, no save of that journey can
  be taken either. It refuses only what the world cannot be built from: who someone is, which spawn they
  stand for, that the place they are in is one of this content's, whether they live, what belongs to whom,
  and a corpse that is not its victim's (gender, weight and capacity as the victim's own record; an NPC's
  age too; the player's own body may be younger than the player is now and lie under their earlier name).
  What only describes someone and is not what the content would derive now (an NPC's age, weight or
  capacity, or standing on a map nothing known takes them to; the name, age or gender on a corpse whose
  victim has no record of its own any more) is taken as saved and noted
  (`OldPineWorldRestorePreparation.notes`; the Continue logs them). A refusal names the path of the record
  it is about, and in its detail what is wrong with it where the path alone does not say.
- Someone no room places (called up by a spell in a fight, a bounty's outlaw, a conjured insect, a raised zombie) is
  never what stops a save: a conjured or raised one, an outlaw, and any of them who is dead is left out of
  it, fight or no fight; their corpse is kept. What someone left out carries is left out with them. A save
  from before 2026-12-23 may still hold such things, carried by nobody it knows: Continue drops them and
  notes it.
- A failed save says why (DECISIONS「存档没成要说清楚」): one the disk stopped tells the player to look at
  the disk (`GameSaveResult.of_the_disk()`), one the journey stopped that the reason is in the log — in the
  shell's own words for a manual and a closing-window save, as a toast and a line in 消息 for an automatic,
  决战前 or 死前 one, once nothing lies over the toasts (a fight, the menu, a scene, the death card, a map going up:
  `SharedGameplayUI.append_when_seen()`) — and the log keeps the outcome, the path and the detail of all
  five. A 死前 copy takes nothing from the journey: only the disk stops it, and its line does not name the
  log. An autosave moment merely passed over (a doorway, a fight about to begin) is no failure and is not
  logged. A file is at most 64 MiB (`GameSaveRepository.MAXIMUM_FILE_BYTES`; a new
  journey is 3.3 MB and grows by about 1.5 KB for each one killed and left lying); a save beyond it counts
  as the journey's fault, not the disk's.
- Alive and absent is durable for a summoned, drawn or staged spawn's NPC and for the street's idle
  folk indoors at night (DECISIONS「夜里冷清」; `WorldMapNpcIdle.goes_home_at_night()`, the one rule
  Save's eligibility, the save's own check and Continue read). Continue restores the saved hour and
  sky before it judges who is on the stage or indoors.
- Stable ACTIVE, fully committed UNCONSCIOUS, and coherent completed DEAD character states are durable.
- Save is rejected while any restart-unsafe transition is present: incomplete lifecycle work, a live
  FINAL corpse, opponents or lethal intent, guarding state, pending aggression or combat cadence, an
  active/partial map handoff or Cave exit, staged/disabled runtime owners, or temporary attribute
  modifiers without durable provenance.
- Busy is saved, not waited on (owner, 2026-10-17): the player's and every NPC's busy value and
  interrupt value, on every map, written only while one is non-zero and restored exactly.
- 尸体腐烂 (owner, 2026-10-23): a corpse record's optional `age_ms` (written above 0) is the world
  time since it was made; Continue goes on from it. A record without it starts at the Continue.
- 别的地图时间补算 (owner, 2026-10-23): the optional root key `away_ms` holds the world time each
  map other than the player's is owed, in ms (only maps owed some that time could change: one
  whose NPCs are all healed as made owes nothing, so New Game saves have none). Continue owes each the same and
  catches it up when the player comes onto it, drawing from no saved stream. Restore rejects a map
  outside the world or the player's own. A save without the key owes nothing; no revision change.
- 昼夜 (owner, 2026-10-27): the root's required `day_seconds` (0–86399, a decimal int64) is the time of day
  (DayClock) at the save, always written; Continue goes on from it. A time outside the day is rejected.
  Schema 3; a schema 2 file (without it) is unsupported.
- 现代基线 A (owner, 2026-10-31): the optional root keys `played_seconds` (a decimal int64, above 0) and
  `objective` (source-language text) are what a slot's row shows; a save without them shows none. No schema
  or revision change.
- 天气 (owner, 2026-10-27): the root's required `sky_level` (0–4) and `sky_minutes_left` (0–240, decimal
  int64s) are the cloud (SkyState) at the save and the game minutes to its next change, always written;
  Continue goes on from them (the next change's direction is drawn afresh). Schema 4; a schema 3 file
  (without them) is unsupported.
- Transient combat, cadence, Area membership, UI, and presentation state are rebuilt fresh after Load;
  they are not serialized.

## Repository and transaction guarantees

- The runtime has three manual slots and one autosave slot: `slot-1-v1.json`, `slot-2-v1.json`,
  `slot-3-v1.json`, `auto-v1.json`, each with its own `.bak` and `.tmp`. Release storage is
  `user://save-data/release/`; development and isolated tests use separate profiles. The older
  `default-v1.json` is neither read, migrated nor deleted (DECISIONS「存档位」).
- Save encodes and validates a temporary file before replacing the canonical file. The previous canonical
  file is rotated to `.bak`; failed replacement attempts rollback when possible.
- The slot list reads a file and parses its JSON, no more (`GameSaveSlotSummary`): format, schema, world
  revision and what the row shows. A READY row is advice; only a Load validates. Continue uses the newest
  READY slot by `saved_at_utc`, and the Shell fully inspects that one slot.
- The autosave (DECISIONS「自动存档」) captures on the main thread under the same eligibility as Save and
  never while the player is a ghost; validation, encoding, the temporary file, its read-back and the
  replacement run on a worker, through the same repository guarantees. Save, Load, the slot list and the end
  of a Session wait for it. An autosave that cannot run is skipped, not queued. The autosave's `.bak` is
  offered as the previous autosave, an explicit recovery.
- The window closed over a journey (DECISIONS「关窗口先存一份」) is a Save into `auto-v1.json`, whenever the
  last autosave was: same eligibility, same check, same rotation (the autosave before it becomes the
  `.bak`), never for a ghost (`OldPineSaveEligibilityResult.Outcome.GHOST`: 系统 → 存档 takes one). The game
  quits once it is written; one that cannot be taken or written asks the player first. A save the game is
  writing by itself goes first, waited for over frames. Closed again after fifteen seconds of a save that
  does not end, the process is ended there and then (the usual way out waits for the write), which leaves
  the files as a crash at that point would; and once the player has chosen to leave, a save the game is
  writing by itself is waited for as long and no longer. The manual slots and the slot selected are not touched. While
  New Game's opening card is up there is no journey to lose: the game quits at once and the autosave's
  slot, which may hold another character's journey, stays as it is. A process ended without that request
  (a crash, the task manager, the system shutting down before it is done) saves nothing, and the last good
  files stand.
- Two more slots are written by the game, never by the player's Save, and listed for Load only once they
  hold something: `keep-v1.json` (决战前, DECISIONS「决战前存档」) and `death-v1.json` (死前存档,
  DECISIONS「死前存档」). As the death card comes up, `auto-v1.json` of the same journey is copied into
  `death-v1.json` byte for byte (nothing is captured; on a worker, through the same temporary file,
  full read-back and rotation as a Save; a source that does not read back changes nothing). Only the
  next death replaces it, and not while an earlier corpse of the player still holds things; the
  replaced file becomes its `.bak` (the older `.bak` goes, as on any Save). Apart from the
  autosave's roll (the closing window's save among it) and the 决战前 save, this is the only
  replacement the game makes by itself.
- Load never silently selects `.bak` or `.tmp`. A valid recovery candidate is reported as
  `BACKUP_AVAILABLE`; the Application Shell presents explicit recovery choices through the Host.
- A running Load is an A/B transaction. Candidate B is independently decoded, validated, composed,
  staged, activated, attached, and verified before Session A is destroyed. Failure preserves and resumes
  A. Success exposes exactly one playable B.
- Startup Load is explicit. Failure is reported and is not disguised as a successful New Game.
- A Load in play (the pause's list, the death card) is the same A/B transaction; the replaced Session leaves
  the slot at once.
- 取消经典模式 (owner, 2026-11-10): no save carries a character `pace`. A file written while the game
  had two paces still has it: `"modern"` is read on and the field dropped; `"classic"` is refused as
  another development contract's (`INCOMPATIBLE_DEVELOPMENT_CONTRACT`, the slot's row 「来自不兼容的版本」),
  never read as a modern world; reading and listing leave the file alone (a later Save into that
  slot replaces it as it would any file: to `.bak`, then gone with the Save after).
- Restore consumes zero gameplay RNG. The combat, NPC-initialization, and world-interaction streams resume
  from their exact saved seed/state pairs. What the world does once it stands is play, not restore: someone
  the story still needs who is dead in the save is made anew as the player arrives on that map, by a
  Continue too (DECISIONS「死了却还有戏的人」), from the NPC stream and as the next generation, as a room
  reset would.

## Current product boundary

The production Runtime Host exposes typed Save/Load requests and owns the replaceable Session.
The integrated [Application Shell](APPLICATION_SHELL_CONTRACT.md) supplies explicit New Game,
Continue, Pause-menu Save and recovery choices; the [Mobile contract](MOBILE_APPLICATION_CONTRACT.md)
adds lifecycle/input behavior without a save of its own. There is no implied cloud synchronization, encryption,
store-signing or historical-save migration commitment. These current product consumers extend the
original Phase 10B foundation; the current implementation changes are bounded by the P2A report above.
