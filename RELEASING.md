# Releasing toml

toml is an official AeonCoreX-Lab package and versions
**independently**: this repository's tags, `VERSION`, and
`CHANGELOG.md` are this package's alone. It uses the same
changelog-first release flow as XPM and the main XPhage repo.
The release body is never hand-written at release time: it is
`CHANGELOG.md`'s `[Unreleased]` section, extracted by
`scripts/cut-release.sh`.

## Before tagging

1. Make sure `CHANGELOG.md`'s `[Unreleased]` section describes
   everything in this release (entries are added there *as the
   work happens*). An empty `[Unreleased]` fails the release
   preflight — nothing is published.
2. Make sure the version agrees in all three places:
   - `VERSION` (the single source the preflight checks first)
   - `version` in `xpm.toml` `[package]`
   - the tag you are about to push (`v<version>`)
3. CI must be green on `main`, and `bash tests/run_tests.sh`
   green locally.

Preview the exact release notes locally at any time:

```sh
bash scripts/cut-release.sh notes v0.1.0
```

## Cutting a release

```sh
git tag v0.1.0
git push origin v0.1.0
```

That is all. `.github/workflows/release.yml` then:

1. **Preflight** — checks the tag against `VERSION` and
   `xpm.toml`, extracts the `[Unreleased]` notes, and fails in
   seconds if anything disagrees, before any other job runs.
2. **Test** — fetches the **latest official XPhage release**
   (downloaded from `xphage-lang/XPhage`, verified against its
   `SHA256SUMS` by `the official xphage-lang/setup-xphage@v1 action`, fail-loud with no
   from-source fallback) and runs `tests/run_tests.sh`: the
   value-checked suite plus both examples.
3. **Package** — builds `toml-<version>.tar.gz`, the complete
   source tree (`src/`, `examples/`, `docs/`, `tests/`,
   `scripts/`, `xpm.toml`, README, CHANGELOG, LICENSE,
   `BUILD-INFO`). This is a pure-source library package, so
   there is one platform-independent archive, not per-platform
   binaries.
4. **GitHub Release** — writes `SHA256SUMS` and publishes the
   release titled `toml v<version>` with install instructions
   and the changelog notes.
5. **Update CHANGELOG.md** — runs `scripts/cut-release.sh bump`,
   moving `[Unreleased]` under a dated `## [<version>]` heading
   and leaving `[Unreleased]` empty, then commits that back to
   the default branch as `github-actions[bot]`. If the branch
   has moved past the tag, this push is rejected and fails
   loudly rather than guessing — bump `CHANGELOG.md` by hand
   then.

Any job failing means no release is published.

Publishing to the Spore registry is a separate, manual step
after the GitHub release: `xpm publish` generates the registry
entry for a pull request against the Spore index, where a
maintainer reviews and merges it (no auto-merge).

## Retrying a release

If a run fails after the tag exists, either re-run the failed
jobs on the run page, or dispatch the Release workflow
manually with the existing tag as input. The release job then
refreshes assets and notes in place instead of failing on
"release already exists".
