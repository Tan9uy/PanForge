#!/usr/bin/env bash
set -euo pipefail

LOCK_FILE="harness/data.lock"
DATA_ROOT="/mnt/windows-data/PanForge"
REPO_ROOT="."
OUT_FILE=""
APPROVE=0

usage() {
  cat <<'EOF'
Usage: scripts/update_data_lock.sh [options]

Options:
  --lock FILE       Path to existing lockfile (default: harness/data.lock)
  --data-root DIR   External data root (default: /mnt/windows-data/PanForge)
  --repo-root DIR   Repo root for synthetic.gfa (default: .)
  --out FILE        Output path (default: <lock>.proposed)
  --approve         Overwrite --lock directly instead of writing .proposed
  -h, --help        Show this help
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --lock) LOCK_FILE="$2"; shift 2 ;;
    --data-root) DATA_ROOT="$2"; shift 2 ;;
    --repo-root) REPO_ROOT="$2"; shift 2 ;;
    --out) OUT_FILE="$2"; shift 2 ;;
    --approve) APPROVE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown arg: $1" >&2; usage; exit 1 ;;
  esac
done

[[ -f "$LOCK_FILE" ]] || { echo "Missing lockfile: $LOCK_FILE" >&2; exit 1; }

sha_of() {
  local file="$1"
  local digest=""
  if command -v sha256sum >/dev/null 2>&1; then
    digest="$(sha256sum "$file" | awk '{print tolower($1)}')"
  elif command -v shasum >/dev/null 2>&1; then
    digest="$(shasum -a 256 "$file" | awk '{print tolower($1)}')"
  else
    echo "Missing sha256sum/shasum" >&2
    return 1
  fi
  [[ "$digest" =~ ^[0-9a-f]{64}$ ]] || { echo "Invalid sha256 for $file: $digest" >&2; return 1; }
  printf '%s\n' "$digest"
}

toml_get() {
  local section="$1" key="$2"
  awk -v sec="[$section]" -v k="$key" '
    $0 == sec { in_sec = 1; next }
    /^\[/ { in_sec = 0 }
    in_sec && $0 ~ "^[[:space:]]*" k "[[:space:]]*=" {
      sub(/^[^=]*=[[:space:]]*"/, "", $0)
      sub(/"[[:space:]]*$/, "", $0)
      print $0
      exit
    }
  ' "$LOCK_FILE"
}

ENSEMBL_REL="$(toml_get chr20 ensembl_release)"
ENSEMBL_REL="${ENSEMBL_REL:-113}"
FASTA_REL="$(toml_get chr20 fasta)"
GFF3_REL="$(toml_get chr20 gff3)"
VCF_REL="$(toml_get chr20 vcf)"
TBI_REL="$(toml_get chr20 tbi)"
GFA_REL="$(toml_get pangenome chr20_gfa)"

FASTA_REL="${FASTA_REL:-chr20/GRCh38.chr20.fa.gz}"
GFF3_REL="${GFF3_REL:-ref/Homo_sapiens.GRCh38.${ENSEMBL_REL}.chr.gff3.gz}"
VCF_REL="${VCF_REL:-chr20/1kGP.chr20.phased.vcf.gz}"
TBI_REL="${TBI_REL:-chr20/1kGP.chr20.phased.vcf.gz.tbi}"

# Auto-discover actual pangenome file if configured path is missing
if [[ -z "$GFA_REL" || ! -f "$DATA_ROOT/$GFA_REL" ]]; then
  found_gfa="$(find "$DATA_ROOT/pangenome/chr20" "$DATA_ROOT/pangenome" -maxdepth 2 -type f \
    \( -name '*.gfa' -o -name '*.gfa.gz' -o -name '*.vg' -o -name '*.gbz' \) | head -n 1 || true)"
  if [[ -n "$found_gfa" ]]; then
    GFA_REL="${found_gfa#"$DATA_ROOT/"}"
  fi
fi

if (( APPROVE )); then
  TARGET_OUT="$LOCK_FILE"
elif [[ -n "$OUT_FILE" ]]; then
  TARGET_OUT="$OUT_FILE"
else
  TARGET_OUT="${LOCK_FILE}.proposed"
fi

TMP_OUT="$(mktemp)"
trap 'rm -f "$TMP_OUT"' EXIT

{
  echo "# Every input used by tests and benchmarks: name, URL, version, sha256."
  echo "# The agent proposes entries; the human approves them."
  echo "# name | url | version | sha256"

  # 1. synthetic.gfa
  SYN_PATH="$REPO_ROOT/tests/fixtures/synthetic.gfa"
  if [[ -f "$SYN_PATH" ]]; then
    echo "synthetic.gfa | file:tests/fixtures/synthetic.gfa | 1 | $(sha_of "$SYN_PATH")"
  else
    awk -F'|' '/^synthetic\.gfa[[:space:]]*\|/ { print; exit }' "$LOCK_FILE"
  fi

  # 2. Managed chr20 / Ensembl / 1000G entries
  emit_entry() {
    local name="$1" url="$2" ver="$3" rel="$4"
    local full="$DATA_ROOT/$rel"
    if [[ -f "$full" ]]; then
      echo "$name | $url | $ver | $(sha_of "$full")"
    else
      echo "[skip missing] $full" >&2
    fi
  }

  emit_entry \
    "GRCh38.chr20.fa.gz" \
    "https://ftp.ensembl.org/pub/release-${ENSEMBL_REL}/fasta/homo_sapiens/dna/Homo_sapiens.GRCh38.dna.chromosome.20.fa.gz" \
    "$ENSEMBL_REL" \
    "$FASTA_REL"

  emit_entry \
    "Homo_sapiens.GRCh38.${ENSEMBL_REL}.chr.gff3.gz" \
    "https://ftp.ensembl.org/pub/release-${ENSEMBL_REL}/gff3/homo_sapiens/Homo_sapiens.GRCh38.${ENSEMBL_REL}.chr.gff3.gz" \
    "$ENSEMBL_REL" \
    "$GFF3_REL"

  emit_entry \
    "1kGP.chr20.phased.vcf.gz" \
    "https://ftp.1000genomes.ebi.ac.uk/vol1/ftp/data_collections/1000G_2504_high_coverage/working/20220422_3202_phased_SNV_INDEL_SV/1kGP_high_coverage_Illumina.chr20.filtered.SNV_INDEL_SV_phased_panel.vcf.gz" \
    "20220422_3202" \
    "$VCF_REL"

  emit_entry \
    "1kGP.chr20.phased.vcf.gz.tbi" \
    "https://ftp.1000genomes.ebi.ac.uk/vol1/ftp/data_collections/1000G_2504_high_coverage/working/20220422_3202_phased_SNV_INDEL_SV/1kGP_high_coverage_Illumina.chr20.filtered.SNV_INDEL_SV_phased_panel.vcf.gz.tbi" \
    "20220422_3202" \
    "$TBI_REL"

  if [[ -n "$GFA_REL" && -f "$DATA_ROOT/$GFA_REL" ]]; then
    GFA_URL="${HPRC_CHR20_GFA_URL:-https://s3-us-west-2.amazonaws.com/human-pangenomics/pangenomes/freeze/freeze1/minigraph-cactus/hprc-v1.1-mc-grch38/hprc-v1.1-mc-grch38.chroms/chr20.vg}"
    emit_entry "$(basename "$GFA_REL")" "$GFA_URL" "pinned" "$GFA_REL"
  fi

  # 3. Staged biosamples files (if any)
  BIO_DIR="$DATA_ROOT/biosamples"
  if [[ -d "$BIO_DIR" ]]; then
    BIO_COMMIT=""
    [[ -f "$BIO_DIR/.git_commit" ]] && BIO_COMMIT="$(head -n 1 "$BIO_DIR/.git_commit")"
    for f in "$BIO_DIR"/*; do
      [[ -f "$f" ]] || continue
      case "$(basename "$f")" in .git_commit) continue ;; esac
      base="$(basename "$f")"
      ver="${BIO_COMMIT:-biosamples}"
      url="https://github.com/DNALinux/biosamples"
      [[ -n "$BIO_COMMIT" ]] && url="${url}/blob/${BIO_COMMIT}/${base}"
      echo "$base | $url | $ver | $(sha_of "$f")"
    done
  fi

  echo ""

  # 4. Preserve TOML sections, updating chr20_gfa if auto-discovered
  awk -v new_gfa="$GFA_REL" '
    /^\[/ { in_toml = 1 }
    in_toml {
      if ($0 ~ /^[[:space:]]*chr20_gfa[[:space:]]*=/ && new_gfa != "") {
        print "chr20_gfa = \"" new_gfa "\""
      } else {
        print
      }
    }
  ' "$LOCK_FILE"
} > "$TMP_OUT"

mkdir -p "$(dirname "$TARGET_OUT")"
mv "$TMP_OUT" "$TARGET_OUT"
echo "Wrote $TARGET_OUT"
