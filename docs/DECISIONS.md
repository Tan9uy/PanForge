# Decisions

## Open (human settles)
| # | Question | Needed by | Agent's default until settled |
| --- | --- | --- | --- |
| 1 | First graph release and gene set | M0 baseline | Ask; do not pick silently |
| 2 | Which databases first (ClinVar, gnomAD, other) | M5 | ClinVar |
| 3 | Human only, or other species | M2 | Human, no human-specific constants in code |
| 4 | Support plain linear VCF input | M3 | No |

## Settled
| Date | Decision | Reason |
| --- | --- | --- |
| 2026-12-26 | Build an annotator; reuse existing tools for graph, mapping and calling | The gap is projection before annotation |
| 2026-12-26 | Implement in Blood, targeting low memory | Project goal |
