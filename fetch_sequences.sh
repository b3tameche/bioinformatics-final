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


# 2. download Human proteome
if [ ! -f "human_proteome.fasta" ]; then
    wget -q --show-progress "https://rest.uniprot.org/uniprotkb/stream?query=proteome:UP000005640+AND+reviewed:true&format=fasta&compressed=true" -O human_proteome.fasta.gz
    echo "Downloaded successfully"

    echo "Decompressing Human proteome..."
    zcat human_proteome.fasta.gz > human_proteome.fasta
    rm human_proteome.fasta.gz
    echo "Decompressed successfully"
else
    echo "Human proteome FASTA already exists, skipping"
fi

# verify SwissProt file
if [ ! -f "swissprot.fasta" ]; then
    echo "ERROR: SwissProt proteome does not exist"
    exit 1
fi

# verify Human proteome file
if [ ! -f "human_proteome.fasta" ]; then
    echo "ERROR: Human proteome does not exist"
    exit 1
fi

SWISSPROT_SIZE=$(du -sh swissprot.fasta | cut -f1)
SWISSPROT_SEQS=$(grep -c "^>" swissprot.fasta)
echo "SwissProt Summary:"
echo "    Size: ${SWISSPROT_SIZE}"
echo "    Sequences: ${SWISSPROT_SEQS:?}"


HUMAN_SIZE=$(du -sh human_proteome.fasta | cut -f1)
HUMAN_SEQS=$(grep -c "^>" human_proteome.fasta)
echo ""
echo "Human Proteome Summary:"
echo "    Size: ${HUMAN_SIZE}"
echo "    Sequences: ${HUMAN_SEQS:?}"
