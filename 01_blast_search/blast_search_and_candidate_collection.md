# BLAST search and candidate collection

Start with proteome FASTAs and reference subunit queries. Review reciprocal hits and create an initial alignment of accepted candidates before building HMM profiles in step 02. The recovered final-hit aligner in step 05 targets later curated files; it is not a ready-made pre-HMM alignment runner.

The blocks below preserve the original notes exactly, including their code, comments, paths, and line endings. They are independent historical fragments; follow the descriptions rather than executing this entire document.

## BLAST_Commands.txt

Database preparation, BLASTP search, and all-hit sequence retrieval. The source notes show a permissive search cutoff of 10.

Source: `../sol_cluster/BLAST_Commands.txt` relative to the organized-copy root.

```text
blastp -num_threads 1 -word_size 3 -evalue 10 -query COX1_Query.fa -db AmoebozoaDB.fasta -max_target_seqs 5 -out COX1Hits.out

makeblastdb -parse_seqids -in AmoebozoaDB.fasta  -dbtype prot -out AmoebozoaDB.fasta



###########################
tabular method:

#!/bin/bash

# Get the current directory name and construct the database name
current_folder=$(basename "$(pwd)")
database_name="${current_folder}DB.fasta"

for i in *.fa; do
    echo "Processing $i..."
    base_name=$(basename "$i" "_Query.fa") # Extracts the base name without the '_Query.fa' part
    out_file="${base_name}Hits.out" # Constructs the output file name
    identifiers_file="${base_name}identifiers.txt" # Constructs the identifiers file name
    full_sequence_file="${base_name}FullSequenceHits.fasta" # Constructs the full sequence file name

    # Run blastp with -outfmt 6
    echo "Running BLASTP for $base_name..."
    blastp -num_threads 1 -word_size 3 -evalue 10 -query "$i" -db "$database_name" -outfmt 6 -max_target_seqs 100 -out "$out_file"
    echo "BLASTP completed for $base_name."

    # Extract subject sequence IDs (second column) from the BLAST output
    echo "Extracting subject sequence IDs from $out_file..."
    cut -f 2 "$out_file" > "$identifiers_file"
    echo "Subject sequence IDs extracted."

    # Retrieve full sequences
    echo "Retrieving full sequences for $base_name..."
    while read id; do
        blastdbcmd -db "$database_name" -entry "$id"
    done < "$identifiers_file" > "$full_sequence_file"
    echo "Full sequences retrieved for $base_name."

    echo "Processing completed for $base_name."
done

echo "All files processed. Workflow completed."




```

## Blast commands.txt

Short alternative for one query using tabular BLAST and blastdbcmd.

Source: `../sol_cluster/Blast commands.txt` relative to the organized-copy root.

```text
Blast commands:

blastp -num_threads 1 -word_size 3 -evalue 10 -query Query.txt -db CRUM.fasta -outfmt 6  -max_target_seqs 100 -out query.out

cut -f 2 < query.out > query.out2

blastdbcmd -dbtype prot -db CRUM.fasta -entry_batch query.out2 -out query.out2.faa
```

## BLASTFinalSequences.txt

Select the lowest-e-value candidate per parsed organism, at e-value <= 0.01, then extract full sequences.

Source: `../sol_cluster/BLASTFinalSequences.txt` relative to the organized-copy root.

```text
#!/bin/bash

# Define e-value threshold
evalue_threshold=0.01

# Loop through each Hits.out file
for hits_out in *Hits.out; do
    echo "Processing $hits_out..."
    
    # Extract the base name, e.g., COX1 from COX1Hits.out
    base_name=$(echo "$hits_out" | sed 's/Hits.out//')
    
    # Prepare the final full sequences file name
    final_full_sequences_file="${base_name}FinalFullSequences.fasta"
    
    # Check if the final full sequences file already exists, clear its contents if it does
    if [ -f "$final_full_sequences_file" ]; then
        echo "Clearing contents of $final_full_sequences_file..."
        > "$final_full_sequences_file"
    fi
    
    # Process the Hits.out file
    awk -v threshold="$evalue_threshold" 'BEGIN{FS="\t"} {
        # Extract organism name
        split($2, parts, "_");
        organismName = parts[2];
        for(i = 3; i < length(parts)-1; i++) {
            organismName = organismName" "parts[i];
        }
        
        # Check e-value and update the best hit for each organism
        if ($11 <= threshold) {
            if (!(organismName in bestEValue) || bestEValue[organismName] > $11) {
                bestEValue[organismName] = $11;
                bestHit[organismName] = $2;
            }
        }
    } END {
        for (organism in bestHit) {
            print bestHit[organism];
        }
    }' "$hits_out" > unique_identifiers.txt
    
    # Retrieve the full sequence for each unique best hit
    while IFS= read -r id; do
        awk -v id="$id" 'BEGIN {printSeq=0} /^>/{printSeq=0} $0 ~ id {printSeq=1} printSeq' "${base_name}FullSequenceHits.fasta" >> "$final_full_sequences_file"
    done < unique_identifiers.txt
    
    echo "Completed processing for $hits_out. Best sequences are in $final_full_sequences_file."
done

echo "All processing completed."

# Clean up temporary files
rm unique_identifiers.txt

```

## BLASTAllOranganismCollector.txt

Aggregate selected BLAST FASTAs across organism groups into per-subunit AllOrganismHits files. This appends to outputs.

Source: `../sol_cluster/BLASTAllOranganismCollector.txt` relative to the organized-copy root.

```text
#!/bin/bash

# Directory where aggregated files will be stored
target_directory="/home/vchugh1/BlastAllOrganismHits"

# Create the target directory if it doesn't exist
mkdir -p "$target_directory"

# Find all FinalFullSequences.fasta files that do not include 'hmmer' in their names and process them
find /home/vchugh1/ -type f -name '*FinalFullSequences.fasta' ! -name '*hmmerFinalFullSequences.fasta' | while read -r file; do
    # Extract the COX name from the file path
    cox_name=$(echo "$file" | awk -F'/' '{print $(NF)}' | sed 's/FinalFullSequences.fasta//')
    
    # Define the target file path
    target_file="$target_directory/${cox_name}AllOrganismHits.fasta"
    
    # Append the sequences from the current file to the target file
    cat "$file" >> "$target_file"
done

# Feedback to user
echo "All COX sequences have been aggregated into $target_directory."

```

