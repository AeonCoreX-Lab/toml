# toml

TOML parsing and serialization for
[XPhage](https://github.com/xphage-lang/XPhage) — an official
**AeonCoreX-Lab** package. The standard library has no TOML module, so
this package provides the whole surface under the `toml_` prefix
(private helpers: `tomlx_`).

```xphage
~link "toml"

pulse main() {
    atom doc = toml_parse_or(
        "title = \"demo\"\n\n[server]\nhost = \"localhost\"\nport = 8080\n",
        toml_table_empty())
    atom host = toml_get_path_str_or(doc, "server.host", "127.0.0.1")
    atom port = toml_get_path_int_or(doc, "server.port", 80)
    beam f"{host}:{port}"
}
```

## Install

In an XPhage project managed by [XPM](https://github.com/xphage-lang/XPM):

```sh
xpm add toml
```

then `~link "toml"` in your source and `xpm run`. Requires XPhage
≥ 0.1.0. There are no dependencies beyond the standard library.

## What you get

**Parse** — `toml_parse(text) -> Result<TomlValue, TomlError>`, with
1-based line numbers on every error. Invalid input is always `Err`,
never a panic and never a partial document.

**Read configuration** — dotted paths with typed fallbacks, the pattern
config code actually wants:

```xphage
toml_get_path_str_or(doc, "server.host", "127.0.0.1")
toml_get_path_int_or(doc, "server.port", 8080)
toml_get_path_float_or(doc, "limits.ratio", 1.0)
toml_get_path_bool_or(doc, "server.tls.enabled", false)
toml_get_path(doc, "items.1.name")   // Option<TomlValue>
toml_has_path(doc, "server.tls")
```

**Layer and write**:

```xphage
atom effective = toml_merge(defaults, user_overrides)  // deep, pure
beam toml_stringify(effective)                          // canonical TOML
```

**Build values** — constructors (`toml_string`, `toml_int`,
`toml_float`, `toml_bool`, `toml_datetime`, `toml_array_empty`,
`toml_table_empty`), pure `toml_set` / `toml_remove` / `toml_push`,
accessors (`toml_get`, `toml_at`, `toml_keys`, `toml_len`, `toml_kind`,
`toml_as_*`), deep `toml_equal`, and text conveniences
(`toml_is_valid`, `toml_parse_error`, `toml_parse_or`,
`toml_canonicalize`).

Full signatures and semantics: [docs/api.md](docs/api.md). A guided
tour: [docs/getting-started.md](docs/getting-started.md).

## Supported TOML subset

- Key/value pairs; bare, `"quoted"`, `'literal'`, and dotted keys
  (`a.b.c = 1` creates intermediate tables).
- `[table]` headers, including defining an implicit parent later
  (`[a.b]` then `[a]`), and `[[array-of-tables]]` headers, including
  per-element sub-tables (`[[fruit]]` … `[fruit.physical]` … `[[fruit]]`
  … `[fruit.physical]` again).
- Strings: basic with escapes (`\n \t \" \\ \b \f \r \e \xXX \uXXXX
  \UXXXXXXXX`), literal, multiline basic (first-newline trim,
  line-ending backslash), and multiline literal.
- Integers: decimal, hex (`0x`), octal (`0o`), binary (`0b`),
  underscores between digits, signs on decimal. Leading zeros and
  out-of-`int`-range values are errors.
- Floats: fraction and/or exponent, underscores, `inf`, `-inf`, `nan`.
- Booleans.
- Arrays: nested, multiline, comments inside, trailing comma.
- Inline tables, nested, with dotted keys inside.
- Datetimes: RFC 3339-shaped offset/local date-times, local dates, and
  local times (`1979-05-27T07:32:00Z`, `1979-05-27`, `07:32:00`,
  space separator allowed), kept as source text in a dedicated
  `Datetime` variant. Shape and field ranges are validated.
- Comments everywhere TOML allows them.
- Duplicate keys, redefined tables, a header over a dotted-key table,
  `[[...]]` over a static array, and other conflicts are errors, as in
  TOML itself.

Serialization is deterministic: keys sorted byte-wise at every level,
plain entries first, then `[sub-table]` sections, then
`[[array-of-tables]]` sections; tables inside an array element render
as inline tables (equivalent TOML). Parse → stringify → parse preserves
the value.

## Semantics

- **Pure / value semantics.** Inputs are never modified; set, remove,
  and merge return new values.
- **Failure is `Option`/`Result`** with a line number, never a panic
  and never a silent default. The only defaulting pulses are the
  explicit `_or` forms.
- **Int and float are distinct kinds** (`1` ≠ `1.0`), matching TOML.
  The one coercion: `toml_as_float` widens an int to float.
- **Key order is not preserved** — parsing discards it, output sorts.
- **No closures** are used or needed.

## Modular architecture

This package is also a worked example of XPhage's modular architecture.
The library is logic layer only — `.xh` modules with no entry point, no
I/O, and no globals:

```
src/
  model.xh    TomlValue / TomlError, constructors, accessors,
              dotted paths, equality, merge
  parser.xh   text -> TomlValue, with line-numbered errors
  render.xh   TomlValue -> deterministic TOML text
  lib.xh      package entry ([lib] in xpm.toml): text conveniences
              and the package documentation
```

XPM merges a package's `src/*.xh` in sorted order with the `[lib]` entry
last, so each module may use the ones before it (`parser.xh` and
`render.xh` build on `model.xh`; `lib.xh` on all three). Consumers just
write `~link "toml"`; XPM passes the files to the compiler for them.

The examples show the two ways a *consumer* can be structured:

- [`examples/basic.xp`](examples/basic.xp) — the beginner on-ramp: one
  `.xp` file with everything in one place. In a real project this is
  `src/main.xp`.
- [`examples/split/`](examples/split/) — the split form as a project
  grows: [`logic.xh`](examples/split/logic.xh) holds the configuration
  rules as pure pulses (defaults, layering, bind address — testable
  without running the program), and
  [`main.xp0`](examples/split/main.xp0) is the execution layer — entry
  point and output only. There is no `.xui` UI layer in this example;
  Fusion UI is on the XPhage roadmap and will fill that seat.

Same library, same pulses either way — the layers are about where
*your* code lives, not about different APIs.

## Honest limits

- This is a practical, tested TOML subset (above), **not** a claim of
  full TOML 1.1 conformance. If you hit a construct it rejects that
  TOML allows, that is a bug worth reporting — but the subset boundary
  is stated here rather than implied away.
- Datetimes keep their source text; there is no calendar arithmetic,
  comparison, or timezone conversion.
- Comments, formatting, and original key order are not preserved;
  output is canonical.
- Float rendering uses the language's 6-significant-digit formatting,
  so a very precise float may not round-trip digit-for-digit (it
  round-trips through the printed form).
- Value nesting deeper than 128 levels is a parse error, not a stack
  overflow.

## Tests

Value-checked suite (78 checks) plus both examples:

```sh
bash tests/run_tests.sh              # transpiler backend
BACKEND=xil bash tests/run_tests.sh
BACKEND=llvm bash tests/run_tests.sh # needs an LLVM-enabled compiler
```

The script discovers the compiler via `$XPHAGE`, `$XPHAGE_HOME`, or
`PATH`, and compiles in XPM's merge order (stdlib modules, then this
package's `src/*.xh` with `lib.xh` last, then the entry point) — exactly
what a consumer build through XPM compiles. All three backends pass.
CI runs the same script on Linux x86_64/ARM64 and macOS arm64 with the
latest official XPhage release.

## Versioning and releases

This package versions independently of other AeonCoreX-Lab packages.
See [CHANGELOG.md](CHANGELOG.md) and [RELEASING.md](RELEASING.md).

## License

AGPL-3.0 — see [LICENSE](LICENSE).

Version 0.1.1 adds `toml_keys_or_empty` (see `docs/`), requires XPhage 0.1.1, is signed on Spore (Ed25519), and its CI uses the official `xphage-lang/setup-xphage@v1` action.
