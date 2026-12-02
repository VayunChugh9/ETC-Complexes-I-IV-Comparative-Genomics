# Align, trim, and build phylogenetic trees

Use final curated sequences from step 04. Tree inspection can reveal contamination or unexpected placements and send a candidate back to step 03. A selected-tree rerun script is included alongside this guide. Trees are a validation branch; the count/heatmap scripts read tables rather than these tree outputs.

The blocks below preserve the original notes exactly, including their code, comments, paths, and line endings. They are independent historical fragments; follow the descriptions rather than executing this entire document.

## Aligner.txt

MUSCLE: FinalHits/*.fasta -> AlignedFinalHits/*.afa.

Source: `../sol_cluster/Aligner.txt` relative to the organized-copy root.

```text
Aligning Blast files
#########################

#!/bin/bash

# Define the source and target directories
source_dir="/home/vchugh1/FinalHits"
target_base_dir="/home/vchugh1/AlignedFinalHits"

# Define the subfolders to match and create target subfolders
complex_folders=("Complex1FinalHits" "Complex2FinalHits" "Complex3FinalHits" "Complex4FinalHits")

# Create the target subdirectories if they don't exist
for complex in "${complex_folders[@]}"; do
    target_subdir="${target_base_dir}/${complex/FinalHits/FinalAligned}"
    if [ ! -d "$target_subdir" ]; then
        mkdir -p "$target_subdir"
    fi
done

# Find and align all .fasta files in the source subdirectories
find "$source_dir" -type f -name "*FinalHits.fasta" | while read -r file; do
    # Extract the base name and determine the correct target subfolder
    base_name=$(basename "$file" "FinalHits.fasta")
    source_subdir=$(dirname "$file")
    complex_prefix=$(basename "$source_subdir")
    target_subdir="${target_base_dir}/${complex_prefix/FinalHits/FinalAligned}"

    # Define the output file name
    output_file="${target_subdir}/${base_name}FinalHits.afa"

    # Run MUSCLE to align the sequences and save the output
    echo "Aligning $file..."
    muscle -in "$file" -out "$output_file" || { echo "MUSCLE failed for $file"; continue; }
    echo "Alignment completed for $file. Output saved to $output_file."
done

echo "All files processed and alignments saved in the corresponding subfolders of $target_base_dir."





```

## Trimmer.txt

ClipKit: .afa -> .afa.clipkit, using -g 0.7 and GNU parallel.

Source: `../sol_cluster/Trimmer.txt` relative to the organized-copy root.

```text
#!/bin/bash

# Define the base directories
source_dir="/home/vchugh1/AlignedFinalHits"
target_dir="/home/vchugh1/TrimmedAligned"
completed_log="/home/vchugh1/TrimmedAligned/completed_files.log"

# Define the subfolders for each complex
complex_folders=("Complex1FinalAligned" "Complex2FinalAligned" "Complex3FinalAligned" "Complex4FinalAligned")

# Create the target directory and subdirectories for each complex
mkdir -p "$target_dir"
for complex in "${complex_folders[@]}"; do
    complex_trimmed_dir="${target_dir}/${complex/FinalAligned/Trimmed}"
    mkdir -p "$complex_trimmed_dir"
done

# Ensure the completed log file exists
touch "$completed_log"

# Function to process a single file
process_file() {
    local file="$1"
    local target_dir="$2"
    local completed_log="$3"

    # Extract the base filename
    local base_name
    base_name=$(basename "$file")
    
    # Define the output file path
    local output_file="${target_dir}/${base_name}.clipkit"
    
    # Skip processing if the file is already completed
    if grep -Fxq "$output_file" "$completed_log"; then
        echo "Skipping $file (already processed)."
        return
    fi

    # Run ClipKit
    echo "Trimming $file..."
    clipkit -g 0.7 "$file" -o "$output_file" && {
        echo "$output_file" >> "$completed_log"
        echo "Trimmed file saved to $output_file."
    } || {
        echo "ClipKit failed for $file"
    }
}

export -f process_file  # Export the function for GNU parallel

# Iterate through each subfolder and process files
for complex in "${complex_folders[@]}"; do
    source_subdir="${source_dir}/${complex}"
    target_subdir="${target_dir}/${complex/FinalAligned/Trimmed}"

    # Check if the source subdirectory exists
    if [ -d "$source_subdir" ]; then
        echo "Processing files in $source_subdir..."
        
        # Find all .afa files and process them in parallel
        find "$source_subdir" -type f -name "*FinalHits.afa" | parallel -j 8 process_file {} "$target_subdir" "$completed_log"
    else
        echo "Directory $source_subdir does not exist. Skipping..."
    fi
done

echo "All files have been processed and saved in $target_dir."

```

## TreeMaker.txt

ASU compute-node notes and SLURM IQ-TREE job, using model selection and 1000 ultrafast bootstrap replicates.

Source: `../sol_cluster/TreeMaker.txt` relative to the organized-copy root.

```text
Compute Node
###########################
srun --partition=general --qos=public --nodes=1 --ntasks=1 --cpus-per-task=8 --mem=16G --time=4:00:00 --pty bash


Iq Tree
########################

#!/bin/bash

#SBATCH -p general
#SBATCH -q public
#SBATCH -N 1
#SBATCH -c 4
#SBATCH --mem=16G
#SBATCH -t 4-20:00:00
#SBATCH -o slurm.%j.out
#SBATCH -e slurm.%j.err
#SBATCH --mail-type=ALL
#SBATCH --mail-user="vchugh1@asu.edu"

module load iq-tree-2.2.2.7-gcc-12.1.0

# Define the input and output directories
input_dir="/home/vchugh1/TrimmedAligned"
output_dir="/home/vchugh1/Trees"

# Define subfolder prefixes
complex_folders=("Complex1" "Complex2" "Complex3" "Complex4")

# Create the output directory and subfolders if they don't exist
mkdir -p "$output_dir"
for complex in "${complex_folders[@]}"; do
    mkdir -p "$output_dir/${complex}Trees"
done

# Create tracking files
completed_trees="completed_trees.txt"
in_progress_trees="in_progress_trees.txt"
touch "$completed_trees" "$in_progress_trees"

# Export SLURM_CPUS_PER_TASK if not already set
export SLURM_CPUS_PER_TASK=${SLURM_CPUS_PER_TASK:-4}

# Function to process a single file
process_tree() {
    local input_file="$1"
    local output_folder="$2"
    local base_name
    base_name=$(basename "$input_file" ".clipkit")
    local output_file="${output_folder}/${base_name}.treefile"

    # Skip if tree already completed
    if grep -Fxq "$output_file" "$completed_trees"; then
        echo "Tree already completed for $input_file. Skipping."
        return
    fi

    # Skip if tree is already in progress
    if grep -Fxq "$output_file" "$in_progress_trees"; then
        echo "Tree is already in progress for $input_file. Skipping."
        return
    fi

    # Mark as in progress
    echo "$output_file" >> "$in_progress_trees"

    # Run IQ-TREE
    iqtree2 -m TEST -s "$input_file" -bb 1000 -wbt -nt ${SLURM_CPUS_PER_TASK}

    # Move the resulting tree file to the correct output folder
    if [[ -f "${base_name}.treefile" ]]; then
        mv "${base_name}.treefile" "$output_file"
        echo "$output_file" >> "$completed_trees"
    fi

    # Remove from in-progress tracking
    sed -i "\|$output_file|d" "$in_progress_trees"
}

# Export the function for parallel execution
export -f process_tree
export completed_trees in_progress_trees

# Process files in parallel
find "$input_dir" -type f -name "*.clipkit" | while read -r file; do
    # Determine the appropriate output folder based on the input folder
    case "$file" in
        *Complex1Trimmed*) output_folder="$output_dir/Complex1Trees" ;;
        *Complex2Trimmed*) output_folder="$output_dir/Complex2Trees" ;;
        *Complex3Trimmed*) output_folder="$output_dir/Complex3Trees" ;;
        *Complex4Trimmed*) output_folder="$output_dir/Complex4Trees" ;;
        *) echo "Unknown subfolder for file $file. Skipping."; continue ;;
    esac

    # Process up to 4 files in parallel with a semaphore timeout
    sem --semaphoretimeout 300 -j 4 process_tree "$file" "$output_folder"
done

# Wait for all parallel jobs to complete
sem --wait

echo "All tree-building jobs completed."

```

