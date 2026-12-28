# Build and CI

## Supported toolchain

- Python 3.12 (standard library only; local validation used 3.12.13).
- Godot **4.8** exactly (4.8.stable, not a later patch), with matching `4.8.stable` standard export templates.
- Windows target: Windows x86_64, unsigned Release ZIP.
- Android target: Temurin JDK 17.0.18+8; Android SDK Platform-Tools 35.0.0 or newer,
  Build-Tools 35.0.1, Platform 35, Command-line Tools 20.0, CMake 3.10.2.4988404, and NDK r28b
  (28.1.13356709). These are the Godot 4.7 requirements
  pinned by Phase 10A; Android is paused and they were not checked again for 4.8.
- iOS target: macOS with Xcode. CI uses `macos-15` and explicitly selects Xcode 26.3
  (iOS 26.2 SDK). The recorded remote proof is listed under GitHub Actions below.

The project renderer, feature version, Jolt configuration, scenes, and gameplay settings do not
diverge per platform. Phase 10A enabled the shared ETC2/ASTC texture import required by the Android
exporter.

## project.godot

Godot writes `game/project.godot` itself: the editor and the Godot AI plugin save the whole file
from memory, dropping comments and every setting at Godot's own default. Keep the file in that form
(change settings in the editor, or let `ProjectSettings.save()` write it) so a save leaves it
unchanged; reasons go here, not into the file. `tests/application/project_settings_test.gd` fails
when the file is not as Godot writes it, and pins four settings:

- **Vulkan on Windows.** Godot's D3D12 driver reserves at least 64 KB of GPU memory per buffer, and
  a voxel map holds thousands of small MultiMesh buffers (乔阴县城 1.2 GB under D3D12, 0.1 GB under
  Vulkan); visited maps used to stay built, so a long session ran the GPU out of memory (black or
  grey screens, torn floors, low frame rates; `build/leak/census.gd` measures it). Now only the
  last three maps visited keep their voxel world (`feel.voxel_worlds_kept`); the rest are built
  again on return. Vulkan is Godot
  4.8's built-in default, so the file does not list it (new projects get `d3d12` from the
  project template). If an engine upgrade changes the default, the test fails: write
  `rendering_device/driver.windows="vulkan"` back under `[rendering]`.
- **The mobile renderer** (`renderer/rendering_method="mobile"`).
- **Canvas textures drawn nearest** (`textures/canvas_textures/default_texture_filter=0`): pixel text
  and frames stay sharp squares wherever a control lands (DECISIONS「像素界面」).
- **No built-in full-screen key** (`window/size/enable_toggle_fullscreen_shortcut=false`): since 4.8
  Godot turns the window into a full screen on Alt+Enter by itself; only the 设置 page may
  (DECISIONS「窗口就是窗口」).

## Official Godot bootstrap

CI and clean environments can download the pinned official editor/templates with:

```text
python tools/ci/bootstrap_godot.py --platform windows --output build/toolchain
python tools/ci/bootstrap_godot.py --platform linux --output build/toolchain
python tools/ci/bootstrap_godot.py --platform macos --output build/toolchain
```

The script downloads from the official `godotengine/godot-builds` 4.8-stable release, verifies each
archive against the SHA-512 pinned in `tools/ci/bootstrap_godot.py` (`PINNED_SHA512`, copied from the
release's `SHA512-SUMS.txt` once), and prints the resolved `godot` and `templates` paths. It fetches no
sums file: a sums file from the same page as the archives would prove nothing if that page changed.
A new Godot version pins its own hashes. The script does not commit downloaded files.

## Verify the repository

```text
python tools/ci/verify.py --godot <path-to-godot-4.8>
```

The steps are:

1. Python tooling unit tests (beside steps 3 and 4; log `build/verify-tooling-tests.log`, shown
   only when they fail);
2. repository/static checks (first, before anything else);
3. development-project headless editor validation;
4. every `game/tests/**/*_test.gd` suite, each in its own Godot process, several at once
   (`--jobs N`, default one per CPU but no more than the free memory holds beside 6 GB for the
   desktop; a suite waits to start while less than 3 GB is free; logs in
   `build/verify-suites/logs/`);
5. real sanitizer plus sanitized-project headless validation, then the start-up smoke on that
   cleaned copy (`tools/ci/start_smoke.py start`: main menu, 新的旅程, a few hundred frames, one
   save through 系统; any ERROR, SHADER ERROR or SCRIPT ERROR line fails it). The copy is made
   before step 4; its import and start run beside it (log `build/verify-release-import.log`).

Every Godot process verify starts runs below normal priority, so the desktop stays usable while
the suites fill every core.

`--suites <paths>` runs every step but only these suites in step 4 (a `*_test.gd`, or a folder of
them): the local check of a package, whose CI then runs every suite. `--changed-since <ref>` and
`--scope docs|tooling|locale|full` run only what a change needs (`tools/ci/change_scope.py`; CI
does this on every PR, a manual run checks everything):

| The change touches only | Runs |
|---|---|
| docs (`docs/`, `*.md` outside `game/`) | steps 1 and 2 |
| tools (outside `tools/ci`, `tools/build`, `tools/maps`, `tools/l10n`), and docs | steps 1 and 2 |
| translations (`game/locale/`, `tools/l10n/`), and the above | every step; in step 4 only the suites that switch language |
| anything else (any other path under `game/`, the CI, a path no rule names) | everything |

On CI a narrower change also skips the Windows build.

Platform exports are intentionally separate from routine verification.

During development, run only the affected suites (a `*_test.gd` path or a directory of them):

```text
<godot> --headless --fixed-fps 60 --path game --script res://tests/run_suite.gd -- tests/core tests/runtime/snow_inn_foundation_test.gd
```

`--fixed-fps 60` is what verify uses: each frame steps the game 1/60 s and the next starts at once,
instead of waiting for the wall clock (a suite that walks or fights runs several times faster).

A new `*_test.gd` suite needs no registration: step 4 finds it. Each suite must pass on its own,
not rely on what an earlier suite left behind. Steps 3 and 5 fail when Godot prints a `SCRIPT ERROR`
line (an import on a cold cache logs missing-import ERROR lines of its own, so those do not count
there). Step 4 fails a suite on any `SCRIPT ERROR`, and on any `ERROR` or `SHADER ERROR` (an engine
error or a `push_error()`) the suite did not declare: a suite that provokes one on purpose names it
in `const EXPECTED_ERRORS := {"<part of the message>": <how many>}` and the count must match
(`tests/support/suite_errors.gd`). A fight that aborts fails its suite too unless the suite takes the
count; a suite that only needs a fight out of the way ends it with
`CombatEncounterCoordinator.stop_where_it_stands()`. Step 4 also fails a suite that times out, exits
nonzero or returns no result.

The windowed walkthrough every package gets before its PR, one command (main menu, 新的旅程, a save,
then each map in turn with a screenshot under `build/walkthrough/shots/`; fails on any error line):

```text
python tools/ci/start_smoke.py walk --godot <godot> [--maps snow.outdoor,snow.inn_upstairs,cloud.outdoor] [--screen 1]
```

The waits the player feels are measured with `game/tests/dev/perf/probe_perf.gd` (windowed; an
isolated save profile, the focus pause off): `fight [n]` times a fight's closing and the frame its
autosave falls in, `save [n]` the autosave's capture and 继续, `maps a,b,c` a map change, the video
memory and a screenshot. Against an exported build it runs from outside the pack:
`<godot> --main-pack <dist>/windows/Eastern-Stories-Godot.pck --script <abs>/game/tests/dev/perf/probe_perf.gd -- fight <out.json> 5`
(the Godot binary with the exported pack: the release `.exe` takes no `--main-pack`).
Four small cores (the weak-machine stand-in of DECISIONS「等待的量」): start the process with
`ProcessorAffinity = 0xF0000` (logical cores 16–19). Take no timings while another verify runs.

A real window loses its focus to any click elsewhere, and 切出窗口时暂停 (on by default) then pauses
the game under its pause page. `walk` turns it off for its run (`lifecycle_adapter().pause_on_focus_loss
= false`, the user's settings file untouched) and fails a map shot taken while the shell is not
playing (`focus_held()` false, the tree not paused). A session's own windowed script (a walk kit
under `build/`, a measuring script under `game/tests/dev/`) must do the same: turn the focus pause
off right after the shell is in the tree and check that it is playing before each shot or timing.

The Phase 10B4 QA bridge (F6 saves, F7 corrupts the development save) is opt-in:

```text
<godot> --path game --script res://tests/runtime/run_with_qa_bridge.gd
```

## One sanitized production project

All targets use the same flow:

```text
development game/
    -> tools/build/prepare_release_project.py
    -> build/release-project/
    -> Windows / Android / iOS export
```

The staging directory is deleted and recreated. The sanitizer removes the Godot AI addon, helper
autoload, editor plugin activation, early `mcp_test.tscn` smoke scene, remote-debug/6107 argument,
`.godot` cache, `game/tests/`, QA startup configuration and the development save slot setting. Test fixtures and fake capabilities
must not be production dependencies. It retains the canonical
`res://scenes/application/application_shell.tscn`, production Shell/settings/capability code, persistent
Runtime Host, and native Save/Continue/recovery runtime. It also retains responsive presentation,
SafeArea, touch capture/adapter, Android Back/exit, typed lifecycle/activity and explicit Resume-gate
logic, mobile logical-size overrides and sensor-landscape configuration. All test fakes remain
excluded. It verifies required production paths, scans
for forbidden references and local absolute paths in shipped source, and checks that the source tree
digest is unchanged. No repository-level
`reference/es2`, migration docs, CI scripts, or build tools are copied.

To inspect the sanitizer alone:

```text
python tools/build/prepare_release_project.py --source game --output build/release-project
python tools/build/prepare_release_project.py --output build/release-project --validate-only
```

Never run a production export directly from the development `game/` checkout. The build entrypoint
injects absolute custom-template paths only into the temporary staging preset. Should it happen
anyway, the presets exclude `tests/*` and `addons/*` and export to `build/editor-export/`, not
`dist/`, and an exported build never reads the development save slot (`OS.has_feature("template")`).

The build writes its version into the staged `project.godot` (`application/config/version`): the
short commit, with the tag when the commit has one (`v0.3 (1a2b3c4d)`), `-dirty` for a build from a
changed worktree. A development run has none and shows `dev`. The version stands small on the main
menu and on 系统, every save records it (`metadata.build_commit`), and the log's first line after
Godot's own banner names it with the renderer (`Eastern Stories <version> · Godot … · <driver> driver, …`). CI's Windows job
starts the exported game headless for a few hundred frames and fails on a nonzero exit or any error
line (`tools/ci/start_smoke.py exe`).

`application/config/name` stays `Eastern-Stories-Godot`: the save folder is named after it
(`%APPDATA%/Godot/app_userdata/Eastern-Stories-Godot`), so renaming it would leave every player's
saves behind (`tests/application/project_settings_test.gd` pins it).

## Runtime save storage

Release saves live under `user://save-data/release/` (three manual slots, the autosave and the
「决战前」 keep save); development and isolated test profiles use separate child directories. The
files, the write and recovery rules and Load in play are in the
[native Save/Load contract](contracts/NATIVE_SAVE_LOAD_CONTRACT.md#repository-and-transaction-guarantees);
the menu side is the [Application Shell contract](contracts/APPLICATION_SHELL_CONTRACT.md).

Mobile background/focus loss causes **zero new Save requests**. An already-requested manual Save
may finish through the normal transaction; lifecycle does not cancel, duplicate or retry it. Same-
process return preserves memory; cold Continue restores the last completed manual Save. There is no
lifecycle/termination autosave or promised background-time reservation. See the
[Mobile Application contract](contracts/MOBILE_APPLICATION_CONTRACT.md).

## Application settings storage

Typed application settings use `user://settings/application-v1.cfg`, independently of gameplay saves,
profiles, schema, and recovery. Settings load before Menu and are available from Menu and Pause.
The window mode (窗口 / 无边框窗口 / 全屏) is editable only through the native desktop capability;
embedded, headless, and platform-managed windows show no editable mode control. Unusable settings
do not block Continue; failed preference persistence is reported separately from gameplay Save.
Mobile adds no new preference or autosave setting; its lifecycle policy is defined by the separate
mobile contract.

## Unified builds

Windows:

```text
python tools/build/build.py --target windows --godot <path-to-godot-4.8> --templates <path-to-4.8.stable-templates>
```

Output:

```text
dist/windows/Eastern-Stories-Godot.exe
dist/windows/Eastern-Stories-Godot.pck (when emitted separately)
dist/windows/build-manifest.json
dist/Eastern-Stories-Godot-windows-x86_64.zip
```

Windows release checklist (rendering). The game writes the renderer it actually runs on as the
first line of its log after Godot's banner (`Eastern Stories <version> · Godot … · <driver> driver, …`) (`%APPDATA%/Godot/app_userdata/<project>/logs/godot.log`); a
driver given on the command line, by Steam or by Godot's own fallback may differ from Vulkan. Before
a release, run the exported game windowed through 乔阴县城 and 雪亭镇 three times and compare the
picture and the video memory (`Performance.RENDER_VIDEO_MEM_USED`; the kit is
`game/tests/dev/perf/probe_perf.gd`, mode `maps`; it replaces 2026-11-12's `build/perf-r/probe_maps.gd`):

1. As shipped (Vulkan, mobile renderer): 2026-11-12, RTX 4070 SUPER, 530 MB at the start,
   594 MB after 乔阴, 606 MB after 雪亭镇.
2. `--rendering-driver d3d12`: Godot switched to the forward_plus renderer; the picture matched,
   but video memory went 624 → 1171 → 1468 MB (the 64 KB per buffer above), so a long session on
   D3D12 still runs a smaller GPU out of memory.
3. `--rendering-driver opengl3` (also what Godot falls back to when Vulkan cannot start): the
   compatibility renderer; video memory low (342 → 408 → 420 MB) but the picture much darker:
   roofs and trees near black, as at night. Not supported for players until this is looked at.

Android:

```text
python tools/build/build.py --target android --godot <path-to-godot-4.8> --templates <path-to-4.8.stable-templates> --android-sdk <android-sdk> --java-sdk <temurin-jdk-17.0.18+8>
```

The build writes Android SDK/JDK paths to an isolated generated EditorSettings tree instead of
reading a developer's normal Godot settings. It generates a random ephemeral QA keystore, supplies it
through Godot's documented export environment variables, validates the APK/package ID with `aapt2`
when available, and deletes both the QA key and the isolated generated EditorSettings/keystore tree
in a `finally` boundary.

Output:

```text
dist/android/Eastern-Stories-Godot-android-arm64.apk
dist/android/build-manifest.json
```

This is a **TECHNICAL / QA BUILD**, not a Play Store release. A later build signed with another
ephemeral key may require uninstall/reinstall. No permanent Play signing credential exists here.
Preserve existing app data and obtain approval before uninstalling a test package to resolve a
signature mismatch.

For an x86_64 Android emulator, explicitly append `--android-technical-abi x86_64` to the Android
command above. The option is Android-only and changes only the disposable staging preset. Output is
`dist/android-technical-x86_64/Eastern-Stories-Godot-android-technical-x86_64.apk` with a manifest
marking the technical ABI. Without that option, normal Android remains ARM64; CI uses the normal
command. The ABI option does not change renderer, signing policy or package identity.

A separately disclosed emulator renderer override such as `gl_compatibility`, isolated package ID
or test observer belongs only to disposable technical staging, never the shared production project
or normal CI. Validate a pristine sanitized stage before such instrumentation and do not describe
the instrumented artifact as a pristine release or ARM64/Vulkan hardware qualification.

iOS (macOS only):

```text
python tools/build/build.py --target ios --godot <path-to-godot-4.8> --templates <path-to-4.8.stable-templates>
```

The command fails clearly on non-macOS hosts. On macOS it exports the generated Xcode project,
discovers the actual project/workspace and scheme through `xcodebuild -list -json`, then compiles the
Release target for generic iOS with signing disabled. It packages the Xcode project, manifest, and
compile log. GitHub Actions workflow run `33350605585` proved the exact generated project and
command on commit `557a678c991d1509ed2d10b1c6053493ae5b74a4`.

Godot 4.7.2's official iOS template was built against the Xcode 26 SDK surface and does not link
against Xcode 16.4/iOS 18.5 (`CADynamicRange*` and `MTLTensorDomain` remain unresolved). The same
template also references `SDL_IsIPad` and `SDL_IsAppleTV` without defining them, matching upstream
[Godot issue #122549](https://github.com/godotengine/godot/issues/122549). Phase 10A therefore pins
Xcode 26.3 and compiles the narrow `tools/build/ios_sdl_compat_shim.m` object into the unsigned
validation build. Remove this compatibility shim when a pinned Godot release provides the symbols.

No certificate, Provisioning Profile, Apple secret, IPA, App Store, or TestFlight claim is involved.

## Identity and technical versions

No pre-existing Android package or iOS bundle ID was found. Phase 10A therefore uses:

```text
com.example.easternstoriesgodot
```

Status: **PROVISIONAL_NON_STORE_ID**. It is not a domain/publisher claim and must be replaced before
permanent signing or store submission. Mobile version name `0.0.0-dev` and numeric build/code `1` are
technical exporter inputs, not a product version policy.

The iOS exporter requires a syntactically non-empty ten-character Team ID; the preset uses the
obvious placeholder `XXXXXXXXXX` only to generate an unsigned Xcode project. It is not a Team ID or
signing identity.

## Build manifests and clean output

Each target manifest records target, full Godot version string, Git commit, dirty status, Release
type, UTC timestamp, package ID where relevant, signing mode, and toolchain evidence. It contains no
secret or private local path. Local dirty builds are allowed; `--require-clean` is available and is
used in CI.

Each target rebuild removes only its controlled staging/output directory. The tooling never runs
`git clean` and never mutates `game/`. Generated output lives under ignored `build/` and `dist/`.

## 试玩一轮

The owner's playtest (ROADMAP「After the grey box」step 1; the checklist is
[STATUS 待试玩](STATUS.md#待试玩)) is played on one pinned commit of `main`, never on the shared
checkout: other sessions merge into `main` every day, and a merge that moves the world revision
(`WorldContentRevision.CURRENT_PUBLIC`, `game/core/persistence/world_content_revision.gd`) makes every
save of the round refuse to load (DECISIONS「修订号指纹」; it moved about twenty times between 2026-11-04 and 11-12). A
round:

1. **Cut.** `python tools/build/playtest_round.py cut` (`--name playtest-<date>` by default;
   `--dry-run` prints what it would do). It fetches `origin/main`, makes the annotated tag
   `playtest-<date>` on it (its message names the commit and the world revision), pushes the tag,
   and runs `ci.yml` by hand on it (`workflow_dispatch`): the `Windows Release Build` job makes the
   ZIP from exactly that commit (`build-manifest.json` records it, `tools/build/build.py`). Pushing a
   tag is the owner's call: the agent cuts a round only when the owner says so. If the push or the
   dispatch fails, or the run fails, run `cut` again with the same `--name`: a tag already on origin
   (on the same commit as the local one) is resumed — CI is started on it again unless a run on it
   succeeded or is still going. A failed command prints what `git` or `gh` said.
2. **Fetch.** When the run is green, `python tools/build/playtest_round.py fetch playtest-<date>`
   downloads the artifact into `build/playtest/<tag>/` and unpacks `game/` there: that `.exe` is the
   game of the round, from New Game or Continue, in the release save slot. Beside it,
   `build/playtest/<tag>/source` is a detached worktree of the tag: open its `game/` in Godot 4.8
   for the dev starts (`tests/dev/chapter_start.tscn` + F6, 「起点 N」 in the checklist) on the same
   code; those saves go to the development slot, which every checkout of the project shares (manual
   saves stay, but a chapter start's first autosave replaces that slot's autosave). Nothing is deleted; a finished round's folder and
   worktree are removed by hand (`git worktree remove build/playtest/<tag>/source`).
3. **During the round.** Packages keep merging into `main`; the round does not take them. A fix the
   round needs is played in the next round's tag. `python tools/build/playtest_round.py status
   playtest-<date>` lists what `main` merged since the tag and says whether `main`'s world revision
   moved: if it did, a new round needs a New Game (or a 起点), and its PRs say so (「需要新游戏」).
   A PR that changes the world revision during a round says in its description that the round's
   saves will not load on it.
4. **After.** What the round found goes into ROADMAP step 2's defect list; the 待试玩 lines it settled
   leave STATUS.

A round's build names itself: built on the tag, its version (above, under「One sanitized production
project」) is the tag and the short commit (`playtest-<date> (1a2b3c4d)`), shown on the main menu and
on 系统 and recorded in every save, so a defect report says which round it came from.

## GitHub Actions

`.github/workflows/ci.yml` implements one integration gate: a ready pull request targeting `main`
runs on open, reopen, synchronization, and transition from draft to ready. Merging runs nothing
(owner, 2026-10-04: one run per change), and neither do pushes to a phase branch before a PR
exists. Draft pull requests may exist for explicitly requested collaboration, but the
expensive jobs are skipped while the PR remains draft. Manual dispatch remains available for an
intentional diagnostic run.

The repository's recommended remote ruleset requires PR-only integration into `main` and both
stable PR checks. The workflow does not infer merges from commit messages. See
`docs/production/REPOSITORY_POLICY.md` for the complete branch lifecycle, CI event matrix, failure
handling, and the distinction between implementation completion and full integration closure.

The workflow contains:

- `Godot Verify` on `ubuntu-24.04`, a summary job that passes only when `Godot Verify (checks)`
  and every `Godot Verify (suites K/N)` shard pass (together they run all of `verify.py`; the
  suites are split by `tools/ci/suite_seconds.json`, refreshed from one or more green runs with
  `python tools/ci/refresh_suite_seconds.py --run <id> [<id> ...]`. Multiple runs give each suite
  its median time).
- `Windows Release Build` on `windows-2025`.

CI builds no Android or iOS target since the mobile port was paused (owner 2026-11-04,
[DECISIONS「手机端暂停」](../migration/DECISIONS.md)); the Android and iOS commands below still
work locally. Until then CI also ran `Android Release Build` (`ubuntu-24.04`, Temurin JDK
17.0.18+8, pinned SDK packages) and `iOS Build Validation` (`macos-15`, Xcode 26.3); git history
keeps both jobs.

The Windows build runs beside `Godot Verify`, not after it; the gameplay suites run only in its
shard jobs. All jobs use Godot 4.8 and repository scripts. No project secret is required.

Artifact name: `eastern-stories-godot-windows-x86_64`.

Workflow presence alone is not evidence that GitHub Actions passed. Workflow run `33350605585` on
commit `557a678c991d1509ed2d10b1c6053493ae5b74a4` completed successfully with the four jobs then
required green: `Godot Verify`, `Windows Release Build`, `Android Release Build`, and
`iOS Build Validation`. All three platform artifact uploads also succeeded.

## Local proof recorded for Phase 10A

On the implementation workstation, the official checksum-verified Godot
`4.7.2.stable.official.ed1daf0bf` editor and matching templates produced:

- an unsigned Windows x86_64 Release ZIP;
- an Android ARM64 technical Release APK (27,490,697 bytes), signed with the per-build ephemeral QA
  key and independently confirmed as `com.example.easternstoriesgodot` by Build-Tools 35.0.1
  `aapt2`;
- a clean-checkout simulation containing repository verification, all 8,719 gameplay assertions,
  the real sanitizer, sanitized-project validation, and a Windows Release export.

The successful local Android SDK had Platform-Tools 37.0.1. Build-Tools 35.0.1, Platform 35,
Command-line Tools 20.0, CMake 3.10.2.4988404, and NDK 28.1.13356709 were all explicitly validated.
The workstation also contained newer SDK packages, so the Godot exporter selected its compatible
36.0.0 signer internally; Phase 10A requires the documented Godot 4.7 baseline packages and records
tool availability rather than claiming that every extra package on a developer machine is absent.

iOS cannot be compiled on this Windows host. Its Godot export plus unsigned Xcode Release compile
was proven remotely on `macos-15`/Xcode 26.3 in workflow run `33350605585`; it is not claimed as a
local PASS.

## Clean rebuild and diagnostics

If Godot is missing, resolution priority is `--godot`, `GODOT_BIN`, then `godot`/`godot4` on PATH.
The build rejects any version other than 4.8 and reports the exact missing target template. Android
also reports each missing pinned SDK/JDK dependency. iOS reports the macOS/Xcode requirement.

The committed-HEAD clean-checkout simulation is:

```text
python tools/ci/clean_checkout_smoke.py --godot <path-to-godot-4.8> --templates <path-to-4.8.stable-templates>
```

It creates only `build/clean-checkout/` from `git archive HEAD`, so untracked files, dirty working-tree
edits, local `.godot` imports, and existing generated state are excluded. It refuses output outside a
child of the repository's controlled `build/` directory and does not touch or clean the primary
workspace.

## Mobile product boundary

The first release is desktop only and the mobile port is paused: a phone version would split
Steam sales, and visuals are not cut for phone frame rate
([DECISIONS「手机端暂停」](../migration/DECISIONS.md)). CI no longer builds Android or iOS. The
presets and the shared mobile layer below stay in the project, untested: its phone-only suites
were removed (the desktop layout checks live on in `tests/presentation/responsive_layout_*`, with
the Steam Deck's 1280x800). They are not release targets.

The shared mobile layer provides responsive Shell/HUD/item panels, SafeArea, a fixed digital
pad, Android Back and lifecycle freeze/explicit Resume, with manual saves only. It keeps one
logical 1280x720 base, canvas_items/expand and both sensor-landscape directions. See the
[Mobile Application contract](contracts/MOBILE_APPLICATION_CONTRACT.md) for supported boundaries.

Installed x86_64 Android emulator evidence does not qualify physical Android multitouch, ARM64,
production Vulkan or general device compatibility. The shared iOS source/export path does not
qualify iPhone/iPad simulator/device runtime; the unsigned iOS Xcode compile is no longer run in
CI. Permanent identity/signing, hardware qualification and store-oriented release gates
belong to a planned mobile port, not a successful build alone.
