# Run from the ETC project root. Original code is preserved in archive/original_ETC_2026-12-01.zip.
## Organism-level Subunit Count Analysis
## Creates a datatable showing core, accessory, and assembly subunit counts per organism
## Based on the analysis approach from heatmap.R
############################################################

library(tidyverse)
library(readr)

## ---------- USER SETTINGS ----------
# Data sources for different complexes (same as heatmap.R)
complex1_csv <- "data/hit_tables/Complex I Organized Final Hits.xlsx - Worksheet (2).csv"
complex2_csv <- "data/hit_tables/Complex II Organized Final Hits.xlsx - Sheet (1).csv"
complex3_csv <- "data/hit_tables/Complex III Organized Final Hits.xlsx - Sheet (1).csv"
complex4_csv <- "data/hit_tables/Complex IV Organized Final Hits.xlsx - Sheet (1).csv"

ignored_gp <- c("Anaeramoebidae", "Barthelona", "Breviates",
                "Fornicata", "Parabasalia", "Preaxostyla")

output_prefix <- "data/counts_and_correlations/organism_subunit_counts"  # Will create 4 files: Complex_I.csv, etc.
## -----------------------------------

## Hit helper function (same as heatmap.R)
is_hit <- \(x) ifelse(!is.na(x) & str_starts(x, ">"), 1L, 0L)

## Define subunit classifications by type and complex
subunit_classifications <- list(
  # Complex I
  "Complex I" = list(
    core = c("NAD1", "NAD2", "NAD3", "NAD4", "NAD4L", "NAD5", "NAD6", 
             "NAD7", "NAD8", "NAD9", "NAD10", "NAD11", "NDUFV1", "NDUFV2"),
    accessory = c("NDUFA12", "NDUFS4", "NDUFS6", "NDUFAB1", "NDUFA1", "NDUFA2", 
                  "NDUFA5", "NDUFA6", "NDUFA8", "NDUFA9", "NDUFA13", "NDUFB3", 
                  "NDUFB7", "NDUFB9", "NDUFB10", "NDUFB11", "NDUFS5", "NDUFA3", 
                  "NDUFA7", "NDUFB2", "NDUFB8", "NUXM", "NUUM",
                  # Include scattered accessory subunits as accessory
                  "NDUFA11", "NDUFA10", "NDUFB1", "NDUFB4", "NDUFB5", "NDUFB6", 
                  "NDUFC1", "NDUFC2", "NDUFV3"),
    assembly = c("NADNUBPL", "NADNDUFAF2", "NADNDUFAF3", "NADNDUFAF5", 
                 "NADNDUFAF6", "NADNDUFAF7", "NADNDUFAF8", "NADNDUFAF1", 
                 "NADFOXRED1", "NADAIF",
                 # Include scattered assembly subunits as assembly
                 "NADNDUFAF4", "NADTIMMDC1", "NADACAD9", "NADTMEM186", 
                 "NADDMAC1", "NADECSIT", "NADTMEM126B"),
    csv_path = complex1_csv
  ),
  
  # Complex II
  "Complex II" = list(
    core = c("SDH1", "SDH2", "SDH3", "SDH4"),
    accessory = c("SDH5", "SDH6", "SDH7", "SDH8"),  # All scattered = accessory
    assembly = c("SDHAF1", "SDHAF2", "SDHAF3", "SDHAF4"),  # All conserved = assembly
    csv_path = complex2_csv
  ),
  
  # Complex III
  "Complex III" = list(
    core = c("QCR3", "QCR4", "QCR5"),
    accessory = c("QCR1", "QCR2", "QCR6", "QCR7", "QCR8", "QCR9",
                  # Include scattered accessory as accessory
                  "QCR10"),
    assembly = c("CBP3", "LYRM7", "BCS1", "COQ8",
                 # Include scattered assembly as assembly
                 "CBP6", "CBP4", "UQCC3", "CBP1", "CBP2", "CBS1", "CBS2", 
                 "TTC19", "CCMA", "CCMB", "CCMC", "CCMD", "CCME", "CCMF", 
                 "CCMG", "CCMH", "CCMI"),
    csv_path = complex3_csv
  ),
  
  # Complex IV
  "Complex IV" = list(
    core = c("COX1", "COX2", "COX3"),
    accessory = c("COX4", "COX5B", "COX6A", "COX6B",
                  # Include scattered accessory as accessory
                  "COX5A", "COX6C", "COX5C", "COX7A", "COX7B", "COX7C", "COX8"),
    assembly = c("COXFA4", "CMC1", "CMC2", "COA4", "COA5", "COA6", "COX10", 
                 "COX11", "COX15", "COX16", "COX17", "COX18", "OXA1", "COX19", 
                 "COX20", "COX23", "PET100", "PET117", "TACO1", "SCO1", "SURF1",
                 # Include scattered assembly as assembly
                 "COA1", "COA3", "COA7", "COA2", "COX14", "FASTKD2", "SCO2"),
    csv_path = complex4_csv
  )
)

## Function to count subunits for each organism
count_organism_subunits <- function(complex_name, classification) {
  csv_path <- classification$csv_path
  core_subunits <- classification$core
  accessory_subunits <- classification$accessory
  assembly_subunits <- classification$assembly
  
  # Read the spreadsheet
  data_df <- read_csv(csv_path, show_col_types = FALSE) |>
    select(-A, -MG) |>
    filter(!Group %in% ignored_gp)
  
  # Get all subunit columns that exist in the data
  all_subunits <- c(core_subunits, accessory_subunits, assembly_subunits)
  existing_subunits <- intersect(all_subunits, colnames(data_df))
  existing_core <- intersect(core_subunits, colnames(data_df))
  existing_accessory <- intersect(accessory_subunits, colnames(data_df))
  existing_assembly <- intersect(assembly_subunits, colnames(data_df))
  
  if(length(existing_subunits) == 0) {
    cat("Warning: No subunits found for", complex_name, "\n")
    return(NULL)
  }
  
  # Count hits for each organism (preserve original order)
  organism_counts <- data_df |>
    mutate(
      original_order = row_number(),  # Preserve original order
      across(all_of(existing_subunits), is_hit)
    ) |>
    rowwise() |>
    mutate(
      core_count = sum(c_across(all_of(existing_core)), na.rm = TRUE),
      accessory_count = sum(c_across(all_of(existing_accessory)), na.rm = TRUE),
      assembly_count = sum(c_across(all_of(existing_assembly)), na.rm = TRUE),
      complex = complex_name
    ) |>
    ungroup() |>
    select(supergroup = Group, species = Organism, 
           core_count, accessory_count, assembly_count, original_order) |>
    arrange(original_order) |>  # Maintain original spreadsheet order
    select(-original_order)  # Remove the ordering column
  
  return(organism_counts)
}

## Process each complex separately and create individual CSV files
cat("Processing organism subunit counts...\n")

for(complex_name in names(subunit_classifications)) {
  cat("Processing", complex_name, "...\n")
  classification <- subunit_classifications[[complex_name]]
  result <- count_organism_subunits(complex_name, classification)
  
  if(!is.null(result)) {
    # Create filename for this complex
    safe_complex_name <- gsub(" ", "_", complex_name)
    output_file <- paste0(output_prefix, "_", safe_complex_name, ".csv")
    
    # Export to CSV
    write_csv(result, output_file)
    cat("Results for", complex_name, "saved to:", output_file, "\n")
    
    # Show sample of results for this complex
    cat("First 5 rows for", complex_name, ":\n")
    print(head(result, 5))
    
    # Show statistics for this complex
    cat("\n--- Statistics for", complex_name, "---\n")
    cat("Total organisms:", nrow(result), "\n")
    cat("Supergroups:", length(unique(result$supergroup)), "\n")
    cat("Mean core count:", round(mean(result$core_count), 2), "\n")
    cat("Mean accessory count:", round(mean(result$accessory_count), 2), "\n")
    cat("Mean assembly count:", round(mean(result$assembly_count), 2), "\n")
    cat("Max core count:", max(result$core_count), "\n")
    cat("Max accessory count:", max(result$accessory_count), "\n")
    cat("Max assembly count:", max(result$assembly_count), "\n")
    
    # Check if Metazoans appear first (as requested check)
    first_supergroup <- result$supergroup[1]
    cat("First supergroup in file:", first_supergroup, 
        ifelse(first_supergroup == "Metazoans", "(✓ Metazoans first as expected)", ""), "\n")
    cat("\n")
    
  } else {
    cat("Warning: No data could be processed for", complex_name, "\n")
  }
}

cat("\nAnalysis complete!\n")