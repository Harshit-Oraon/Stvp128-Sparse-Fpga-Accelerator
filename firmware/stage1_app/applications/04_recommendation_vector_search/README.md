# Application 4: Recommendation Vector Search & Embedding Matcher

## Overview
Large-scale recommendation engines (e.g. Netflix, YouTube, Spotify, Amazon) map users and candidate catalog items into high-dimensional vector embeddings.
To find the most relevant items for a user, the system computes the inner product (unnormalized cosine similarity) between the user query vector $\mathbf{u}$ and every candidate item vector $\mathbf{v}_j$:

$$\text{Similarity}_j = \sum_{d=0}^{63} u_d \times v_{j, d}$$

The item with the highest dot product is ranked #1.

## Why Sparsity Matters Here
User interaction data in real recommendation databases is exceptionally sparse (frequently $>80\%$ zeros):
* A user only rates, watches, or purchases items belonging to a tiny fraction of catalog categories or tags.
* In our test user profile, **50 out of 64 dimensions are zero (78.1% sparsity)**.
* Calculating standard dense dot products wastes memory bandwidth and floating/fixed-point ALU cycles on empty dimensions.
* The FPGA accelerator operates directly on the sparse data, turning off arithmetic activity for 78.1% of the vector length.

## Comparison Summary

| Metric | CPU Software Baseline | FPGA Accelerator (PL @ 50 MHz) | Advantage |
| :--- | :--- | :--- | :--- |
| **Top Recommendation** | "Interstellar Odyssey" (Score: 5070) | "Interstellar Odyssey" (Score: 5070) | **100% Identical Ranking** |
| **Rank #2** | "Cybernetic Warfare 2099" (Score: 4790) | "Cybernetic Warfare 2099" (Score: 4790) | **Identical Score** |
| **Rank #5 (Irrelevant)** | "Romantic Paris Melody" (Score: -3430) | "Romantic Paris Melody" (Score: -3430) | **Identical Score** |
| **Dimension Skipping** | Branch checks slow down CPU loop | Single-cycle operand isolation | **Zero latency penalty** |
| **Throughput Potential** | Limited by CPU ALU count | 64 cycles per vector query in PL | **Deterministic streaming throughput** |

