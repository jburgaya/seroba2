#!/bin/bash

BASE=/storage/research/ifik_miclab/Project_1000_carriage
export READS=$BASE/reads
export OUT=$BASE/out/seroba
export SIF=./seroba.sif
export HOST_TMP=${TMPDIR:-/tmp}

[ -f "$SIF" ] || { echo "Image not found: $SIF" >&2; exit 1; }
mkdir -p "$OUT"

run_one() {
  SAMPLE=$(basename "$1" _1.fq.gz)
  # skip finished samples, clear half-finished ones
  [ -f "$OUT/${SAMPLE}_RESULT/pred.csv" ] && return
  rm -rf "$OUT/${SAMPLE}_RESULT"
  singularity exec \
    --bind "$READS":/data:ro,"$OUT":/out \
    --bind "$HOST_TMP":/tmp \
    --env TMPDIR=/tmp,ARIBA_TMPDIR=/tmp \
    --pwd /out \
    "$SIF" \
    seroba runSerotyping /seroba/database \
      "/data/${SAMPLE}_1.fq.gz" "/data/${SAMPLE}_2.fq.gz" "${SAMPLE}_RESULT"
}
export -f run_one

# run as many samples at once as there are cores
printf '%s\0' "$READS"/*_1.fq.gz |
  xargs -0 -P "${SLURM_CPUS_PER_TASK:-1}" -I{} bash -c 'run_one "$1"' _ {}

# combine everything into $OUT/summary.csv
singularity exec --bind "$OUT":/out --pwd /out "$SIF" seroba summary /out
