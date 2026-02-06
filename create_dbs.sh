#!/bin/bash

set -e

# create `./db`
mkdir -p db

if [ -f "$PWD/data/swissprot.fasta" ]; then
    # 1. Create BLAST database
    BLAST_START=$(date +%s%N)
    makeblastdb -in $PWD/data/swissprot.fasta -dbtype prot -out $PWD/db/swissprot_db_blast
    BLAST_END=$(date +%s%N)
    BLAST_MS=$(( (BLAST_END - BLAST_START) / 1000000 ))

    # 2. Create DIAMOND database
    DIAMOND_START=$(date +%s%N)
    diamond makedb --in $PWD/data/swissprot.fasta --db $PWD/db/swissprot_db_diamond
    DIAMOND_END=$(date +%s%N)
    DIAMOND_MS=$(( (DIAMOND_END - DIAMOND_START) / 1000000 ))

    echo ""
    echo "Database Creation Time"
    printf "    BLAST   (makeblastdb):      %d ms\n" "$BLAST_MS"
    printf "    DIAMOND (diamond makedb):   %d ms\n" "$DIAMOND_MS"
else
    echo "SwissProt proteome does not exist"
fi
