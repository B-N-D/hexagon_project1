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
#let report_subtitle = "my_report"
#let report_date = "2025-12-27 09:17:39"
#let group_name = "HEXAGON"
#let team_members = "Brindal paudel; Bibek pookherel; AAyiushma; Bighyan awasthi; Daminee; Parbesh kuwar"
#let img_path = "output/my_report.png"
#let analyzer_pdf = "output/my_report.pdf"
#let json_path = "output/my_report.json"
#let summary_path = "output/my_report_summary.txt"
#let data_typ_path = "output/my_report_data.typ"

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

