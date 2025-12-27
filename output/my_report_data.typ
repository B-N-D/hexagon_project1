= Results Summary

== Scores
Overall: 0.796  (Good - Acceptable Repair)
- Frequency Recovery: 0.781
- Mode Shape Match:   0.684
- Damping Recovery:   1.000

== Per-Mode Table
// Mode | f_O | f_D | f_R | Rec | MAC | z_O | z_D | z_R
table(
  columns: 9,
  [Mode], [f_O (Hz)], [f_D (Hz)], [f_R (Hz)], [Recovery], [MAC], [z_O], [z_D], [z_R],
  [1], [44.9], [167.6], [43.5], [1.000], [0.805], [0.020], [0.020], [0.020],
  [2], [83.9], [210.4], [61.5], [1.000], [0.695], [0.020], [0.020], [0.020],
  [3], [177.6], [279.1], [82.9], [1.000], [0.499], [0.020], [0.020], [0.020],
  [4], [238.8], [308.5], [245.2], [0.907], [0.607], [0.020], [0.020], [0.020],
  [5], [345.5], [328.4], [323.0], [0.000], [0.813], [0.020], [0.020], [0.020],
)

== Statistics
- frequency_changes: {'original_to_damaged_percent': [273.1, 150.9, 57.1, 29.2, -4.9], 'damaged_to_repaired_percent': [-74.1, -70.8, -70.3, -20.5, -1.6], 'recovery_percent': [101.2, 117.6, 193.4, 90.7, -31.4]}
- average_stiffness_loss_percent: 101.08052067408707
- average_stiffness_recovery_percent: 94.30240477706218