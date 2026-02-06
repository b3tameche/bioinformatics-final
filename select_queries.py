import sys
import random

n_queries = int(sys.argv[1]) if len(sys.argv) > 1 else 50

# read all sequences
sequences = []
current_seq = []
with open("data/human_proteome.fasta") as f:
    for line in f:
        if line.startswith(">"):
            if current_seq:
                sequences.append("".join(current_seq))
            current_seq = [line]
        else:
            current_seq.append(line)
    if current_seq:
        sequences.append("".join(current_seq))

# randomly sample
selected = random.sample(sequences, min(n_queries, len(sequences)))

# write output
with open(f"data/query_sample_{n_queries}.fasta", "w") as out:
    out.write("".join(selected))

print(f"Selected {len(selected)} sequences")
