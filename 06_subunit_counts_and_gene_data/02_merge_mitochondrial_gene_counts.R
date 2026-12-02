# Run from the ETC project root. Original code is preserved in archive/original_ETC_2026-12-01.zip.
#!/usr/bin/env Rscript

# Script to merge mitochondrial gene counts with subunit counts for each complex
# Combines data from organism_subunit_counts_Complex_*.csv with mito gene data

library(tidyverse)

# Read the mitochondrial gene data
cat("Reading mitochondrial gene data...\n")
mito_data <- read.csv("data/hit_tables/Organism Mito Gene Counts - Sheet1.csv", 
                     stringsAsFactors = FALSE)

# Clean up column names and data
colnames(mito_data) <- c("Group", "species", "total_mt_genes", "total_mt_protein_coding", 
                        "total_nuclear_genes", "Proteome_entries")

# Clean up species names for matching (remove extra spaces, etc.)
mito_data$species <- str_trim(mito_data$species)

# Function to merge mito data with subunit counts for a specific complex
merge_complex_data <- function(complex_name) {
  cat(paste("Processing", complex_name, "...\n"))
  
  # Read the subunit counts data
  subunit_file <- paste0("data/counts_and_correlations/organism_subunit_counts_", complex_name, ".csv")
  subunit_data <- read.csv(subunit_file, stringsAsFactors = FALSE)
  
  # Clean up species names for matching
  subunit_data$species <- str_trim(subunit_data$species)
  
  # Merge the data based on species name
  merged_data <- mito_data %>%
    left_join(subunit_data %>% select(species, core_count, accessory_count, assembly_count), 
              by = "species")
  
  # Fill NA values with 0 for organisms not found in subunit data
  merged_data$core_count[is.na(merged_data$core_count)] <- 0
  merged_data$accessory_count[is.na(merged_data$accessory_count)] <- 0
  merged_data$assembly_count[is.na(merged_data$assembly_count)] <- 0
  
  # Reorder columns as requested
  final_data <- merged_data %>%
    select(Group, species, total_mt_genes, total_mt_protein_coding, 
           total_nuclear_genes, Proteome_entries, core_count, accessory_count, assembly_count)
  
  # Write output file
  output_file <- paste0("data/counts_and_correlations/mito_genes_", complex_name, "_combined.csv")
  write.csv(final_data, output_file, row.names = FALSE)
  
  cat(paste("Created", output_file, "with", nrow(final_data), "organisms\n"))
  
  # Show some statistics
  matched_organisms <- sum(!is.na(merged_data$core_count) & 
                          merged_data$core_count > 0 | 
                          merged_data$accessory_count > 0 | 
                          merged_data$assembly_count > 0)
  cat(paste("  -", matched_organisms, "organisms had subunit data\n"))
  cat(paste("  -", nrow(final_data) - matched_organisms, "organisms had no subunit data (filled with 0s)\n"))
  
  return(final_data)
}

# Process all four complexes
complexes <- c("Complex_I", "Complex_II", "Complex_III", "Complex_IV")

results <- list()
for(complex in complexes) {
  results[[complex]] <- merge_complex_data(complex)
}

cat("\nMerging complete! Created 4 combined files:\n")
for(complex in complexes) {
  cat(paste("- mito_genes_", complex, "_combined.csv\n", sep=""))
}

# Show summary of first few rows of each file for verification
cat("\nSample of data from each combined file:\n")
for(complex in complexes) {
  cat(paste("\n", complex, ":\n"))
  print(head(results[[complex]], 3))
}