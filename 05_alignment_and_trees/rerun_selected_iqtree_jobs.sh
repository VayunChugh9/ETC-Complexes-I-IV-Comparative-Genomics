#!/bin/bash

#SBATCH -p general
#SBATCH -q public
#SBATCH -N 1
#SBATCH -c 4
#SBATCH --mem=10G
#SBATCH -t 4-20:00:00
#SBATCH -o slurm.%j.out
#SBATCH -e slurm.%j.err
#SBATCH --mail-type=ALL
#SBATCH --mail-user="vchugh1@asu.edu"

module load iq-tree-2.2.2.7-gcc-12.1.0

# Define the input and output directories
input_dir="/home/vchugh1/TrimmedAligned/Complex1Trimmed"
output_dir="/home/vchugh1/Trees/Complex1Trees"

# Create the output directory if it doesn't exist
mkdir -p "$output_dir"

# Create tracking files
completed_trees="completed_trees.txt"
in_progress_trees="in_progress_trees.txt"
touch "$completed_trees" "$in_progress_trees"

# Set SLURM_CPUS_PER_TASK if not already set
export SLURM_CPUS_PER_TASK=4

# Define the specific files to process
target_files=(
    "$input_dir/NAD1FinalHits.afa.clipkit"
        )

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

    # Run IQ-TREE with output directed to the correct folder
    iqtree2 -m TEST -s "$input_file" -bb 1000 -wbt -nt ${SLURM_CPUS_PER_TASK} -pre "$output_folder/${base_name}"

    # Verify that the tree file was created
    if [[ -f "$output_folder/${base_name}.treefile" ]]; then
        echo "$output_file" >> "$completed_trees"
    else
        echo "Error: No tree file generated for $input_file!"
        exit 1
    fi

    # Remove from in-progress tracking
    sed -i "\|$output_file|d" "$in_progress_trees"
}

# Process the specified files
for file in "${target_files[@]}"; do
    if [[ -f "$file" ]]; then
        process_tree "$file" "$output_dir"
    else
        echo "File $file not found! Skipping."
    fi
done

echo "Tree-building completed for specified core Complex 1 subunits."
