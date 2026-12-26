#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/fetch_test_data.sh [options]

Options:
  --dest DIR            Target directory on external disk (default: /mnt/windows-data/PanForge)
  --link-dir DIR        Repo symlink directory (default: ./data)
  --biosamples-url URL  Git URL for biosamples (default: https://github.com/DNALinux/biosamples.git)
  --biosamples-ref REF  Git branch/tag/commit (default: HEAD)
  --force               Re-download/re-stage even if files already exist
  --with-hg002          Also download the HG002 assembly (M4/M6 - large)
  --with-all-chr        Also download the full GRCh38 FASTA (M6 - large)
  --dry-run             Print planned actions without changing files
  -h, --help            Show this help
EOF
}

DEST="${PANFORGE_DATA:-/mnt/windows-data/PanForge}"
LINK_DIR="./data"
BIOSAMPLES_REPO_URL="${BIOSAMPLES_REPO_URL:-https://github.com/DNALinux/biosamples.git}"
BIOSAMPLES_REF="${BIOSAMPLES_REF:-HEAD}"
HPRC_CHR20_GFA_URL="${HPRC_CHR20_GFA_URL:-https://s3-us-west-2.amazonaws.com/human-pangenomics/pangenomes/freeze/freeze1/minigraph-cactus/hprc-v1.1-mc-grch38/hprc-v1.1-mc-grch38.chroms/chr20.vg}"
HG002_ASM_URL="${HG002_ASM_URL:-https://s3-us-west-2.amazonaws.com/human-pangenomics/T2T/HG002/assemblies/hg002v1.2.fasta.gz}"
FORCE=0
WITH_HG002=0
WITH_ALL_CHR=0
DRY_RUN=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dest) DEST="$2"; shift 2 ;;
    --link-dir) LINK_DIR="$2"; shift 2 ;;
    --biosamples-url) BIOSAMPLES_REPO_URL="$2"; shift 2 ;;
    --biosamples-ref) BIOSAMPLES_REF="$2"; shift 2 ;;
    --force) FORCE=1; shift ;;
    --with-hg002) WITH_HG002=1; shift ;;
    --with-all-chr) WITH_ALL_CHR=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown arg: $1" >&2; usage; exit 1 ;;
  esac
done

for cmd in curl df sha256sum mkdir ln; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "Missing required tool: $cmd" >&2; exit 1; }
done

if (( ! DRY_RUN )); then
  mkdir -p "$DEST"/{ref,chr20,pangenome/chr20,biosamples,hg002,benchmarks,manifests}

  echo "=== Disk space check ==="
  df -h "$DEST"

  AVAIL_KB=$(df -Pk "$DEST" | awk 'NR==2 {print $4}')
  if (( AVAIL_KB < 104857600 )); then
    echo "Warning: less than 100 GB available at $DEST" >&2
  fi
else
  echo "=== Dry run: planned actions only; no directories will be created ==="
fi

download() {
  local url="$1"
  local out="$2"
  local sha_expected="${3:-}"

  if (( ! FORCE )) && [[ -s "$out" ]]; then
    if [[ -n "$sha_expected" ]]; then
      if echo "$sha_expected  $out" | sha256sum -c --status -; then
        echo "[skip] exists & sha256 OK: $out"
        return 0
      fi
      echo "[redownload] sha256 mismatch: $out" >&2
    else
      echo "[skip] exists: $out"
      return 0
    fi
  fi

  echo "[get]  $url -> $out"
  if (( DRY_RUN )); then
    return 0
  fi

  mkdir -p "$(dirname "$out")"
  curl -fL --retry 5 --retry-delay 5 --continue-at - -o "${out}.part" "$url"
  mv "${out}.part" "$out"

  if [[ -n "$sha_expected" ]]; then
    echo "$sha_expected  $out" | sha256sum -c -
  fi
}

# 1. Reference GRCh38 chr20 (M1, M2, M3, M5)
ENSEMBL_REL="${ENSEMBL_REL:-113}"
download \
  "https://ftp.ensembl.org/pub/release-${ENSEMBL_REL}/fasta/homo_sapiens/dna/Homo_sapiens.GRCh38.dna.chromosome.20.fa.gz" \
  "$DEST/chr20/GRCh38.chr20.fa.gz"

download \
  "https://ftp.ensembl.org/pub/release-${ENSEMBL_REL}/gff3/homo_sapiens/Homo_sapiens.GRCh38.${ENSEMBL_REL}.chr.gff3.gz" \
  "$DEST/ref/Homo_sapiens.GRCh38.${ENSEMBL_REL}.chr.gff3.gz"

# 2. BGZF / VCF / tabix smoke fixtures (M0, M1, M3, M5)
download \
  "https://ftp.1000genomes.ebi.ac.uk/vol1/ftp/data_collections/1000G_2504_high_coverage/working/20220422_3202_phased_SNV_INDEL_SV/1kGP_high_coverage_Illumina.chr20.filtered.SNV_INDEL_SV_phased_panel.vcf.gz" \
  "$DEST/chr20/1kGP.chr20.phased.vcf.gz"

download \
  "https://ftp.1000genomes.ebi.ac.uk/vol1/ftp/data_collections/1000G_2504_high_coverage/working/20220422_3202_phased_SNV_INDEL_SV/1kGP_high_coverage_Illumina.chr20.filtered.SNV_INDEL_SV_phased_panel.vcf.gz.tbi" \
  "$DEST/chr20/1kGP.chr20.phased.vcf.gz.tbi"

# 3. Pangenome chr20 graph (M0 AT/nested sites, M1 pf_gfa, M2, M4)
gfa_name="$(basename "${HPRC_CHR20_GFA_URL%%\?*}")"
[[ -n "$gfa_name" ]] || gfa_name="chr20.vg"
download "$HPRC_CHR20_GFA_URL" "$DEST/pangenome/chr20/$gfa_name"

# 4. Biosamples fixture bundle (M1 smoke tests)
fetch_biosamples() {
  local bio_dir="$DEST/biosamples"
  local marker="$bio_dir/.git_commit"
  local has_files=0

  if compgen -G "$bio_dir/*" >/dev/null 2>&1; then
    for f in "$bio_dir"/*; do
      [[ -f "$f" ]] || continue
      case "$f" in .git_commit) continue ;; esac
      has_files=1
      break
    done
  fi

  if (( ! FORCE )) && (( has_files )) && [[ -f "$marker" ]]; then
    if [[ "$BIOSAMPLES_REF" == "HEAD" ]] || grep -qx "$BIOSAMPLES_REF" "$marker"; then
      echo "[skip] biosamples already staged ($(cat "$marker")) in $bio_dir"
      return 0
    fi
  fi

  echo "[get]  $BIOSAMPLES_REPO_URL ($BIOSAMPLES_REF) -> $bio_dir"
  if (( DRY_RUN )); then
    return 0
  fi

  command -v git >/dev/null 2>&1 || { echo "[warn] git not found; skipping biosamples fetch" >&2; return 0; }

  local workdir
  workdir="$(mktemp -d)"
  trap 'rm -rf "$workdir"' RETURN

  if git clone --depth 1 --branch "$BIOSAMPLES_REF" "$BIOSAMPLES_REPO_URL" "$workdir/repo" 2>/dev/null \
     || git clone --depth 1 "$BIOSAMPLES_REPO_URL" "$workdir/repo"; then
    local commit
    commit="$(git -C "$workdir/repo" rev-parse HEAD)"
    echo "Fetched biosamples @ $commit"

    find "$workdir/repo" -type f \
      \( -name '*.vcf' -o -name '*.vcf.gz' -o -name '*.tbi' \
         -o -name '*.gff' -o -name '*.gff3' -o -name '*.gff3.gz' \
         -o -name '*.gfa' -o -name '*.gfa.gz' \
         -o -name '*.bgz' -o -name '*.bgzf' \) \
      -exec cp -f {} "$bio_dir/" \;

    printf '%s\n' "$commit" > "$marker"
  else
    echo "[warn] Could not clone $BIOSAMPLES_REPO_URL (check auth/URL). Keeping existing $bio_dir" >&2
  fi
}

fetch_biosamples

# 5. Optional: HG002 assembly (M4)
if (( WITH_HG002 )); then
  hg002_name="$(basename "${HG002_ASM_URL%%\?*}")"
  [[ -n "$hg002_name" ]] || hg002_name="hg002v1.2.fasta.gz"
  download "$HG002_ASM_URL" "$DEST/hg002/$hg002_name"
fi

# 6. Optional: Full genome FASTA (M6)
if (( WITH_ALL_CHR )); then
  download \
    "https://ftp.ensembl.org/pub/release-${ENSEMBL_REL}/fasta/homo_sapiens/dna/Homo_sapiens.GRCh38.dna.primary_assembly.fa.gz" \
    "$DEST/ref/GRCh38.primary_assembly.fa.gz"
fi

# 7. Link into repo, record checksums, and propose harness/data.lock updates
if (( ! DRY_RUN )); then
  mkdir -p "$(dirname "$LINK_DIR")"
  if [[ -L "$LINK_DIR" ]]; then
    rm "$LINK_DIR"
  elif [[ -e "$LINK_DIR" ]]; then
    echo "Warning: $LINK_DIR exists and is not a symlink; leaving it alone." >&2
  fi
  [[ -e "$LINK_DIR" ]] || ln -s "$DEST" "$LINK_DIR"

  find "$DEST" -type f ! -path "$DEST/manifests/*" -exec sha256sum {} + \
    > "$DEST/manifests/sha256sums_$(date -u +%Y%m%dT%H%M%SZ).txt"

  if [[ -x scripts/update_data_lock.sh && -f harness/data.lock ]]; then
    HPRC_CHR20_GFA_URL="$HPRC_CHR20_GFA_URL" \
      ./scripts/update_data_lock.sh --lock harness/data.lock --data-root "$DEST"
  fi
fi

if (( DRY_RUN )); then
  echo "Dry run complete. No files, links, or lockfiles were changed."
elif [[ -L "$LINK_DIR" ]]; then
  echo "Done. Repo link: $LINK_DIR -> $(readlink "$LINK_DIR")"
else
  echo "Done. Data staged in $DEST; $LINK_DIR was left unchanged."
fi
