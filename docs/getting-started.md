# Getting Started with toml

`toml` parses and serializes TOML in XPhage. There is no TOML module in
the standard library, so this package is the whole surface: `toml_parse`,
typed configuration reads, merging, and `toml_stringify`.

## Install

```sh
xpm add toml
```

Requires XPhage ≥ 0.1.0. No dependencies beyond the standard library.

## Parse and read configuration

```xphage
~link "toml"

pulse main() {
    atom text = "title = \"demo\"\n\n[server]\nhost = \"localhost\"\nport = 8080\n"
    atom doc = toml_parse_or(text, toml_table_empty())

    atom host = toml_get_path_str_or(doc, "server.host", "127.0.0.1")
    atom port = toml_get_path_int_or(doc, "server.port", 80)
    beam f"{host}:{port}"
}
```

Dotted paths walk tables by key and arrays by numeric segment
(`items.1.name`). The `_or` getters return your fallback when the path
is missing **or** the value has the wrong kind — exactly what
configuration code wants, and the fallback is explicit at the call site.

When invalid input should be an error you handle, probe the `Result`:

```xphage
atom r = toml_parse(text)
probe r {
    diverge Result.Ok(doc) -> { beam toml_stringify(doc) }
    diverge Result.Err(e) -> { beam f"bad TOML at line {e.line}: {e.message}" }
}
```

`toml_parse_error(text)` gives the same as one string;
`toml_is_valid(text)` as a bool.

## What parses

Tables, arrays of tables, dotted and quoted keys, inline tables,
nested arrays, all four string forms, hex/octal/binary integers,
floats with `inf`/`nan`, booleans, comments, and datetimes:

```toml
title = "demo"
created = 1979-05-27T07:32:00Z
ports = [8000, 8001]
point = { x = 1, y = 2 }

[server.tls]
enabled = true

[[items]]
name = "first"

[[items]]
name = "second"
```

Duplicate keys, redefined tables, and type conflicts are parse errors
with line numbers, as in TOML itself. The README lists the supported
subset in full, including the honest limits (datetimes keep their
source text; no calendar math).

## Layer defaults under overrides

```xphage
atom defaults = toml_parse_or("[server]\nhost = \"127.0.0.1\"\nport = 8080\n", toml_table_empty())
atom user = toml_parse_or("[server]\nport = 9090\n", toml_table_empty())
atom effective = toml_merge(defaults, user)
// host from defaults, port from user; neither input is modified
beam toml_stringify(effective)
```

`toml_merge` recurses into tables present on both sides; every other
value from the right replaces. `toml_stringify` emits canonical TOML:
sorted keys, `[table]` and `[[array-of-tables]]` sections, so its
output re-parses to an equal value.

## Build values in code

```xphage
atom doc = toml_table_empty()
atom step = toml_set(doc, "name", toml_string("demo"))
probe step {
    diverge Option.Some(next) -> { beam toml_stringify(next) }
    diverge Option.None -> { beam "not a table" }
}
```

Builders are pure: `toml_set`, `toml_remove`, and `toml_push` return
new values and leave their inputs unchanged.

## Structuring your program

Start with one `.xp` file (see `examples/basic.xp` in the repository).
As the program grows, split it: configuration rules as pure pulses in
`.xh` logic modules, the entry point in a `.xp0` execution layer (see
`examples/split/`). The library itself is built the same way —
`src/model.xh`, `src/parser.xh`, `src/render.xh`, `src/lib.xh` — and
the API is identical either way.

## Next

- [API Reference](api.md) — every pulse, with exact semantics.
