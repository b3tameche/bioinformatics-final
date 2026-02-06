#!/bin/bash

set -e

# configuration
N_QUERIES=${1:-265}
N_ITERATIONS=${2:-10}
SENSITIVITY=${3:-"--ultra-sensitive"}  # can be: --fast, --sensitive, --very-sensitive, --ultra-sensitive

echo "=== DIAMOND Benchmark Configuration ==="
echo "Query sequences: ${N_QUERIES}"
echo "Iterations: ${N_ITERATIONS}"
echo "Sensitivity mode: ${SENSITIVITY}"
echo ""

# check prerequisites
if [ ! -f "db/swissprot_db_diamond.dmnd" ]; then
    echo "ERROR: db/swissprot_db_diamond.dmnd not found"
    echo "Please run ./fetch_data.sh first"
    exit 1
fi

if [ ! -f "data/query_sample_${N_QUERIES}.fasta" ]; then
    echo "Query file not found."
    exit 1
fi

# create results directory
mkdir -p results
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULT_DIR="results/benchmark_${TIMESTAMP}"
mkdir -p ${RESULT_DIR}

# save configuration
cat > ${RESULT_DIR}/config.txt << EOF
Benchmark Configuration
=======================
Date: $(date)
N_QUERIES: ${N_QUERIES}
N_ITERATIONS: ${N_ITERATIONS}
SENSITIVITY: ${SENSITIVITY}
Query file: data/query_sample_${N_QUERIES}.fasta
Database: db/swissprot_db_diamond.dmnd
DIAMOND version: $(diamond version 2>&1 | head -1)
EOF

echo "Running ${N_ITERATIONS} iterations..."
echo ""

# arrays to store results
declare -a times
declare -a n_alignments
declare -a n_hits

# run iterations
for i in $(seq 1 ${N_ITERATIONS}); do
    echo "=== Iteration ${i}/${N_ITERATIONS} ==="

    OUTPUT="${RESULT_DIR}/iteration_${i}.tsv"

    # run DIAMOND and capture time
    START=$(date +%s.%N)
    diamond blastp \
        -d db/swissprot_db_diamond.dmnd \
        -q data/query_sample_${N_QUERIES}.fasta \
        -o ${OUTPUT} \
        ${SENSITIVITY} \
        --outfmt 6 qseqid sseqid pident length mismatch gapopen qstart qend sstart send evalue bitscore \
        --max-target-seqs 10 \
        --threads $(nproc) \
        --quiet \
        2>/dev/null
    END=$(date +%s.%N)

    # calculate elapsed time
    ELAPSED=$(echo "$END - $START" | bc)
    times+=($ELAPSED)

    # count alignments and unique hits
    if [ -f ${OUTPUT} ]; then
        N_ALIGN=$(wc -l < ${OUTPUT})
        N_HITS=$(cut -f1 ${OUTPUT} | sort -u | wc -l)
    else
        N_ALIGN=0
        N_HITS=0
    fi

    n_alignments+=($N_ALIGN)
    n_hits+=($N_HITS)

    echo "Time: ${ELAPSED}s | Alignments: ${N_ALIGN} | Queries with hits: ${N_HITS}"
    echo ""
done

# calculate statistics
echo "=== Computing Statistics ==="

# convert bash arrays to comma-separated strings for Python
times_str=$(IFS=,; echo "${times[*]}")
alignments_str=$(IFS=,; echo "${n_alignments[*]}")
hits_str=$(IFS=,; echo "${n_hits[*]}")

# use python for statistical analysis
python3 << PYEOF
import sys
import statistics

times = [${times_str}]
n_alignments = [${alignments_str}]
n_hits = [${hits_str}]

print("\n=== Benchmark Results ===")
print(f"\nTiming Statistics (seconds):")
print(f"  Mean:   {statistics.mean(times):.3f}")
print(f"  Median: {statistics.median(times):.3f}")
print(f"  StdDev: {statistics.stdev(times) if len(times) > 1 else 0:.3f}")
print(f"  Min:    {min(times):.3f}")
print(f"  Max:    {max(times):.3f}")

print(f"\nAlignment Statistics:")
print(f"  Mean alignments per run: {statistics.mean(n_alignments):.1f}")
print(f"  Mean queries with hits:  {statistics.mean(n_hits):.1f}")
print(f"  Hit rate: {statistics.mean(n_hits)/${N_QUERIES}*100:.1f}%")

# save to file
with open("${RESULT_DIR}/summary.txt", "w") as f:
    f.write("DIAMOND Benchmark Summary\n")
    f.write("=" * 50 + "\n\n")
    f.write(f"Configuration:\n")
    f.write(f"  Queries: ${N_QUERIES}\n")
    f.write(f"  Iterations: ${N_ITERATIONS}\n")
    f.write(f"  Sensitivity: ${SENSITIVITY}\n\n")
    f.write(f"Timing Statistics (seconds):\n")
    f.write(f"  Mean:   {statistics.mean(times):.3f}\n")
    f.write(f"  Median: {statistics.median(times):.3f}\n")
    f.write(f"  StdDev: {statistics.stdev(times) if len(times) > 1 else 0:.3f}\n")
    f.write(f"  Min:    {min(times):.3f}\n")
    f.write(f"  Max:    {max(times):.3f}\n\n")
    f.write(f"Alignment Statistics:\n")
    f.write(f"  Mean alignments per run: {statistics.mean(n_alignments):.1f}\n")
    f.write(f"  Mean queries with hits:  {statistics.mean(n_hits):.1f}\n")
    f.write(f"  Hit rate: {statistics.mean(n_hits)/${N_QUERIES}*100:.1f}%\n\n")
    f.write(f"Individual run times (s): {', '.join([f'{t:.3f}' for t in times])}\n")

print(f"\nResults saved to: ${RESULT_DIR}/")
print(f"Summary: ${RESULT_DIR}/summary.txt")
PYEOF

echo ""
echo "=== Benchmark Complete ==="
echo "Results directory: ${RESULT_DIR}/"
