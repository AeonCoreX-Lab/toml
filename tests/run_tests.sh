#!/bin/bash
# Compile and run the toml package tests and examples with a
# local XPhage compiler.
#
#   bash tests/run_tests.sh            # transpiler backend
#   BACKEND=xil bash tests/run_tests.sh
#   BACKEND=llvm bash tests/run_tests.sh   # needs an LLVM-enabled compiler
#
# Compiler discovery: $XPHAGE (binary), else
# $XPHAGE_HOME/bin/xphage (release layout), else
# $XPHAGE_HOME/build/xphage (source-tree layout), else
# `xphage` on PATH. XPHAGE_HOME must point at a tree with
# library/ and xprt/ (a release archive or compiler source
# tree); it defaults to a sibling compiler checkout used by
# the maintainers, override it anywhere else.
#
# Files are passed explicitly in XPM's merge order -- stdlib
# modules first (the compiler's multi-file path does not
# resolve ~link "toml" itself; XPM bridges that the same
# way), then this package's src/*.xh sorted with lib.xh
# last, then the entry point. That is exactly what a
# consumer build through XPM compiles.
set -eu
cd "$(dirname "$0")/.."
ROOT=$PWD

XPHAGE_HOME=${XPHAGE_HOME:-$HOME/workspace/xphage_analysis/X-Phage}
if [ -n "${XPHAGE:-}" ]; then
    BIN=$XPHAGE
elif [ -x "$XPHAGE_HOME/bin/xphage" ]; then
    BIN=$XPHAGE_HOME/bin/xphage
elif [ -x "$XPHAGE_HOME/build/xphage" ]; then
    BIN=$XPHAGE_HOME/build/xphage
else
    BIN=$(command -v xphage || true)
fi
if [ -z "$BIN" ] || [ ! -x "$BIN" ]; then
    echo "run_tests: no xphage compiler found (set XPHAGE or XPHAGE_HOME)" >&2
    exit 1
fi
export XPHAGE_HOME
echo "run_tests: compiler $BIN (XPHAGE_HOME=$XPHAGE_HOME)"

LIB=$XPHAGE_HOME/library
STDLIB="$LIB/core/core.xh $LIB/string/string.xh $LIB/collections/collections.xh"
PKG="$ROOT/src/model.xh $ROOT/src/parser.xh $ROOT/src/render.xh $ROOT/src/lib.xh"

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
# The compiler's link step looks for xprt/ relative to the
# working directory; stage a link like XPM does.
ln -s "$XPHAGE_HOME/xprt" "$WORK/xprt"
cd "$WORK"

run_case() {
    name=$1
    shift
    echo "== $name"
    # Build a binary and run it directly: the compiler's
    # compile+run mode does not propagate the program's exit
    # code, and a failing test must fail this script.
    # shellcheck disable=SC2086
    "$BIN" --backend=${BACKEND:-transpiler} build -o prog $STDLIB $PKG "$@"
    ./prog
}

run_case "tests" "$ROOT/tests/test_main.xp"
run_case "example: basic (.xp)" "$ROOT/examples/basic.xp"
run_case "example: split (.xh + .xp0)" \
    "$ROOT/examples/split/logic.xh" "$ROOT/examples/split/main.xp0"
echo "run_tests: all green"
