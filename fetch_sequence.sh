#!/bin/bash

set -e

# create `./data`
mkdir -p data
cd data

# 1. download and extract SwissProt database
if [ ! -f "swissprot.fasta" ]; then
    if [ ! -f "uniprot_sprot.fasta.gz" ]; then
        echo "Fetching FASTA from UniProt..."
        wget -q --show-progress "https://ftp.uniprot.org/pub/databases/uniprot/current_release/knowledgebase/complete/uniprot_sprot.fasta.gz" -O uniprot_sprot.fasta.gz
        echo "Downloaded successfully"
    else
        echo "File uniprot_sprot.fasta.gz already exists, skipping download"
    fi

    echo "Decompressing SwissProt proteome..."
    zcat uniprot_sprot.fasta.gz > swissprot.fasta
    rm uniprot_sprot.fasta.gz
    echo "Decompressed successfully"
else
    echo "SwissProt FASTA already exists, skipping"
fi

# verify SwissProt file
if [ ! -f "swissprot.fasta" ]; then
    echo "ERROR: SwissProt proteome does not exist"
    exit 1
fi

SWISSPROT_SIZE=$(du -sh swissprot.fasta | cut -f1)
SWISSPROT_SEQS=$(grep -c "^>" swissprot.fasta)
echo "SwissProt Summary:"
echo "    Size: ${SWISSPROT_SIZE}"
echo "    Sequences: ${SWISSPROT_SEQS:?}"
