#!/bin/bash

set -e

# 1. BLAST
echo "Running BLASTP..."
/usr/bin/time -f "BLASTP time: %E\n" \
    blastp \
        -query data/query.fasta \
        -db db/swissprot_db_blast \
        -evalue 1e-5 \
        -outfmt "6 qseqid sseqid pident length mismatch gapopen qstart qend sstart send evalue bitscore" \
        -max_target_seqs 1000000 \
        -num_threads 12 \
        -out result_blastp.txt


# 2. DIAMOND --ultra-sensitive
echo "Running DIAMOND (ultra-sensitive)..."
/usr/bin/time -f "DIAMOND ultra-sensitive time: %E\n" \
    diamond blastp \
        -q data/query.fasta \
        -d db/swissprot_db_diamond.dmnd \
        -e 1e-5 \
        --ultra-sensitive \
        --max-target-seqs 0 \
        --max-hsps 0 \
        --outfmt 6 qseqid sseqid pident length mismatch gapopen qstart qend sstart send evalue bitscore \
        --quiet \
        -p 12 \
        -o result_diamond_ultra.txt


# 2. DIAMOND --fast
echo "Running DIAMOND (fast)..."
/usr/bin/time -f "DIAMOND fast time: %E\n" \
    diamond blastp \
        -q data/query.fasta \
        -d db/swissprot_db_diamond.dmnd \
        -e 1e-5 \
        --fast \
        --max-target-seqs 0 \
        --max-hsps 0 \
        --outfmt 6 qseqid sseqid pident length mismatch gapopen qstart qend sstart send evalue bitscore \
        --quiet \
        -p 12 \
        -o single_diamond_fast.txt


# Resuls for Single Query
echo "BLASTP hits:                  $(wc -l < result_blastp.txt)"
echo "DIAMOND ultra hits:           $(wc -l < result_diamond_ultra.txt)"
echo -e "DIAMOND fast hits:            $(wc -l < single_diamond_fast.txt)\n"


# Compare targets
cut -f2 result_blastp.txt           | sort -u > single_blastp_subjects.txt
cut -f2 result_diamond_ultra.txt    | sort -u > single_diamond_ultra_subjects.txt

echo "BLASTP unique targets:        $(wc -l < single_blastp_subjects.txt)"
echo "DIAMOND ultra targets:        $(wc -l < single_diamond_ultra_subjects.txt)"

echo "Common targets (overlap):     $(comm -12 single_blastp_subjects.txt single_diamond_ultra_subjects.txt | wc -l)"
echo "BLASTP-only targets:          $(comm -23 single_blastp_subjects.txt single_diamond_ultra_subjects.txt | wc -l)"
echo "DIAMOND-only targets:         $(comm -13 single_blastp_subjects.txt single_diamond_ultra_subjects.txt | wc -l)"

