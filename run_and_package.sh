#!/usr/bin/env bash
set -euo pipefail

# Wrapper that runs the analyzer and then packages results into a Typst doc.
# It proxies most options to run_repair_analyzer.sh and then creates
# output/<prefix>.typ and (if typst is available) compiles it to PDF.
#
# Examples:
#   ./run_and_package.sh --generate-demo --seed 42 --save-demo-csvs \
#       --output-dir output --output-prefix analysis_001 --fs 1000 --min-freq 5 --max-freq 400
#
# Requires: typst (optional; if missing, .typ is created but PDF compile is skipped)

PYTHON_BIN=${PYTHON_BIN:-python3}
OUTPUT_DIR="output"
OUTPUT_PREFIX="repair_analysis_report"

# Capture all args for analyzer runner
ARGS=("$@")

# Extract --output-dir and --output-prefix from args if provided
# Defaults match run_repair_analyzer.sh
parse_arg_val() {
  local key="$1"; shift
  local default="$1"; shift
  local val="$default"
  local i=0
  local argv=("${ARGS[@]}")
  while [[ $i -lt ${#argv[@]} ]]; do
    if [[ "${argv[$i]}" == "$key" ]]; then
      if [[ $((i+1)) -lt ${#argv[@]} ]]; then
        val="${argv[$((i+1))]}"
      fi
      break
    fi
    i=$((i+1))
  done
  printf "%s" "$val"
}

OUTPUT_DIR=$(parse_arg_val --output-dir "$OUTPUT_DIR")
OUTPUT_PREFIX=$(parse_arg_val --output-prefix "$OUTPUT_PREFIX")

# Detect and strip --clean flag
CLEAN=0
ARGS_NO_CLEAN=()
for a in "${ARGS[@]}"; do
  if [[ "$a" == "--clean" ]]; then
    CLEAN=1
  else
    ARGS_NO_CLEAN+=("$a")
  fi
done

# Optional clean of prior artifacts for this prefix
if [[ $CLEAN -eq 1 ]]; then
  echo "[info] Cleaning old artifacts for prefix '$OUTPUT_PREFIX' in '$OUTPUT_DIR'"
  mkdir -p "$OUTPUT_DIR"
  rm -f "$OUTPUT_DIR/${OUTPUT_PREFIX}.png" \
        "$OUTPUT_DIR/${OUTPUT_PREFIX}.pdf" \
        "$OUTPUT_DIR/${OUTPUT_PREFIX}.json" \
        "$OUTPUT_DIR/${OUTPUT_PREFIX}_summary.txt" \
        "$OUTPUT_DIR/${OUTPUT_PREFIX}.typ" \
        "$OUTPUT_DIR/${OUTPUT_PREFIX}_data.typ" \
        "$OUTPUT_DIR/${OUTPUT_PREFIX}_package.pdf"
fi

# 1) Run analyzer through the wrapper script
if [[ ! -x ./run_repair_analyzer.sh ]]; then
  echo "ERROR: run_repair_analyzer.sh not found or not executable" >&2
  exit 1
fi
./run_repair_analyzer.sh "${ARGS_NO_CLEAN[@]}"

# 2) Prepare Typst document content
mkdir -p "$OUTPUT_DIR"
PNG="$OUTPUT_DIR/${OUTPUT_PREFIX}.png"
AN_PDF="$OUTPUT_DIR/${OUTPUT_PREFIX}.pdf"
JSON="$OUTPUT_DIR/${OUTPUT_PREFIX}.json"
SUMMARY="$OUTPUT_DIR/${OUTPUT_PREFIX}_summary.txt"
TYP="$OUTPUT_DIR/${OUTPUT_PREFIX}.typ"
DATA_TYP="$OUTPUT_DIR/${OUTPUT_PREFIX}_data.typ"
PKG_PDF="$OUTPUT_DIR/${OUTPUT_PREFIX}_package.pdf"

# 2a) Generate data section from JSON using Python (no jq dependency)
"$PYTHON_BIN" - <<PYEOF
import json, sys
from pathlib import Path
p = Path(r"$JSON")
if not p.exists():
    sys.exit(0)
report = json.loads(p.read_text())
mp = report.get('modal_parameters', {})
orig = mp.get('original_state', {})
dmg = mp.get('damaged_state', {})
rep = mp.get('repaired_state', {})
qa = report.get('quality_assessment', {})
bd = qa.get('breakdown', {})
pma = qa.get('per_mode_analysis', [])
stats = report.get('statistics', {})

fO = orig.get('natural_frequencies_hz', [])
fD = dmg.get('natural_frequencies_hz', [])
fR = rep.get('natural_frequencies_hz', [])
zO = orig.get('damping_ratios', [])
zD = dmg.get('damping_ratios', [])
zR = rep.get('damping_ratios', [])

# Build a Typst table source
lines = []
lines.append("= Results Summary")
lines.append("")
lines.append("== Scores")
lines.append(f"Overall: {qa.get('overall_score', 0):.3f}  (" + qa.get('interpretation', '') + ")")
lines.append(f"- Frequency Recovery: {bd.get('frequency_recovery', 0):.3f}")
lines.append(f"- Mode Shape Match:   {bd.get('mode_shape_match', 0):.3f}")
lines.append(f"- Damping Recovery:   {bd.get('damping_recovery', 0):.3f}")
lines.append("")
lines.append("== Per-Mode Table")
lines.append("// Mode | f_O | f_D | f_R | Rec | MAC | z_O | z_D | z_R")
lines.append("table(")
lines.append("  columns: 9,")
lines.append("  [Mode], [f_O (Hz)], [f_D (Hz)], [f_R (Hz)], [Recovery], [MAC], [z_O], [z_D], [z_R],")
for i, row in enumerate(pma, start=1):
    f_o = fO[i-1] if i-1 < len(fO) else 0
    f_d = fD[i-1] if i-1 < len(fD) else 0
    f_r = fR[i-1] if i-1 < len(fR) else 0
    z_o = zO[i-1] if i-1 < len(zO) else 0
    z_d = zD[i-1] if i-1 < len(zD) else 0
    z_r = zR[i-1] if i-1 < len(zR) else 0
    rec = row.get('frequency_recovery', 0)
    mac = row.get('mac_value', 0)
    lines.append(f"  [{i}], [{f_o:.1f}], [{f_d:.1f}], [{f_r:.1f}], [{rec:.3f}], [{mac:.3f}], [{z_o:.3f}], [{z_d:.3f}], [{z_r:.3f}],")
lines.append(")")

# Optional stats
if stats:
    lines.append("")
    lines.append("== Statistics")
    for k, v in stats.items():
        lines.append(f"- {k}: {v}")

Path(r"$DATA_TYP").write_text("\n".join(lines))
PYEOF

# Build Typst file
cat > "$TYP" <<'TYP'
#set page(numbering: "1/1")
#set heading(numbering: "1.")
#set text(lang: "en")
#set page(margin: 20mm)

#let codeblock(s) = block[rect(stroke: .5pt + gray + dashed)[
  set text(size: .9em)
  s
]]

// Variables to be substituted by the script
#let report_title = "Structural Repair Quality Analysis Report"
#let report_subtitle = ""
#let report_date = ""
#let group_name = "HEXAGON"
#let team_members = "Brindal paudel; Bibek pookherel; AAyiushma; Bighyan awasthi; Daminee; Parbesh kuwar"
#let img_path = ""
#let analyzer_pdf = ""
#let json_path = ""
#let summary_path = ""
#let data_typ_path = ""

= #report_title

set text(weight: 600)
#group_name

set text(size: .95em)
[#team_members]

emph[#report_subtitle]

#report_date

#outline()

== Executive Summary
- Overall score and interpretation below.
- See detailed per-mode results and figures in subsequent sections.

include(data_typ_path)

== Visualization Panel
image(img_path, width: 100%)

== Analyzer PDF
*PDF:* raw(analyzer_pdf)

== Summary (Text)
codeblock(read(summary_path))

== JSON Report Path
*JSON:* raw(json_path)

== Appendix: Files
- Image: raw(img_path)
- Analyzer PDF: raw(analyzer_pdf)
- Summary: raw(summary_path)
- JSON: raw(json_path)
- Data section: raw(data_typ_path)

TYP

# 3) Substitute variables inline (simple sed replace)
sed -i \
  -e "s|report_subtitle = \"\"|report_subtitle = \"${OUTPUT_PREFIX}\"|" \
  -e "s|report_date = \"\"|report_date = \"$(date '+%Y-%m-%d %H:%M:%S')\"|" \
  -e "s|img_path = \"\"|img_path = \"${PNG}\"|" \
  -e "s|analyzer_pdf = \"\"|analyzer_pdf = \"${AN_PDF}\"|" \
  -e "s|json_path = \"\"|json_path = \"${JSON}\"|" \
  -e "s|summary_path = \"\"|summary_path = \"${SUMMARY}\"|" \
  -e "s|data_typ_path = \"\"|data_typ_path = \"${DATA_TYP}\"|" \
  "$TYP"

# 4) Compile Typst if available
if command -v typst >/dev/null 2>&1; then
  echo "[info] Compiling Typst package to PDF..."
  typst compile "$TYP" "$PKG_PDF"
  echo "[✓] Typst package created: $PKG_PDF"
else
  echo "[warn] 'typst' not found. Skipping PDF compilation. Typst source at: $TYP" >&2
fi

# 5) Final list
echo "[✓] Packaging complete. Files:"
echo "    - $PNG"
echo "    - $AN_PDF"
echo "    - $SUMMARY"
echo "    - $JSON"
echo "    - $TYP"
if [[ -f "$PKG_PDF" ]]; then
  echo "    - $PKG_PDF"
fi
