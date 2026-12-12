# toml — API Reference

All pulses use the `toml_` prefix; `tomlx_*` names are private helpers.
Shared semantics: inputs are never modified; failure is
`Option`/`Result` (parse errors carry a 1-based line number), never a
panic or silent default (the `_or` forms are the explicit exception);
key order is not preserved — output keys are sorted.

## Types (`src/model.xh`)

```xphage
enum TomlValue {
    Str(str)
    Int(int)
    Float(float)
    Bool(bool)
    Datetime(str)                  // source text, shape-validated
    Arr(Vec<TomlValue>)
    Table(Map<str, TomlValue>)
}

forge TomlError {
    line: int                      // 1-based
    message: str
}
```

A parsed document is always a `TomlValue.Table`.

## Parsing and serialization

### `toml_parse(text: str) -> Result<TomlValue, TomlError>` (`src/parser.xh`)

Parse a complete TOML document in the supported subset (see the README
for the full list): key/value pairs, bare/quoted/dotted keys, `[table]`
and `[[array-of-tables]]` headers (including per-element sub-tables and
defining implicit parents later), basic/literal/multiline strings with
escapes, decimal/hex/octal/binary integers with underscores, floats
with exponent/`inf`/`nan`, booleans, nested arrays with comments and
trailing commas, inline tables, and RFC 3339-shaped datetimes kept as
text. Duplicate keys, redefined tables, header-over-dotted-key,
`[[...]]` over a static array, leading-zero integers, and other
conflicts are `Err` with a line number. Value nesting deeper than 128
levels is an error.

### `toml_stringify(doc: ref TomlValue) -> str` (`src/render.xh`)

Serialize a document deterministically: sorted keys at every level,
plain entries first, then `[sub-table]` sections, then
`[[array-of-tables]]` sections; tables inside an array element render
as inline tables. A non-table value serializes as its bare value text
(not a complete document). Parse → stringify → parse preserves the
value; comments/formatting/key order are not preserved.

### `toml_value_str(v: ref TomlValue) -> str`

One value as TOML text (the right-hand side of `key = ...`): strings
quoted/escaped on one line, floats always with a decimal point or
exponent (`3.0`, `inf`, `nan`), arrays and tables inline. Float
rendering uses the language's 6-significant-digit formatting.

### Text conveniences (`src/lib.xh`)

```xphage
toml_is_valid(text: str) -> bool
toml_parse_error(text: str) -> Option<str>          // "line <n>: <message>"
toml_parse_or(text: str, fallback: ref TomlValue) -> TomlValue
toml_canonicalize(text: str) -> Option<str>         // parse + canonical re-emit
```

## Constructors and builders

```xphage
toml_string(s: str) -> TomlValue
toml_int(n: int) -> TomlValue
toml_float(x: float) -> TomlValue
toml_bool(b: bool) -> TomlValue
toml_datetime(text: str) -> TomlValue   // stored as-is; parser validates shape
toml_array_empty() -> TomlValue
toml_table_empty() -> TomlValue
toml_array(items: Vec<TomlValue>) -> TomlValue
toml_table(fields: Map<str, TomlValue>) -> TomlValue
toml_push(arr, item) -> Option<TomlValue>      // copy with item appended
toml_set(table, key, value) -> Option<TomlValue>  // copy with key set/overwritten
toml_remove(table, key) -> Option<TomlValue>   // copy without key
```

`toml_push`/`toml_set`/`toml_remove` return `None` when the target has
the wrong kind; removing an absent key returns an equal table. Inputs
are never modified.

## Predicates and accessors

```xphage
toml_kind(v) -> str   // "string"|"int"|"float"|"bool"|"datetime"|"array"|"table"
toml_is_string(v)  toml_is_int(v)     toml_is_float(v)  toml_is_bool(v)
toml_is_datetime(v) toml_is_array(v)  toml_is_table(v)   // -> bool

toml_as_string(v) -> Option<str>
toml_as_int(v) -> Option<int>
toml_as_float(v) -> Option<float>   // Float, or Int widened (only coercion)
toml_as_bool(v) -> Option<bool>
toml_as_datetime(v) -> Option<str>

toml_get(v, key: str) -> Option<TomlValue>   // table lookup
toml_at(v, i: int) -> Option<TomlValue>      // array index
toml_len(v) -> Option<int>                   // array/table size; None for scalars
toml_keys(v) -> Option<Vec<str>>             // sorted; None for non-tables
toml_has(v, key: str) -> bool
```

## Paths

Dotted path (`server.tls.enabled`, `items.0.name`): each segment is a
table key, or an array index when the current value is an array and the
segment is all digits. Keys containing `.` are not addressable by path
(use `toml_get`). The empty path is the root value.

```xphage
toml_get_path(v, path: str) -> Option<TomlValue>
toml_has_path(v, path: str) -> bool
toml_get_path_str_or(v, path, fallback: str) -> str
toml_get_path_int_or(v, path, fallback: int) -> int
toml_get_path_float_or(v, path, fallback: float) -> float
toml_get_path_bool_or(v, path, fallback: bool) -> bool
```

The `_or` forms return the fallback when the path does not resolve or
the value has the wrong kind (`toml_get_path_float_or` also accepts an
int, per the widening rule).

## Equality and merge

### `toml_equal(a: ref TomlValue, b: ref TomlValue) -> bool`

Deep structural equality. Int and float are different kinds (`1` ≠
`1.0`); table key order is irrelevant, array order matters; datetimes
compare as text.

### `toml_merge(a: ref TomlValue, b: ref TomlValue) -> TomlValue`

Deep merge for configuration layering: tables merge key by key
recursively, every other value from `b` replaces `a`'s. Pure; inputs
are not modified.

## New in 0.1.1

- `toml_keys_or_empty` — see the source comments in `src/lib.xh` for the exact signature and semantics. Requires XPhage 0.1.1.
