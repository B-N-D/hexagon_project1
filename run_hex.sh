#!/usr/bin/env bash
set -euo pipefail

# HEXAGON super-short runner
# Minimal commands:
#   ./run_hex.sh demo [prefix] [seed]
#   ./run_hex.sh csv  [prefix] [dir]
#   ./run_hex.sh files [prefix] <original.csv> <damaged.csv> <repaired.csv>
#
# Environment overrides:
#   HEX_FS=1000        # sampling rate
#   HEX_MINF=5         # min freq
#   HEX_MAXF=400       # max freq
#   HEX_OUT=output     # output dir
#   HEX_SAVE_DEMO=1    # save demo CSVs in output when using demo
#   HEX_CLEAN=1        # clean old outputs for same prefix before run

HEX_FS=${HEX_FS:-1000}
HEX_MINF=${HEX_MINF:-5}
HEX_MAXF=${HEX_MAXF:-400}
HEX_OUT=${HEX_OUT:-output}
HEX_SAVE_DEMO=${HEX_SAVE_DEMO:-1}
HEX_CLEAN=${HEX_CLEAN:-1}

usage() {
  cat <<EOF
Usage:
  ./run_hex.sh demo [prefix] [seed] [--no-clean]
  ./run_hex.sh csv  [prefix] [dir] [--no-clean]
  ./run_hex.sh files [prefix] <original.csv> <damaged.csv> <repaired.csv> [--no-clean]

Defaults:
  FS=$HEX_FS, MINF=$HEX_MINF, MAXF=$HEX_MAXF, OUT=$HEX_OUT
Examples:
  ./run_hex.sh demo my_report 42
  ./run_hex.sh csv my_report .
  ./run_hex.sh files my_report data/orig.csv data/dmg.csv data/rep.csv
EOF
}

mode=${1:-}
[[ -z "$mode" ]] && usage && exit 1
shift || true

PREFIX=${1:-hexagon_report}
shift || true

# Parse optional --no-clean (disables cleaning for this run)
NO_CLEAN=0
for a in "$@"; do
  if [[ "$a" == "--no-clean" ]]; then
    NO_CLEAN=1
  fi
done

# Optionally clean old artifacts with the same prefix
clean_prefix() {
  local pref="$1"
  [[ "$HEX_CLEAN" == "1" ]] || return 0
  mkdir -p "$HEX_OUT"
  rm -f "$HEX_OUT/${pref}.png" \
        "$HEX_OUT/${pref}.pdf" \
        "$HEX_OUT/${pref}.json" \
        "$HEX_OUT/${pref}_summary.txt" \
        "$HEX_OUT/${pref}.typ" \
        "$HEX_OUT/${pref}_data.typ" \
        "$HEX_OUT/${pref}_package.pdf"
}

common_args=("--output-dir" "$HEX_OUT" "--output-prefix" "$PREFIX" "--fs" "$HEX_FS" "--min-freq" "$HEX_MINF" "--max-freq" "$HEX_MAXF")

case "$mode" in
  demo)
    SEED=${1:-}
    [[ $NO_CLEAN -eq 1 ]] || clean_prefix "$PREFIX"
    args=("--generate-demo" "${common_args[@]}")
    [[ -n "$SEED" ]] && args+=("--seed" "$SEED")
    [[ "$HEX_SAVE_DEMO" == "1" ]] && args+=("--save-demo-csvs")
    exec ./run_and_package.sh "${args[@]}"
    ;;
  csv)
    DIR=${1:-.}
    [[ $NO_CLEAN -eq 1 ]] || clean_prefix "$PREFIX"
    ORIG="$DIR/original.csv"; DMG="$DIR/damaged.csv"; REP="$DIR/repaired.csv"
    if [[ ! -f "$ORIG" || ! -f "$DMG" || ! -f "$REP" ]]; then
      echo "ERROR: expected original.csv, damaged.csv, repaired.csv in $DIR" >&2
      exit 2
    fi
    exec ./run_and_package.sh --original "$ORIG" --damaged "$DMG" --repaired "$REP" "${common_args[@]}"
    ;;
  files)
    ORIG=${1:-}
    DMG=${2:-}
    REP=${3:-}
    [[ -z "$ORIG" || -z "$DMG" || -z "$REP" ]] && usage && exit 3
    [[ $NO_CLEAN -eq 1 ]] || clean_prefix "$PREFIX"
    exec ./run_and_package.sh --original "$ORIG" --damaged "$DMG" --repaired "$REP" "${common_args[@]}"
    ;;
  *)
    usage; exit 1 ;;
  esac
