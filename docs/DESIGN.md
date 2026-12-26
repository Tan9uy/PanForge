# Design

## Why
Current pipelines usually flatten graph results onto a linear reference before annotating, which
loses what that reference lacks. PanForge annotates on the graph and projects only for output.

## Scope
Existing tools build the graph, map reads and call variants. Out of scope for version 1: mapping,
calling, graph construction, variants absent from the input graph, GPU code, clinical
interpretation.

## Flow
    once:        graph (GFA) + genes (GFF3) + databases (VCF) -> panforge build -> index (.pfi)
    per sample:  graph calls (VCF) + index -> locate -> rebuild -> judge -> match
                 -> JSON Lines (graph coordinates) + VCF (linear view)

| Part | Choice |
| --- | --- |
| Graph | Published HPRC graph, or Minigraph-Cactus for own assemblies |
| Conversion, snarls, calling | `vg` (`convert`, `snarls`, `call`, `deconstruct`) |
| Gene transfer, effects, database matching | PanForge |

## Commands
    panforge build    --graph chr20.gfa.gz --genes genes.gff3.gz --reference GRCh38#0#chr20 --out idx/
    panforge db-add   --index idx/ --vcf clinvar.vcf.gz --name clinvar
    panforge annotate --index idx/ --variants sample.vcf.gz --out out/ --max-memory 2G

## Modules
| Module | Responsibility |
| --- | --- |
| `pf_io` | Compression, buffered and positional reads |
| `pf_gfa`, `pf_gff`, `pf_vcf` | Parsers that reject bad input clearly |
| `pf_index` | Build, write and read `.pfi` shards |
| `pf_anno` | Locate, rebuild, translate, classify |
| `pf_db` | Database lifting and matching |
| `pf_cli` | Commands, manifests, exit codes |

## Build algorithm
1. Stream node lengths and sequences, then haplotype walks, one chromosome at a time.
2. Turn each gene feature on a reference path into node intervals with orientation and phase.
3. Follow every haplotype walk through each transcript. Between shared nodes, the haplotype's
   own sequence is its allele.
4. Store each distinct transcript version once, with its haplotype count.
5. Flag missing exons, extra copies, inversions and breaks in the walk.
6. Lift database records, keyed by allele walk and by resulting local sequence. List failures.

## Annotation algorithm
1. Parse one record's reference and alternate walks; normalise orientation.
2. Find overlapping features from node intervals.
3. Group phased variants by haplotype and transcript.
4. Replace reference walk segments with the sample's segments; splice and translate.
5. Report against the standard transcript and the closest panel haplotype.
6. Match databases by walk, then by resulting sequence.
7. Unphased heterozygous variants: annotate alone, mark `UNPHASED`. Never guess phase.

Splicing is limited to rules on known splice sites. Haplotype counts describe the graph panel,
not population frequencies.

## Data contracts
| Data | Format | Rule |
| --- | --- | --- |
| Graph | GFA 1.x or rGFA coordinates | Record SHA-256 |
| Genes | GFF3 | Every feature placed or listed as failed |
| Variants | VCF, plain or compressed | Allele walks required; same graph, digest checked |
| Index | `.pfi`, binary, versioned | Refuse wrong version or digest |
| Full output | JSON Lines | One object per input allele |
| Linear output | VCF | `PF_*` INFO; off-reference uses haplotype path as contig |

| Field | Values |
| --- | --- |
| `EXEC` | `OK`, `TRUNCATED`, `UNSUPPORTED`, `FAILED` |
| `EVIDENCE` | `CLEAR`, `UNPHASED`, `PARALOG_AMBIGUOUS`, `NO_CALL` |
| `LIFT` | `EXACT`, `SPLIT`, `UNMAPPED_ANCHOR` |

Index shard per chromosome: header, node table sorted by ID, fixed-width feature intervals,
2-bit sequences with an `N` mask, string table. Only nodes near features keep sequences.

## Low-memory rules
- Stream sorted input; keep one shard loaded; never load the whole graph.
- Read index blocks by position, with a cache sized from `--max-memory`.
- Flat arrays of fixed-width records, integer IDs, interned strings.
- One arena per window, freed with the window. Bound every queue.
- Number windows so parallel output is written in input order.

## Validation
- Truth: genes translated from the HG002 complete diploid assembly. Review disagreements.
- Baseline: `vg surject` or `vg deconstruct`, then `bcftools csq` and VEP.
- The test sample and its parents must not be among the graph haplotypes.
- `biosamples` (https://github.com/DNALinux/biosamples, commit
  f94a0c4774dde9d746bc6cb296feabb6bc45dda0) is for smoke tests only, not a parsing oracle.
