# ETC Complexes I-IV Comparative Genomics

## Steps

1. Import proteome sequences as FASTA files.
2. Make a BLAST database with `makeblastdb -parse_seqids -in proteome.fasta -dbtype prot -out proteome.fasta`.
3. Run BLAST searches and collect the best hits for each organism.
4. Check hits with reciprocal searches and remove contamination.
5. Align the accepted sequences and build HMM profiles.
6. Add the profiles to the HMMER search folders and run searches to retrieve full sequences.
7. Select the top HMMER hit for each organism. Parse organism names from the FASTA headers, including EukProt and non-eukaryotic IDs.
8. Make a spreadsheet of top hits by organism and subunit, combining BLAST and HMMER results.
9. Perform reciprocal searches to check the new hits for contamination. Mark contaminated sequences in red on the spreadsheets.
10. Create final spreadsheets removing the contaminated sequences marked in red.
11. Export the final spreadsheets as CSV files and extract the selected sequences for each subunit.
12. Add the new hits to the final-hit files so each subunit has one combined sequence collection.
13. Align the final sequences with MUSCLE and save them in the `AlignedFinalHits` subfolders.
14. Trim the aligned files with ClipKit.
15. Make phylogenetic trees with IQ-TREE and inspect the results.
16. Count core, accessory, and assembly subunits for each organism, then merge the mitochondrial gene counts.
17. Make heatmaps, correlation plots, and tree PDFs.

## Where to find things

| Folder | Contents |
| --- | --- |
| [01_blast_search](01_blast_search) | Database preparation, BLAST searches, and hit collection. |
| [02_hmmer_search](02_hmmer_search) | HMM profiles, HMMER searches, and sequence retrieval. |
| [03_hit_tables_and_curation](03_hit_tables_and_curation) | Hit spreadsheets, BLAST/HMMER table merging, contamination removal, and organism ordering. |
| [04_final_sequence_collection](04_final_sequence_collection) | Extracting approved sequences and retrieving NCBI accessions. |
| [05_alignment_and_trees](05_alignment_and_trees) | MUSCLE alignment, ClipKit trimming, and IQ-TREE commands. |
| [06_subunit_counts_and_gene_data](06_subunit_counts_and_gene_data) | Subunit counts and mitochondrial gene-count merging. Run `01` before `02`. |
| [plotting](plotting) | Heatmaps, chord diagrams, correlation plots, and tree PDFs. |
| [misc](misc) | Duplicate checks, table comparisons, and alternative commands. |
| [reference_lists](reference_lists) | Organism IDs, supergroups, proteome filenames, and subunit lists. |

## Data paths

- `data/hit_tables`: source spreadsheets and CSV exports.
- `data/sequences_hmms_and_trees`: FASTA sequences, HMM profiles, alignments, and trees.
- `data/counts_and_correlations`: subunit counts and combined analysis tables.
- `figures`: saved plots and PDFs.

Run R scripts from the project root.

The plotting folder includes a standard LECA heatmap and a version with inferred mitochondrial hits marked `M`. Use the CSV or Excel table merger depending on the file format.

