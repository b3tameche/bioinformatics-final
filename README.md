# Benchmarking BLAST and DIAMOND for local sequence alignment

# Abstract
This project compares the classic BLASTP algorithm with the modern DIAMOND aligner
for local protein sequence alignment, focusing on how DIAMOND maintains or increases
the BLAST-like sensitivity with large speedups. The idea of the project came from
the fact that BLAST is pretty old (1989) tool for this purpose, and as part of the 
proposed project ideas, I decided to find out if modern alternatives would exist.
As stated in the DIAMOND project itself, the speedup is quite dramatic and that got
my attention.  
This work at first explains the BLASTP's pipeline, and then introduces the interesting
details about the DIAMOND itself: spaced seeds, double indexing, CPU cache utilization,
SIMD instruction utilization.  
  
To make comparison concrete and reproducible, SwissProt is used as a reference dataset and
single human protein as the primary query. BLASTP and DIAMOND are run with comparable
parameters and their outputs are analyzed in terms of runtime, number of targets found and
overlap between them.  

On this test, DIAMOND in ultra-sensitive mode recovers about 99% of 
the BLASTP, but takes significantly more time. Even though neither fast mode does not runs 
faster than BLASTP for single query, as the query number increases, one can notice the 
significant ratio change between time spent by BLASTP and DIAMOND, in either modes. This
behavior will definitely be explained.

# Overview of BLAST
We can structure the BLAST algorithm in several steps. Defining and remembering the algorithm
makes sense because DIAMOND does not use completely different approach algorithmically. One can 
view it as a tool which provides optimizations on top of BLAST itself and we will dive into some
of those later. Before, we can separate 2 stages related to BLAST.

1. Database Creation (via makeblastdb)
2. Search for incoming query  
    2.1. Query k-mers, create neighboring k-mers, apply BLOSUM62 scored threshold to filter neighbors
    2.2. Search for k-mers in database, retrieve positions, apply diagonal filtering
    2.3. Apply "Ungapped Extension" with score thresholds
    2.4. Apply "Gapped Extension" with Smith-Waterman, compute E-Values.

The main bottleneck that BLAST has is that it indexes the database only once and when a search query is requested, linear scan is performed through that index.

# What has DIAMOND to offer?
DIAMOND offers several optimizations. They are actually quite a few and discussing all of them is out of scope for this project. Instead, we will focus on the main game changer ones that provide the bulk of those speedups that are mentioned in academic papers like [this](https://www.nature.com/articles/s41592-021-01101-x) from Nature.

1. Longer Spaced Seeds with "don't care" masks  
Instead of comparing kmers (where k normally equals 3 for proteins in BLAST) one by one, DIAMOND allows longer kmers with allowed gaps inside them. That means, for example, if the amino acid sequence is "MVH" and mask is "101", meaning that you "don't care" about the middle amino acid, it will match with "MAH" from the database sequence. This is by the way an example, `k` is usually somewhere between 14-25 characters. That gives DIAMOND an ability to possibly detect pretty much remote homologs which BLAST would fail to detect because of exact search between kmers.

2. Double Indexing and Hash Joins
This is probably the most important one. The DIAMOND, as you might remember, means Double Indexed Alignment of Next Generation Sequencing Data. The first two words mean that indexing happens 2 times in DIAMOND, primarily on the database side initially, but also on the query side when a query is received. That way, DIAMOND benefits from Hash Join technique from Relational Databases and it's much faster to check for "hash probes" in hash table than to scan entire database index and look for possible match.

3. Cache Awareness  
This one is also connected to the previous optimization about hash joins. Instead of creating a hash table for an entire database at once, DIAMOND benefits from partitioned hash tables which are small enough to fit in the CPU L2 cache and probe checking becomes much faster that way - there's no need to fetch entire hash table from RAM each time because small one can be contained in a cache and it will be reusable.

4. SIMD Vectorization in ungapped extension
DIAMOND also benefits from vectorizing the sequences and performing some operations on them in parallel using SIMD instructions from CPU. For example, some it can compare amino acids and compute alignment score between query kmer and 32 different kmers from database sequences.

# Methodology
Since running the complete and fully fledged benchmarks with an aim to demonstrate the robustness of DIAMOND, a good amount of data is needed. Even DIAMOND team states that query and reference datasets should be big enough to actually see those peformance benefits. Therefore, I decided to use single query as a query dataset and ran both tools against it. Here are the actual results produced by `benchmark_simple.sh`:

```sh
Running BLASTP...
BLASTP time: 0:00.52

Running DIAMOND (ultra-sensitive)...
DIAMOND ultra-sensitive time: 0:25.93

Running DIAMOND (fast)...
DIAMOND fast time: 0:03.16
```

As you notice, running DIAMOND in ultra-sensitive mode takes significantly more time than running it in fast mode and compared to the blast. The reason, as mentioned above, lies in the nature of DIAMOND. The tradeoff between sensitivity and time is not fruitful if we deal with low number of sequences. However, if we just multiply the query sentences by 265 and include same seuqence but 265 times, we get different results:

```sh
Running BLASTP...
BLASTP time: 1:01.13

Running DIAMOND (ultra-sensitive)...
DIAMOND ultra-sensitive time: 0:33.43

Running DIAMOND (fast)...
DIAMOND fast time: 0:03.80
```

This means that even such a low number of sequences, one can definitely benefit from DIAMOND without sacrificing much of the sensitivity compared to BLASTP, and to be more specific:

```sh
BLASTP unique targets:        1053
DIAMOND ultra targets:        1103
Common targets (overlap):     1043
BLASTP-only targets:          10
DIAMOND-only targets:         60
```

We can clearly see that 1043 out of 1053 targets were common between them, plus 60 different targets that DIAMOND was able to identify but BLATS omitted.

Additionaly, I wrote a script to randomly select specified (265) number of samples from human proteome and run restricted diamond (only 10 targets allowed) command on them. Sample benchmarking results are here and can be also replicated via running entire pipeline.

```sh
DIAMOND Benchmark Summary
==================================================

Configuration:
  Queries: 265
  Iterations: 10
  Sensitivity: --ultra-sensitive

Timing Statistics (seconds):
  Mean:   38.859
  Median: 39.562
  StdDev: 1.759
  Min:    34.947
  Max:    40.540

Alignment Statistics:
  Mean alignments per run: 2296.0
  Mean queries with hits:  265.0
  Hit rate: 100.0%

Individual run times (s): 34.947, 36.404, 38.918, 39.819, 39.580, 39.788, 39.543, 40.540, 39.433, 39.620
```

# Implementation, How to Run
The project is implemented as a simple bash scripts for different purposes:

`fetch_sequence.sh` - fetches SwissProt proteome from UniProt public database, `/data/swissprot.fasta` is an artifact.
`create_dbs.sh` - creates database files both for BLASTP and DIAMOND, using artifact produced in the previous step.
`benchmark_simple.sh` - contains necessary commands to run both BLASTP and DIAMOND on existing single-sequence `query.fasta` file.
`benchmark_diamond.sh` - contains necessary commands to run  DIAMOND on specified number of random samples fasta file.
`select_queries.py` - randomly selects specified number of samples from human proteome.
`pipeline.sh` - wrapper around the above, runs all of them sequentially except simple benchmark.

Usually, you would just run `chmod +x pipeline.sh && ./pipeline.sh` from project directory.

# Used Papers
[BLAST](https://pubmed.ncbi.nlm.nih.gov/2231712/)
[DIAMOND](https://www.semanticscholar.org/paper/Fast-and-sensitive-protein-alignment-using-DIAMOND-Buchfink-Xie/c3380127c45af3833ae5d1d6f8f0856d97838ea5)

