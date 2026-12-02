# HMM profiles, search, and hit collection

Requires aligned validated seed hits and searchable proteomes. The profile-generation and search sections are separate programs, not a single run-all script. HMMER reports use -E 0.01 and --domE 0.01. Check candidate identities by reciprocal search before final acceptance.

The blocks below preserve the original notes exactly, including their code, comments, paths, and line endings. They are independent historical fragments; follow the descriptions rather than executing this entire document.

## Hmmer_Commands.txt

Two separate programs: build/distribute profiles from existing .afa alignments; then hmmsearch and retrieve full hit sequences with blastdbcmd.

Source: `../sol_cluster/Hmmer_Commands.txt` relative to the organized-copy root.

```text
Hmmer profile maker:
#############################

#!/bin/bash

# Define the path to the AlignedHits folder
aligned_hits_folder="/home/vchugh1/AlignedHits"

# Temporary directory for storing HMM files before distribution
temp_hmm_dir=$(mktemp -d)

# Navigate to the AlignedHits folder
cd "$aligned_hits_folder" || exit

# Check if there are .afa files to process
if [ -z "$(ls *.afa 2>/dev/null)" ]; then
    echo "No .afa files found in $aligned_hits_folder."
    exit 1
fi

# Generate HMM profiles and temporarily store them
for file in *.afa; do
    base_name=$(basename "$file" ".afa")
    # Use hmmbuild to create an HMM profile and store it in the temporary directory
    hmmbuild "$temp_hmm_dir/${base_name}.hmm" "$file" || { echo "hmmbuild failed for $file"; continue; }
done

# Ensure .hmm files were created
if [ -z "$(ls "$temp_hmm_dir"/*.hmm 2>/dev/null)" ]; then
    echo "No .hmm files were created."
    exit 1
fi

# Distribute HMM files to every HMMERsearches subfolder, replacing existing files with the same name
find /home/vchugh1 -type d -name "HMMERsearches" -exec bash -c '
for hmm_file in '"$temp_hmm_dir"'/*.hmm; do
    target_file="$0/$(basename "$hmm_file")"
    if [ -f "$target_file" ]; then
        rm "$target_file" # Delete the existing file
    fi
    cp "$hmm_file" "$target_file"
done
' {} \;

# Clean up: Remove the temporary directory and its contents
rm -r "$temp_hmm_dir"

echo "HMM profiles have been generated and distributed."

HMMER SEARCH:
################################


#!/bin/bash

# Get the current directory
current_dir=$(pwd)

# Function to find the database name by navigating up to the "HMMERsearches" directory
function find_database {
    local dir=$1
    while [[ $dir != "/" ]]; do
        if [[ $(basename "$dir") == "HMMERsearches" ]]; then
            # Get parent directory of HMMERsearches
            local parent_dir=$(dirname "$dir")
            local db_name=$(basename "$parent_dir")
            echo "${parent_dir}/${db_name}DB.fasta"
            return
        fi
        dir=$(dirname "$dir")
    done
    echo ""
}

# Determine the database file path using the function
database=$(find_database "$current_dir")
if [[ -z $database ]]; then
    echo "Database file not found."
    exit 1
fi

# Define the directory where the HMM search results will be stored
results_dir="$current_dir"

# Ensure the results directory exists
mkdir -p "$results_dir"

# Perform HMMER search for each .hmm file in the current directory
for hmm_file in *.hmm; do
    base_name=$(basename "$hmm_file" .hmm)
    tbl_output="${results_dir}/${base_name}hmmerHits.tbl"
    full_seq_output="${results_dir}/${base_name}hmmerFullSequences.fasta"

    # Run hmmsearch
    echo "Running HMMER search for $hmm_file..."
    hmmsearch --cpu 16 -E 0.01 --domE 0.01 --tblout "$tbl_output" "$hmm_file" "$database"

    # Extract unique sequence IDs from the HMMER output
    echo "Extracting unique sequence IDs..."
    awk '{if ($1 !~ /^#/ && $1 != "") print $1}' "$tbl_output" | sort -u > unique_ids.txt

    # Retrieve full sequences for each unique ID
    echo "Retrieving full sequences for hits in $tbl_output..."
    if [[ -f "$full_seq_output" ]]; then
        rm "$full_seq_output"  # Explicitly remove existing file if present
    fi
    while read -r id; do
        # Skip empty lines or lines that do not represent valid sequence IDs
        if [[ -z "$id" || "$id" =~ ^# ]]; then
            continue
        fi
        # Attempt to retrieve the sequence from the database
        blastdbcmd -db "$database" -entry "$id" >> "$full_seq_output" 2>/dev/null
    done < unique_ids.txt

    echo "Full sequences retrieved for $base_name. Output is in $full_seq_output."
done

# Cleanup
rm unique_ids.txt

echo "HMMER searches and sequence retrieval completed."









```

## HmmerFinalSequences.txt

Keep the first encountered hit per parsed organism and extract it from the full-sequence FASTA. This assumes a suitable hit order and header format.

Source: `../sol_cluster/HmmerFinalSequences.txt` relative to the organized-copy root.

```text
#!/bin/bash

# Loop through each .tbl file in the current directory
for tbl_file in *.tbl; do
    echo "Processing $tbl_file..."

    # Extract the base name, e.g., COX1 from COX1hmmerHits.tbl
    base_name=$(echo "$tbl_file" | sed 's/hmmerHits.tbl//')

    # Prepare the final full sequences file name
    final_full_sequences_file="${base_name}hmmerFinalFullSequences.fasta"

    # Initialize an empty file for the final sequences
    > "$final_full_sequences_file"

    # Initialize an associative array to track the first occurrence of each organism
    declare -A firstHitForOrganism

    # Reset temporary file for sequence IDs
    temp_ids_file="temp_ids_${base_name}.txt"
    > "$temp_ids_file"

    # Process the .tbl file
    while read -r line; do
        # Skip header lines
        if [[ "$line" =~ ^# ]]; then
            continue
        fi

        # Extract the sequence ID (assuming it's the first column)
        seq_id=$(echo "$line" | awk '{print $1}')

        # Extract organism name from sequence ID
        organism_name=$(echo "$seq_id" | awk -F'_' '{for(i=2; i<NF-1; i++) printf $i " "; print $(NF-1)}')

        # Check if this is the first hit for the organism
        if [ -z "${firstHitForOrganism[$organism_name]}" ]; then
            # Mark this hit as the first for the organism
            firstHitForOrganism["$organism_name"]=1

            # Append the sequence ID to a temporary file
            echo "$seq_id" >> "$temp_ids_file"
        fi
    done < "$tbl_file"

    # Retrieve the full sequence for each unique best hit
    while IFS= read -r id; do
        # Extract and append the sequence to the final file
        awk -v id="$id" 'BEGIN {printSeq=0} /^>/{printSeq=0} $0 ~ id {printSeq=1} printSeq' "${base_name}hmmerFullSequences.fasta" >> "$final_full_sequences_file"
    done < "$temp_ids_file"

    echo "Completed processing for $tbl_file. Best sequences are in $final_full_sequences_file."

    # Cleanup for the current .tbl file
    rm "$temp_ids_file"
    unset firstHitForOrganism
done

echo "All processing completed."

```

## HmmerAllOrganismCollector.txt

Collect selected organism hits across search folders. The copied configuration is for Complex II.

Source: `../sol_cluster/HmmerAllOrganismCollector.txt` relative to the organized-copy root.

```text
#!/bin/bash

# Directory where aggregated files will be stored
target_directory="/home/vchugh1/HmmerAllOrganismHits/Hmmer Complex 2/"

# Create the target directory if it doesn't exist
mkdir -p "$target_directory"

# Find all hmmerFinalFullSequences.fasta files in "Complex 2" directories and process them
find /home/vchugh1/ -type d -name "Complex 2" -exec find {} -type f -name '*hmmerFinalFullSequences.fasta' \; | while read -r file; do
    # Extract the subunit name from the file path
    subunit_name=$(echo "$file" | awk -F'/' '{print $(NF)}' | sed 's/hmmerFinalFullSequences.fasta//')
    
    # Define the target file path
    target_file="$target_directory/${subunit_name}hmmerAllOrganismHits.fasta"
    
    # Append the sequences from the current file to the target file
    cat "$file" >> "$target_file"
done

# Feedback to user
echo "All sequences have been aggregated into $target_directory."

```

## FullCollecter.txt

Collect all HMMER full-hit sequences for later approved-accession extraction; this is a parallel all-hit branch, not another filtering pass.

Source: `../sol_cluster/FullCollecter.txt` relative to the organized-copy root.

```text
#!/bin/bash

# Directory where aggregated files will be stored
target_directory="/home/vchugh1/FullSequences"

# Create the target directory if it doesn't exist
mkdir -p "$target_directory"

# Find all hmmerFullSequences.fasta files and process them
find /home/vchugh1/ -type f -name '*hmmerFullSequences.fasta' | while read -r file; do
    # Extract the subunit name from the file path
    subunit_name=$(echo "$file" | awk -F'/' '{print $(NF)}' | sed 's/hmmerFullSequences.fasta//')
    
    # Define the target file path
    target_file="$target_directory/${subunit_name}Full.fasta"
    
    # Append the sequences from the current file to the target file
    cat "$file" >> "$target_file"
done

# Feedback to user
echo "All hmmer sequences have been aggregated into $target_directory."

```

