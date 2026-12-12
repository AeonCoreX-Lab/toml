# Changelog

All notable changes to toml are documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
versioning follows [Semantic Versioning](https://semver.org/) — see
[RELEASING.md](RELEASING.md) for how a release is cut. This package
versions independently of every other AeonCoreX-Lab package.

**How this file is used:** entries go under `[Unreleased]` *as the work
happens* — in the same commit or PR as the change. When
`scripts/cut-release.sh` runs at release time, it moves
`[Unreleased]`'s content under the new version heading automatically
and generates the GitHub release body from it. An empty `[Unreleased]`
at release time fails the release preflight, so keep it current.

## [Unreleased]

## [0.1.1] - 2026-12-12

### Added

- New helpers in 0.1.1: `toml_keys_or_empty` and companions (see API docs),
  verified with the current XPhage 0.1.1 compiler.
- CI and release workflows now use the official
  `xphage-lang/setup-xphage@v1` GitHub Action.
- This release is published to Spore with an Ed25519 signature
  (signed publish); consumers verify it before download.


## [0.1.0] - 2026-12-11

The first release of `toml`, an official AeonCoreX-Lab
package for the [XPhage](https://github.com/xphage-lang/XPhage)
programming language. The standard library has no TOML
module, so this package provides the full surface under the
`toml_` prefix: parse, inspect, merge, and serialize.

### Added

- `toml_parse` returning `Result<TomlValue, TomlError>` with 1-based line numbers: key/value pairs, bare/quoted/dotted keys, `[table]` and `[[array-of-tables]]` headers (including per-element sub-tables), basic/literal/multiline strings with escapes, decimal/hex/octal/binary integers with underscores, floats with exponent/`inf`/`nan`, booleans, nested arrays with comments and trailing commas, inline tables, and RFC 3339-shaped datetimes kept as text. Duplicate keys, redefined tables, and conflicts are errors.
- `toml_stringify` / `toml_value_str`: deterministic output with sorted keys, table and array-of-tables sections, inline tables inside array elements, and correct string/float rendering; parse-stringify-parse round-trips.
- Accessors and configuration reads: `toml_get`, `toml_at`, `toml_keys`, `toml_has`, dotted `toml_get_path`, and typed `toml_get_path_*_or` fallback getters.
- Pure builders (`toml_set`, `toml_remove`, `toml_push`), deep `toml_merge` for defaults-under-overrides layering, and deep `toml_equal` (int and float are distinct kinds).
- Text conveniences: `toml_is_valid`, `toml_parse_error`, `toml_parse_or`, `toml_canonicalize`.
- Modular logic-layer layout (`src/model.xh`, `src/parser.xh`, `src/render.xh`, `src/lib.xh`), a beginner single-file example (`examples/basic.xp`), and a split logic/execution example (`examples/split/logic.xh` + `main.xp0`).
- Value-checked test suite (78 checks) verified on the transpiler, XIL, and LLVM backends; CI on Linux x86_64/ARM64 and macOS arm64 with the latest official XPhage release.

### Known gaps

- Datetimes are validated for shape and kept as source text; there is no calendar arithmetic or timezone conversion.
- Comments and original formatting/key order are not preserved: output is canonical with sorted keys.
- Float rendering uses the language's 6-significant-digit formatting, so very precise floats may not round-trip digit-for-digit (values round-trip through the printed form).
- This is a practical TOML subset, not a claim of full TOML 1.1 conformance; the README lists exactly what is supported.
