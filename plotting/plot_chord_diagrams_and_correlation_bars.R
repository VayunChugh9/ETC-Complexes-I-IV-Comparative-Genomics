# Run from the ETC project root. Original code is preserved in archive/original_ETC_2026-12-01.zip.
#!/usr/bin/env Rscript

# Fixed script for creating readable chord diagrams
library(tidyverse)
library(circlize)

# Function to create simple, readable chord diagram
create_readable_chord_diagram <- function(chord_data, complex_name) {
  cat(paste("Creating readable chord diagram for", complex_name, "...\n"))
  
  # Create better column names
  nice_names <- c("Mt Genes", "Mt Proteins", "Nuclear Genes", 
                  "Core", "Accessory", "Assembly")
  
  colnames(chord_data$matrix) <- nice_names
  rownames(chord_data$matrix) <- nice_names
  
  # Set up colors
  colors <- c("#FF6B6B", "#4ECDC4", "#45B7D1", "#96CEB4", "#FFEAA7", "#DDA0DD")
  names(colors) <- nice_names
  
  # Create image
  png(paste0("figures/readable_chord_", complex_name, ".png"), 
      width = 1000, height = 1000, res = 150)
  
  # Set up parameters for better labeling
  circos.par(
    start.degree = 90,
    gap.degree = 6,
    track.margin = c(0.01, 0.01)
  )
  
  # Create chord diagram
  chordDiagram(
    chord_data$matrix,
    grid.col = colors,
    transparency = 0.3,
    directional = FALSE,
    order = nice_names,
    annotationTrack = "grid",
    preAllocateTracks = list(track.height = max(strwidth(nice_names)))
  )
  
  # Add labels in a separate track
  circos.track(track.index = 1, panel.fun = function(x, y) {
    circos.text(CELL_META$xcenter, CELL_META$ylim[1], 
                CELL_META$sector.index, 
                facing = "clockwise", niceFacing = TRUE, 
                adj = c(0, 0.5), cex = 1.1, font = 2)
  }, bg.border = NA)
  
  # Add title
  title(main = paste("Correlations:", gsub("_", " ", complex_name)), 
        cex.main = 1.3, font.main = 2)
  
  dev.off()
  circos.clear()
  
  cat(paste("Saved readable_chord_", complex_name, ".png\n"))
}

# Alternative: Create simple bar plots showing correlations
create_correlation_barplot <- function(chord_data, complex_name) {
  cat(paste("Creating correlation bar plot for", complex_name, "...\n"))
  
  # Extract upper triangle of correlation matrix
  correlation_matrix <- chord_data$matrix
  nice_names <- c("Mt Genes", "Mt Proteins", "Nuclear Genes", 
                  "Core", "Accessory", "Assembly")
  
  colnames(correlation_matrix) <- nice_names
  rownames(correlation_matrix) <- nice_names
  
  # Get all pairwise correlations
  correlations <- c()
  pairs <- c()
  
  for(i in 1:(nrow(correlation_matrix)-1)) {
    for(j in (i+1):ncol(correlation_matrix)) {
      correlations <- c(correlations, correlation_matrix[i,j])
      pairs <- c(pairs, paste(rownames(correlation_matrix)[i], "vs", 
                             colnames(correlation_matrix)[j]))
    }
  }
  
  # Create data frame
  corr_df <- data.frame(
    Pair = pairs,
    Correlation = correlations
  ) %>%
    arrange(desc(Correlation))
  
  # Create bar plot
  p <- ggplot(corr_df, aes(x = reorder(Pair, Correlation), y = Correlation)) +
    geom_bar(stat = "identity", fill = "#4ECDC4", alpha = 0.8) +
    coord_flip() +
    theme_minimal() +
    theme(
      axis.text.y = element_text(size = 10),
      plot.title = element_text(hjust = 0.5, size = 14, face = "bold")
    ) +
    labs(
      title = paste("Variable Correlations:", gsub("_", " ", complex_name)),
      x = "Variable Pairs",
      y = "Correlation Strength"
    )
  
  ggsave(paste0("figures/correlation_bars_", complex_name, ".png"), 
         plot = p, width = 12, height = 8, dpi = 200)
  
  cat(paste("Saved correlation_bars_", complex_name, ".png\n"))
  
  return(corr_df)
}

# Process all complexes
complexes <- c("Complex_I", "Complex_II", "Complex_III", "Complex_IV")
all_correlations <- list()

for(complex in complexes) {
  # Read data
  chord_file <- paste0("data/counts_and_correlations/chord_data_", complex, ".csv")
  data <- read.csv(chord_file, stringsAsFactors = FALSE)
  
  # Create correlation matrix
  scaled_cols <- c("total_mt_genes_scaled", "total_mt_protein_coding_scaled", 
                   "total_nuclear_genes_scaled", "core_count_scaled", 
                   "accessory_count_scaled", "assembly_count_scaled")
  
  correlation_matrix <- cor(data[scaled_cols], use = "complete.obs")
  correlation_matrix <- abs(correlation_matrix) * 100
  diag(correlation_matrix) <- 0
  
  chord_data <- list(matrix = correlation_matrix)
  
  # Create visualizations
  create_readable_chord_diagram(chord_data, complex)
  corr_df <- create_correlation_barplot(chord_data, complex)
  all_correlations[[complex]] <- corr_df
  
  # Print top correlations
  cat(paste("\nTop 3 correlations for", complex, ":\n"))
  print(head(corr_df, 3))
}

cat("\n=== All visualizations complete! ===\n")
cat("Files generated:\n")
for(complex in complexes) {
  cat(paste("- readable_chord_", complex, ".png\n", sep = ""))
  cat(paste("- correlation_bars_", complex, ".png\n", sep = ""))
}