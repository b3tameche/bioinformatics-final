#!/bin/bash

# 1. Fetch SwissProt Proteome from UniProt
./fetch_sequence.sh

# 2. Create databases if not exists
./create_dbs.sh

# 3. run BLASTP and DIAMOND
./benchmark.sh
