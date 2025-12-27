#!/usr/bin/env bash
set -euo pipefail

# Structural Repair Quality Analyzer runner
# Usage examples:
#   ./run_repair_analyzer.sh                   # auto-detect CSVs or generate demo
#   ./run_repair_analyzer.sh --generate-demo   # force demo data
#   ./run_repair_analyzer.sh \
#       --original path/to/original.csv --damaged path/to/damaged.csv --repaired path/to/repaired.csv \
#       --fs 1000 --max-modes 5 --output-prefix my_report --structure-id MY_ID
#   ./run_repair_analyzer.sh --install-deps    # install Python deps via pip (in current env)

PYTHON_BIN=${PYTHON_BIN:-python3}
OUTPUT_PREFIX="repair_analysis_report"
OUTPUT_DIR="output"
FS=1000
MAX_MODES=5
STRUCTURE_ID="Test_Structure_001"
MIN_FREQ=1
MAX_FREQ=450
SENSORS=4
SEED=""
SAVE_DEMO_CSVS=false
GENERATE_DEMO=false
INSTALL_DEPS=false
ORIG=""
DMG=""
REP=""

print_help() {
  cat <<EOF
Structural Repair Quality Analyzer runner

Options:
  --original FILE        Path to original.csv
  --damaged FILE         Path to damaged.csv
  --repaired FILE        Path to repaired.csv
  --fs HZ                Sampling rate (default: 1000)
  --max-modes N          Maximum modes to extract (default: 5)
  --min-freq HZ          Min frequency for peak detection (default: 1)
  --max-freq HZ          Max frequency for peak detection (default: 450)
  --output-prefix NAME   Output file prefix (default: repair_analysis_report)
  --output-dir DIR       Output directory (default: output)
  --structure-id ID      Structure identifier (default: Test_Structure_001)
  --generate-demo        Use synthetic demo data (ignore CSVs)
  --sensors N            Number of sensors for demo data (default: 4)
  --seed N               Random seed for demo data
  --save-demo-csvs       Save generated demo CSVs into output dir
  --install-deps         Run 'pip install -r requirements.txt' before execution
  -h, --help             Show this help and exit

Environment:
  PYTHON_BIN             Python executable to use (default: python3)
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --original) ORIG=${2:-}; shift 2 ;;
    --damaged) DMG=${2:-}; shift 2 ;;
    --repaired) REP=${2:-}; shift 2 ;;
    --fs) FS=${2:-1000}; shift 2 ;;
    --max-modes) MAX_MODES=${2:-5}; shift 2 ;;
    --min-freq) MIN_FREQ=${2:-1}; shift 2 ;;
    --max-freq) MAX_FREQ=${2:-450}; shift 2 ;;
    --output-prefix) OUTPUT_PREFIX=${2:-repair_analysis_report}; shift 2 ;;
    --output-dir) OUTPUT_DIR=${2:-output}; shift 2 ;;
    --structure-id) STRUCTURE_ID=${2:-Test_Structure_001}; shift 2 ;;
    --generate-demo) GENERATE_DEMO=true; shift ;;
    --sensors) SENSORS=${2:-4}; shift 2 ;;
    --seed) SEED=${2:-}; shift 2 ;;
    --save-demo-csvs) SAVE_DEMO_CSVS=true; shift ;;
    --install-deps) INSTALL_DEPS=true; shift ;;
    -h|--help) print_help; exit 0 ;;
    *) echo "Unknown option: $1" >&2; print_help; exit 1 ;;
  esac
done

# Check Python
if ! command -v "$PYTHON_BIN" >/dev/null 2>&1; then
  echo "ERROR: Python not found: $PYTHON_BIN" >&2
  exit 1
fi

# Optional dependency installation
if [[ "$INSTALL_DEPS" == true ]]; then
  if [[ -f requirements.txt ]]; then
    echo "[info] Installing dependencies from requirements.txt..."
    "$PYTHON_BIN" -m pip install -r requirements.txt
  else
    echo "[warn] requirements.txt not found; skipping install" >&2
  fi
fi

# Ensure the analyzer exists
if [[ ! -f repair_analyzer.py ]]; then
  echo "ERROR: repair_analyzer.py not found in current directory" >&2
  exit 1
fi

ARGS=("--fs" "$FS" "--max-modes" "$MAX_MODES" "--min-freq" "$MIN_FREQ" "--max-freq" "$MAX_FREQ" "--output-prefix" "$OUTPUT_PREFIX" "--output-dir" "$OUTPUT_DIR" "--structure-id" "$STRUCTURE_ID")

# Determine mode: explicit CSVs -> use them; else if files exist in cwd -> use them; else demo
if [[ "$GENERATE_DEMO" == true ]]; then
  ARGS=("--generate-demo" "${ARGS[@]}")
else
  if [[ -n "$ORIG" && -n "$DMG" && -n "$REP" ]]; then
    ARGS=("--original" "$ORIG" "--damaged" "$DMG" "--repaired" "$REP" "${ARGS[@]}")
  elif [[ -f original.csv && -f damaged.csv && -f repaired.csv ]]; then
    ARGS=("--original" "original.csv" "--damaged" "damaged.csv" "--repaired" "repaired.csv" "${ARGS[@]}")
  else
    echo "[info] CSVs not found; falling back to demo generation"
    ARGS=("--generate-demo" "${ARGS[@]}")
  fi
fi

set -x
"$PYTHON_BIN" repair_analyzer.py "${ARGS[@]}"
EXIT_CODE=$?
set +x

if [[ $EXIT_CODE -eq 0 ]]; then
  echo "[✓] Done. Outputs (dir: $OUTPUT_DIR, prefix: $OUTPUT_PREFIX):"
  echo "    - $OUTPUT_DIR/$OUTPUT_PREFIX.png"
  echo "    - $OUTPUT_DIR/$OUTPUT_PREFIX.pdf"
  echo "    - $OUTPUT_DIR/$OUTPUT_PREFIX.json"
  echo "    - $OUTPUT_DIR/${OUTPUT_PREFIX}_summary.txt"
else
  echo "[x] Analyzer returned non-zero exit code: $EXIT_CODE" >&2
fi

exit $EXIT_CODE
