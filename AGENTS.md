# AGENTS.md

Instructions for any coding agent working in this repository (Claude Code, Codex, Cursor, Copilot and others). Skills, in the open Agent Skills format, live in `.agents/skills/`; Claude Code reads this file directly, and finds the skills through `.claude/skills`, which links there.

Warble is a macOS 15+ app that shows what's playing in the notch and controls it. It's an Xcode project, `Warble.xcodeproj` (Swift 6 language mode, strict concurrency), whose only Swift dependency is the Sparkle package; it also bundles mediaremote-adapter, a git submodule a build phase builds with CMake. `Package.swift` holds only WarbleModel and its tests, for the Linux build. Its repository layout, tooling and release pipeline come from Shot (`LorcanChinnock/shot`); when you need a pattern this repo doesn't have yet, look there first. The rules both apps share are in [Shot's standards](https://github.com/LorcanChinnock/shot/blob/main/docs/standards.md).

## Mantra

By default, Warble is calm: a small, fast notch that shows what's playing and stays out of the way. Extras are built in, but they start off.

- Nothing may slow the hover → expand path or a click on play/pause.
- When nothing is playing, Warble draws nothing and uses no CPU: no timers, no polling. The one exception is the empty notch: a real notch, or a virtual one set to Always, stays as a still, empty shape that takes a hover and opens a one-line note, so it never feels broken.
- The default is the simplest state, and every extra starts off.

## Who uses Warble

Design and write for the first person on this list; the later ones opt in to more.

- **The listener.** Wants play/pause, skip and to see what's on. Never opens Settings. Every default is set for them.
- **The music fan.** Switches speakers.
- **The external-display user.** Uses the virtual notch on a Mac without a notch, or with the lid closed.

What this means in practice:
- UI strings, Settings and the user guide speak to everyone. Avoid jargon.

## Commands

```bash
make test                         # WarbleModel and WarbleCore unit tests (Swift Testing)
make test-linux                   # WarbleModel tests in Docker on Linux, as CI runs them
make coverage                     # line coverage per file for WarbleModel and WarbleCore, lowest first (not a gate)
make test-install                 # site/public/install.sh against a fake release (test-uninstall: uninstall.sh)
make perf                         # PerfTests alone: the timed paths with budgets in docs/performance.md
make e2e                          # scripts/e2e.sh: run WarbleDev with docs/demo and check it shows, pauses, plays and skips the song (macOS, needs Accessibility). APP=path tests a built app, but it refuses `Warble.app` outside GitHub's runners
make lint                         # scripts/lint.sh: bans patterns that caused bugs (see below); on macOS also scripts/strings.sh --check
make strings                      # sync Resources/Localizable.xcstrings with the strings the build extracted
make build                        # Debug build of the app, as Xcode's Build does
make bundle                       # archive a universal Release build/WarbleDev.app only
make dist                         # the only build of Warble.app with the Sparkle feed, plus Warble-dSYMs.zip, the crash symbols (release.yml runs it)
make dmg                          # scripts/dmg.sh: build/Warble.dmg, the drag-to-Applications disk image, from build/Warble.app (after make dist), then mount it and check the app, the Applications link and the signature
make run                          # without Xcode: Debug build, quit other copies, launch (APP_ARGS=… for the app)
make stop                         # quit WarbleDev and reopen the installed Warble if a run quit it
cd site && npm run dev            # the website (see site/README.md)
make test ONLY='WarbleModelTests/notchSitsBetweenTheMenuBarAreas()'   # one test or suite
```

- In Xcode, open `Warble.xcodeproj`: the **Warble** scheme runs and debugs WarbleDev (⌘R, which first quits every other WarbleDev and the installed Warble) and runs the test plan `Tests/Warble.xctestplan` (⌘U). `make` builds the same project through `scripts/xcodebuild.sh` into `build/DerivedData`, never Xcode's own folder, since Xcode 27 can leave a test bundle unsigned when both build into one.
- Build settings live in `Config/*.xcconfig`, never in the project file: `Shared.xcconfig` (version, signing, Swift), `Debug`/`Release`, and one per target. `Config/Local.xcconfig`, which git ignores, takes personal overrides. Folders are synchronised, so a new Swift file in `Sources/` or `Tests/` needs no project edit.
- `PerfTests` run only when `WARBLE_PERF` is set, which `Tests/Perf.xctestplan` (`make perf`) does, so ⌘U and `make test` skip them. Xcode 27 doesn't apply a test plan's selected or skipped tests to Swift Testing suites, so don't rely on them.
- Signing uses the `Warble Dev` certificate from `scripts/make-dev-cert.sh`, so permissions such as Automation survive rebuilds. Without it, `scripts/xcodebuild.sh` signs ad hoc and warns.
- Logs: `/usr/bin/log stream --predicate 'subsystem == "com.lorcanwashere.Warble.dev"'` for WarbleDev, `com.lorcanwashere.Warble` for a release (in zsh, plain `log` is a builtin). Use `Logger.warble("category")` from `Sources/Warble/App/Log.swift`.

## Running and testing locally

Run WarbleDev through Xcode, with the `run-warbledev` skill (`.agents/skills/run-warbledev/SKILL.md`): it uses the Xcode tools to build, run, read the console, debug and stop. A real installed version is `/Applications/Warble.app`, usually from the curl installer on the website. Never install over, rename or delete `Warble.app`; it is the copy the user relies on.

- **Only one WarbleDev runs at a time.** The Warble scheme's Run pre-action and `make run` both call `scripts/dev.sh prepare`, which quits every other WarbleDev (another worktree's, an earlier run, one Xcode is debugging) and the installed Warble, and notes that the release was running. Never start WarbleDev any other way, such as `open` on a built app.
- **Always stop it when finished:** `StopProject`, then `scripts/dev.sh stop` (or `make stop`), which quits anything left and reopens the installed Warble if a run quit it. `scripts/dev.sh status` shows what's running.
- Preview states and languages are launch arguments in the scheme, all off; the Xcode tools can't pass arguments, so use `make run APP_ARGS='-notchPreviewState resting'` for them, then `make stop`.
- Leave WarbleDev's settings (`com.lorcanwashere.Warble.dev`) and any Automation permission it has in place, so the next run doesn't ask for the permission again.

## Architecture

Three code targets in `Warble.xcodeproj`, plus `WarbleModelTests` and `WarbleCoreTests`. WarbleModel and WarbleCore are static frameworks, so the app is still one binary.
- `Sources/WarbleModel`: logic that needs only Foundation, so CI builds and tests it on Linux: the app's state, `reduce` and their ports (`App/`), notch geometry, playback state and its interpolation, the hover state machine, source priority. It may import CoreGraphics only inside `#if canImport(CoreGraphics)`. Linux Foundation has `CGFloat`, `CGPoint`, `CGSize` and `CGRect`, but not `CGPath`, `CGColor` or `CGImage`.
- `Sources/WarbleCore`: logic that needs Apple frameworks but no window, display or permission, including the real side of most ports: the now-playing sources, Core Audio volume and outputs (`SystemVolume`, `CoreAudioOutputs`), artwork colours and `TimerScheduler`.
- `Sources/Warble`: AppKit and SwiftUI that need a real session. `WarbleApp` is an empty `Settings` scene with an `AppDelegate` adaptor, and `StatusItem` is the menu bar icon and its AppKit menu; `Updater` wraps Sparkle. It draws the store's state, turns AppKit events into actions and carries out the effects that need AppKit, and decides nothing else.

**If logic can be tested without a window, it goes in WarbleModel with a test, or in WarbleCore if it needs an Apple framework.** Tests are top-level `@Test func` with sentence-style names: `Tests/WarbleModelTests` (run on Linux) and `Tests/WarbleCoreTests` (macOS). The app target has no tests.

A test earns its place by catching a bug a listener would see:
- Assert behaviour and edge cases, never a constant, a default, an enum list or a design table read back from the code. A test that changes with every intended tweak catches nothing.
- For layout, assert invariants (on screen, no overlap, mirrored, a margin from the edge) instead of exact numbers built from private insets.
- Put the cases of one rule in one `@Test(arguments:)` table, not one `@Test` per case.
- A test must be able to fail: no `||` that hides the check, no silent `return` when an OS feature is missing (use `.enabled(if:)` or an `.enabled { … }` probe), and no comparison that ignores the property in the test's name.
- Test a piece of logic in one place. If two types need the same test, the logic belongs in one shared type.
- Unit tests stay the main suite. `make e2e` covers only what they can't: that the real app, a real player and the adapter work together.

Concurrency: UI and model types are `@MainActor`. Heavy work runs in `Task.detached`.

The store, in short: `AppState` holds what the app decides, `AppAction` is everything that can happen to it, and `reduce(_:_:now:)` is a pure function from a state and an action to the next state and a list of `AppEffect`s. `Store` runs it synchronously on the main actor for each `dispatch`, so nothing sits between a hover or a click and the panel, and arms one timer for the earliest deadline, or none when nothing is due. Effects are data, carried out by `EffectRunner` through the ports in `App/Ports.swift` or by `PlatformEffects` where they need AppKit. The rest is in [the store](docs/architecture/store.md).

### Feature notes

Agents load only this file, so read a feature's note before you change that feature. Each holds the feature's detail: what it decides, which types do it, and the edge cases behind it. Code has no comments, so a note's Decisions section is where the reason for a non-obvious line lives. When you change a feature, update its note in the same PR. To add a feature, see CONTRIBUTING.md › Adding a feature.

| Note | Read it before |
| --- | --- |
| [The store](docs/architecture/store.md) | changing `AppState`, `AppAction`, `reduce`, effects, ports or the timer |
| [Now playing](docs/architecture/now-playing.md) | touching the adapter, `ScriptSource`, `SourcePriority` or how a report becomes a `PlaybackState` |
| [Settings](docs/architecture/settings.md) | adding or changing a setting, the Settings window or Open at login |
| [Design](docs/architecture/design.md) | changing how anything looks, or adding a colour, font or control |
| [The notch](docs/architecture/notch.md) | changing the panel, its states and cards, hover, displays, toasts, scrolling or the keys it takes |
| [Accessibility](docs/architecture/accessibility.md) | adding or changing any control or label |
| [Idle](docs/architecture/idle.md) | changing when the notch goes back to Idle, which draws an empty notch or nothing |
| [Motion](docs/architecture/motion.md) | changing how the notch moves between states |
| [Website](docs/architecture/website.md) | changing `site/` or the user guide |
| [Performance](docs/architecture/performance.md) | changing anything on the hover, expand or play/pause path, or adding a timer |
| [Tooling](docs/architecture/tooling.md) | changing the build, `scripts/`, CI workflows, `Config/` or test infrastructure |
## Rules enforced by `make lint`

- Use `NSView(hosting:)`, never `NSHostingView(rootView:)`/`NSHostingController`; a plain hosting view crashes when content changes under a visible window. `Design/HostingView.swift`, which defines the helper, is exempt.
- Don't use `onTapGesture(count: 2)` next to a single tap; every single click waits out the double-click interval. Use one `onTapGesture` and read `NSApp.currentEvent?.clickCount`.
- WarbleModel and its tests import only Foundation, Synchronization and Testing, plus CoreGraphics inside `#if canImport(CoreGraphics)`.
- No comments in code, scripts, workflows, config or the site; the why goes in the feature's note. `scripts/comments.py --check` fails a file over its count in `scripts/comments-baseline.txt`, which only goes down. Tool directives (shebangs, `# shellcheck`, `# macOS:`, `x-release-please`) are exempt. Use the `delete-comment` skill.
- Put a `# macOS: <reason>` comment above each macOS `runs-on` in `.github/workflows/`, saying why the job can't run on Linux, since macOS jobs queue.
- Don't use `NSFont.monospacedSystemFont`; on macOS 27 it crashes text drawing once the font has been released and is made again (shot#1639).

- When `actionlint` is installed, it checks the workflow files; the `linux` CI job always installs it.

## CI

The repository is public, so GitHub's runners are free, but the free plan runs only 5 macOS jobs at once, so macOS runs can queue (`.github/workflows/ci.yml`):
- Every PR runs two required checks. `linux` is `scripts/lint.sh` and WarbleModel's tests, which keeps WarbleModel portable. `macos` waits for the macOS jobs `checks`, `adapter`, `adapter-macos-15` and, when it runs, `other-macs`, and fails if any of them does. They are all skipped, which counts as a pass, when the PR changes only `site/`, `docs/` or top-level Markdown files. `checks` builds the app, checks the strings catalog, compiles for Intel, and runs every test except `PerfTests`, which it runs only on the release PR and on PRs labelled `performance` (adding the label alone doesn't start a run); its job summary then has a table of every budget's timing. The tests run through `scripts/ci-test.sh`, which samples the test process when no test has started or ended for five minutes, prints crash reports when the run fails, and keeps the `.xcresult` as an artifact to open in Xcode. On the release PR, `checks` also builds the release configuration, as `make dist` does. On push to `main`, `warm-cache.yml` only builds, to save the Linux build cache PRs restore.
- On the release PR, and on PRs labelled `all-macs` (adding the label alone doesn't start a run), `other-macs` runs `make e2e` with the `adapter` job's `WarbleDev.app` on macOS 15, macOS 27 and Intel, and `macos` waits for it too. The Intel run doesn't block.
- `adapter` builds both apps, runs the adapter's own test in each, and launches `WarbleDev.app` while `docs/demo` plays a song (`scripts/smoke.sh`), so a song Warble can't read, a bad entitlement, a missing resource or a Sparkle misconfiguration fails a PR rather than the release. `adapter-macos-15` runs those builds' adapter test on macOS 15, the oldest Warble supports.
- `voiceover.yml`, also optional, uses the open card with real VoiceOver and fails if a control is silent or doesn't respond. It runs every Monday on `main`, on PRs labelled `accessibility`, and on any branch with `gh workflow run voiceover.yml --ref <branch>`. Use it for any change to the card's controls or labels ([Accessibility](docs/architecture/accessibility.md#testing-with-voiceover)).
- `permissions.yml`, also optional, installs the released app on macOS 26 and 27, turns Open at login on and off in Settings, and presses Allow in macOS's own prompt for controlling Music. It runs every Monday, on PRs that change it or its script, and with `gh workflow run permissions.yml`. It tests the release, not the PR's code.
- release-please opens its release PR as the repository's GitHub App (`release.yml`), so its runs start without approval. The repository has auto-merge turned on only for `dependabot-automerge.yml`, which enables it on Dependabot's patch and minor PRs (not major bumps, Sparkle or the adapter submodule) so they merge once `linux` and `macos` pass. This is Lorcan's standing approval for those merges, so re-running their failed checks is fine even though a pass merges them. Every other merge needs Lorcan's yes. An admin merges the release PR by hand once its checks pass.
- `release.yml` runs `make test` on the tagged commit before it signs anything, because a `docs:`, `test:` or `ci:` commit merged after the release PR's checks can change what's released. Once the app is built, the `use-app` job runs `make e2e` on the finished `Warble.app`, with no secrets, and nothing is published unless it passes. The same job then updates the previous release to the new one with `scripts/update-check.sh`.
- After each release, and every Monday, `live-check.yml` installs the app with the live install command, checks that the update file points at a signed update for that version, and runs `make e2e` on the installed app. `scripts/live-check.sh` runs the same checks in a temporary folder on your own Mac, without opening the app. A failure doesn't take the release down: fix it with a new release, or the site if its install script is wrong.
- release-please updates the release PR only for commits that change the changelog, so after a `test:`, `ci:` or `docs:` fix to a failed gate, run `gh pr update-branch <release PR>` to gate it again.
- Every release PR update runs the perf budgets, and every release builds and tests again, so let the release PR collect several merges rather than releasing after each one.
- Run `make lint` and `make test` before every push, plus `make test-linux` when you change WarbleModel, and push once per PR where you can, so CI is a check rather than a debugger.

## Conventions

- UI strings go through `Resources/Localizable.xcstrings` (CONTRIBUTING.md › Strings and translations). Pass literals to localizing APIs: SwiftUI views, or `String(localized:)` for AppKit titles and `String` properties. WarbleModel can't (no `String(localized:)` on Linux), so its labels live in WarbleCore. Logs and text that scripts read stay English. After adding strings, run `make strings` and commit the catalog; `make lint` and CI fail while it's stale.
- PR titles use Conventional Commits (`feat(notch): …`, `fix(player): …`). PRs are squash-merged and release-please generates versions and `CHANGELOG.md`, so never edit the version or tags by hand.
- Website changes use the `site:` type, with no scope (`site: rework the guide home`). release-please ignores it, so it makes no changelog entry or app version. `exclude-paths` already skips commits that touch only `site/`, but a PR that also touches app files counts unless it's `site:`. If a change also alters the app's behaviour, split it so the app part has its own `fix:` or `feat:` PR.
- Every PR links an issue or sub-issue: put `Closes #N` (or `Part of #N` when it doesn't finish the issue) in the PR body. Create the issue before starting any work, as a sub-issue when the work belongs to an umbrella issue.
- Any substantial change or new feature keeps docs in line in the same PR: the user guide in `site/src/guide/`, `README.md` and the landing page `site/src/pages/index.astro`. `CHANGELOG.md` is generated, so don't edit it.
- Only `make dist` builds `Warble.app` with the Sparkle feed. Every other build, Xcode's included, is `WarbleDev.app` (bundle ID `com.lorcanwashere.Warble.dev`, executable `WarbleDev`, no feed), so dev builds never self-update or replace the installed release. `Config/Warble.xcconfig` switches them on `WARBLE_DISTRIBUTION`, which only `make dist` sets.
- For recordings that need a real player, `docs/demo/` is a made-up one with invented tracks and generated art (`docs/demo/README.md`). It's a separate package, outside every Make target; CI uses it only in the `adapter` check.
