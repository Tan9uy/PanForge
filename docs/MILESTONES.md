# Milestones and tasks

Tick a box only when its check passes. Do not edit task text or "Passes when" without approval.
You may add sub-tasks under a task. Start on chromosome 20.

## M0 Spikes: prove the risky parts
- [ ] Install Blood; record `blood --version` and how it relates to the pinned commit
- [x] Create the package, `harness/data.lock` and a script that records run manifests
- [x] Stream a 1 GB gzip file with flat memory
- [x] Read a BGZF file (many gzip members) completely and correctly
- [x] Read a file at given positions
- [ ] Process chunks on several threads and write output in input order
- [ ] Write compressed output that `tabix` accepts
- [ ] Check which `vg` commands emit allele walks (the `AT` field) and nested sites
- [ ] Run the baseline (`vg surject` or `vg deconstruct`, then `bcftools csq` and VEP); record it

**Passes when:** each spike has a small program and test; memory stays flat on the 1 GB input;
baseline numbers are in `docs/BENCHMARKS.md`. If Blood cannot do one of these, stop and report.

## M1 Parsers
- [ ] `pf_io`: plain, gzip and BGZF input; buffered and positional reads
- [ ] `pf_gfa`: segments, links, paths and walks
- [ ] `pf_gff`: gene, transcript, exon and CDS features with phase
- [ ] `pf_vcf`: records, genotypes, phase sets, allele walks
- [ ] Property tests and generated malformed files for each parser
- [ ] Smoke tests on the `biosamples` VCF, GFF, GFA and BGZF files

**Passes when:** parsed records match `bcftools` and `vg`; every malformed file exits with a
clear error and no trap.

## M2 Index (`panforge build`)
- [ ] Specify the `.pfi` format (header, version, graph digest) in `docs/DESIGN.md`
- [ ] Map reference gene features to node intervals
- [ ] Transfer features along every haplotype walk; store distinct transcript versions
- [ ] Flag missing exons, extra copies, inversions and broken walks
- [ ] Write and read per-chromosome shards
- [ ] Compare transfer results with `vg annotate` and GrAnnoT (run only, do not copy GPL code)

**Passes when:** every feature is placed or listed with a reason; two builds give identical files;
build memory is within budget.

## M3 Small variants (`panforge annotate`)
- [ ] Locate features from a variant's walks
- [ ] Rebuild the transcript, splice and translate
- [ ] Classify SNV and indel consequences and known splice sites
- [ ] Write JSON Lines and linear VCF with `EXEC`, `EVIDENCE`, `LIFT`
- [ ] Differential test against `bcftools csq`

**Passes when:** at least 99% agreement with `bcftools csq` where projection is exact, and every
disagreement is explained.

## M4 Graph-only variants
- [ ] Combine phased variants per haplotype; mark `UNPHASED` otherwise
- [ ] Structural variants, inversions, duplications and nested sites
- [ ] Variants absent from GRCh38
- [ ] Compare with the closest panel haplotype
- [ ] Hand-made cases: restored frameshift, two SNVs in one codon, off-reference insertion,
      exon deletion, inversion, duplicated gene
- [ ] Protein accuracy against the HG002 assembly, versus baseline

**Passes when:** hand-made cases pass and protein accuracy beats the baseline. The human then
decides whether to continue.

## M5 Databases (`panforge db-add`)
- [ ] Lift records into the graph, keyed by walk and by resulting sequence
- [ ] List every record that fails to lift
- [ ] Match sample variants by walk, then by sequence

**Passes when:** lifted records round-trip to their linear position and failures are all listed.

## M6 Whole genome
- [ ] Build and annotate all chromosomes
- [ ] Profile and reduce memory and time
- [ ] Repeat the accuracy comparison on chromosomes not used for development

**Passes when:** memory targets hold and output is identical at 1 and 16 threads.
