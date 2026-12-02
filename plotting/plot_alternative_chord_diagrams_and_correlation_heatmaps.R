# Run from the ETC project root. Original code is preserved in archive/original_ETC_2026-12-01.zip.
#!/usr/bin/env Rscript

# Improved script for creating chord diagrams with better labels and formatting
# This version fixes label visibility issues

library(tidyverse)
library(circlize)

# Function to create improved chord diagram with visible labels
create_improved_chord_diagram <- function(chord_data, complex_name) {
  cat(paste("Creating improved chord diagram for", complex_name, "...\n"))
  
  # Create better column names for display
  colnames(chord_data$matrix) <- c("Mt Genes", "Mt Proteins", "Nuclear Genes", 
                                   "Core Count", "Accessory Count", "Assembly Count")
  rownames(chord_data$matrix) <- colnames(chord_data$matrix)
  
  # Set up improved colors
  colors <- c("#FF6B6B", "#4ECDC4", "#45B7D1", "#96CEB4", "#FFEAA7", "#DDA0DD")
  names(colors) <- colnames(chord_data$matrix)
  
  # Create larger, higher resolution image
  png(paste0("figures/improved_chord_diagram_", complex_name, ".png"), 
      width = 1200, height = 1200, res = 200)
  
  # Set larger margins
  par(mar = c(2, 2, 3, 2))
  
  # Initialize chord diagram with better spacing
  circos.par(
    start.degree = 90,
    gap.degree = 4,
    track.margin = c(0.01, 0.01),
    cell.padding = c(0.02, 1.00, 0.02, 1.00)
  )
  
  # Create the chord diagram
  chordDiagram(
    chord_data$matrix,
    grid.col = colors,
    transparency = 0.4,
    directional = FALSE,
    order = names(colors),
    big.gap = 10,
    small.gap = 1
  )
  
  # Add clear, readable labels outside the circle
  circos.track(
    track.index = 1,  # circos.track requires a single track index
    panel.fun = function(x, y) {
      sector.index = get.cell.meta.data("sector.index")
      xlim = get.cell.meta.data("xlim")
      ylim = get.cell.meta.data("ylim")
      
      # Add sector labels with better positioning
      circos.text(
        mean(xlim), 
        mean(ylim), 
        sector.index, 
        col = "black", 
        font = 2,
        cex = 1.1,
        facing = "clockwise",
        niceFacing = TRUE
      )
    }, 
    bg.border = NA
  )
  
  # Add a clear title
  title(main = paste("Gene Counts vs", gsub("_", " ", complex_name), "Subunit Relationships"),
        cex.main = 1.4, font.main = 2, col.main = "black")
  
  # Add a legend explaining the connections
  legend("bottomright", 
         legend = c("Thicker = Stronger Correlation", "Colors = Different Variables"),
         bty = "n", cex = 0.9, text.col = "black")
  
  dev.off()
  cat(paste("Saved improved_chord_diagram_", complex_name, ".png\n"))
  
  # Clear the circular layout
  circos.clear()
}

# Function to create alternative visualization - correlation heatmap
create_correlation_heatmap <- function(chord_data, complex_name) {
  cat(paste("Creating correlation heatmap for", complex_name, "...\n"))
  
  # Prepare data for heatmap
  correlation_df <- as.data.frame(chord_data$matrix)
  correlation_df$Variable1 <- rownames(correlation_df)
  
  # Convert to long format for ggplot
  correlation_long <- correlation_df %>%
    pivot_longer(cols = -Variable1, names_to = "Variable2", values_to = "Correlation")
  
  # Create correlation heatmap
  p <- ggplot(correlation_long, aes(x = Variable1, y = Variable2, fill = Correlation)) +
    geom_tile(color = "white", size = 0.5) +
    scale_fill_gradient2(
      low = "blue", mid = "white", high = "red",
      midpoint = 50, name = "Correlation\nStrength"
    ) +
    theme_minimal() +
    theme(
      axis.text.x = element_text(angle = 45, hjust = 1, size = 10),
      axis.text.y = element_text(size = 10),
      plot.title = element_text(hjust = 0.5, size = 14, face = "bold"),
      legend.title = element_text(size = 10),
      panel.grid = element_blank()
    ) +
    labs(
      title = paste("Correlation Matrix:", gsub("_", " ", complex_name)),
      x = "Variables",
      y = "Variables"
    ) +
    geom_text(aes(label = round(Correlation, 1)), size = 3, color = "black")
  
  # Save heatmap
  ggsave(paste0("figures/correlation_heatmap_", complex_name, ".png"), 
         plot = p, width = 10, height = 8, dpi = 300)
  
  cat(paste("Saved correlation_heatmap_", complex_name, ".png\n"))
  
  return(p)
}

# Read existing chord data and recreate improved visualizations
complexes <- c("Complex_I", "Complex_II", "Complex_III", "Complex_IV")

for(complex in complexes) {
  # Read the processed data
  chord_file <- paste0("data/counts_and_correlations/chord_data_", complex, ".csv")
  data <- read.csv(chord_file, stringsAsFactors = FALSE)
  
  # Recreate correlation matrix
  scaled_cols <- c("total_mt_genes_scaled", "total_mt_protein_coding_scaled", 
                   "total_nuclear_genes_scaled", "core_count_scaled", 
                   "accessory_count_scaled", "assembly_count_scaled")
  
  numeric_data <- data %>% select(all_of(scaled_cols))
  correlation_matrix <- cor(numeric_data, use = "complete.obs")
  correlation_matrix <- abs(correlation_matrix) * 100
  diag(correlation_matrix) <- 0
  
  # Create chord data structure
  chord_data <- list(
    data = data,
    matrix = correlation_matrix
  )
  
  # Create improved visualizations
  create_improved_chord_diagram(chord_data, complex)
  create_correlation_heatmap(chord_data, complex)
}

cat("\n=== Improved visualizations complete! ===\n")
cat("Generated files:\n")
for(complex in complexes) {
  cat(paste("- improved_chord_diagram_", complex, ".png\n", sep = ""))
  cat(paste("- correlation_heatmap_", complex, ".png\n", sep = ""))
}

# Create a summary of correlations
cat("\n=== Summary of strongest correlations ===\n")
for(complex in complexes) {
  chord_file <- paste0("data/counts_and_correlations/chord_data_", complex, ".csv")
  data <- read.csv(chord_file, stringsAsFactors = FALSE)
  
  scaled_cols <- c("total_mt_genes_scaled", "total_mt_protein_coding_scaled", 
                   "total_nuclear_genes_scaled", "core_count_scaled", 
                   "accessory_count_scaled", "assembly_count_scaled")
  
  correlation_matrix <- cor(data[scaled_cols], use = "complete.obs")
  
  cat(paste("\n", complex, ":\n"))
  # Find strongest positive correlations (excluding diagonal)
  max_corr <- 0
  max_pair <- ""
  for(i in 1:(nrow(correlation_matrix)-1)) {
    for(j in (i+1):ncol(correlation_matrix)) {
      if(abs(correlation_matrix[i,j]) > max_corr) {
        max_corr <- abs(correlation_matrix[i,j])
        max_pair <- paste(rownames(correlation_matrix)[i], "vs", 
                         colnames(correlation_matrix)[j])
      }
    }
  }
  cat(paste("  Strongest correlation:", max_pair, "=", round(max_corr, 3), "\n"))
}
