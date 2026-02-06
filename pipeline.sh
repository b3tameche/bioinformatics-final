#!/bin/bash

# 1. Fetch SwissProt and Human Proteomes from UniProt
./fetch_sequences.sh

# 2. Create databases if not exists
./create_dbs.sh

# 3. Generate sample queries
python select_queries.py 265

# 3. run DIAMOND benchmark
./benchmark_diamond.sh
