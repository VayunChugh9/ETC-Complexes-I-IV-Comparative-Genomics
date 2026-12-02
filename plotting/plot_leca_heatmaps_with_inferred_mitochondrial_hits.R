# Run from the ETC project root. Original code is preserved in archive/original_ETC_2026-12-01.zip.
## Multi-page Heat-map of COX subunits across super-groups WITH LECA
## Requirements:
##   install.packages(c("tidyverse", "readxl"))
##   if (!requireNamespace("BiocManager", quietly = TRUE))
##         install.packages("BiocManager")
##   BiocManager::install(c("ComplexHeatmap", "circlize"))
############################################################

library(tidyverse)
library(ComplexHeatmap)
library(circlize)
library(readr)       # for read_csv()
library(grid)        # for unit() and grid functions
library(ggtree)      # for phylogenetic tree
library(ggplotify)   # for as.ggplot()
library(gridExtra)   # for grid.arrange() with fixed unit widths

## ---------- USER SETTINGS ----------
# Data sources for different complexes
complex1_csv <- "data/hit_tables/Complex I Organized Final Hits.xlsx - Worksheet (2).csv"
complex2_csv <- "data/hit_tables/Complex II Organized Final Hits.xlsx - Sheet (1).csv"
complex3_csv <- "data/hit_tables/Complex III Organized Final Hits.xlsx - Sheet (1).csv"
complex4_csv <- "data/hit_tables/Complex IV Organized Final Hits.xlsx - Sheet (2).csv"
leca_csv <- "data/hit_tables/LECA_possible_from_tables_scattered_only (2).csv"

ignored_gp <- c("Anaeramoebidae", "Barthelona", "Breviates",
                "Fornicata", "Parabasalia", "Preaxostyla")
out_file   <- "figures/Complex_I_IV_LECA_heatmap_with_inferred_M.pdf"
dpi_out    <- 600

# ComplexHeatmap settings for fixed cell sizes
cell_size_mm <- 4  # Smaller cell size for compact heatmap
export_individual_pngs <- FALSE  # Only create multipage PDF

## ========== EASY DIMENSION ADJUSTMENT VARIABLES ==========
## Modify these values to experiment with tree/heatmap alignment:
tree_height_multiplier <- 0.9  # ADJUST THIS: Tree height scaling (try 0.9, 1.1, 1.2, etc.)
tree_width_mm <- 80             # ADJUST THIS: Fixed tree width in mm
tree_font_size <- 2.5           # ADJUST THIS: Tree label font size
subunit_font_size <- 6         # ADJUST THIS: Subunit label font size
tree_xlim <- 6                  # ADJUST THIS: Tree horizontal extent
min_column_label_height_mm <- 10 # ADJUST THIS: Minimum height for column labels
column_label_char_height <- 1.5 # ADJUST THIS: Height per character in rotated labels

# Positioning control variables:
tree_y_offset <- -1.2             # ADJUST THIS: Tree vertical position offset
heatmap_x_offset <- -4            # ADJUST THIS: Heatmap horizontal position offset (mm)
label_x_offset <- -0.2            # ADJUST THIS: Column labels horizontal offset (npc units)
tree_height_independent <- 0.95   # ADJUST THIS: Independent tree height multiplier
## ==========================================================

## Define subunit sets for different figures (in order)
subunit_sets <- list(
  # Complex I figures
  "Complex I Core" = list(
    subunits = c("NAD1", "NAD2", "NAD3", "NAD4", "NAD4L", "NAD5", "NAD6", 
                "NAD7", "NAD8", "NAD9", "NAD10", "NAD11", "NDUFV1", "NDUFV2"),
    csv_path = complex1_csv
  ),
  "Complex I Accessory Conserved" = list(
    subunits = c("NDUFA12", "NDUFS4", "NDUFS6", "NDUFAB1", "NDUFA1", "NDUFA2", 
                "NDUFA5", "NDUFA6", "NDUFA8", "NDUFA9", "NDUFA13", "NDUFB3", 
                "NDUFB7", "NDUFB9", "NDUFB10", "NDUFB11", "NDUFS5", "NDUFA3", 
                "NDUFA7", "NDUFB2", "NDUFB8", "NUXM", "NUUM"),
    csv_path = complex1_csv
  ),
  "Complex I Accessory Scattered" = list(
    subunits = c("NDUFA11", "NDUFA10", "NDUFB1", "NDUFB4", "NDUFB5", "NDUFB6", 
                "NDUFC1", "NDUFC2", "NDUFV3"),
    csv_path = complex1_csv
  ),
  "Complex I Assembly Conserved" = list(
    subunits = c("NADNUBPL", "NADNDUFAF2", "NADNDUFAF3", "NADNDUFAF5", 
                "NADNDUFAF6", "NADNDUFAF7", "NADNDUFAF8", "NADNDUFAF1", 
                "NADFOXRED1", "NADAIF"),
    csv_path = complex1_csv
  ),
  "Complex I Assembly Scattered" = list(
    subunits = c("NADNDUFAF4", "NADTIMMDC1", "NADACAD9", "NADTMEM186", 
                "NADDMAC1", "NADECSIT", "NADTMEM126B"),
    csv_path = complex1_csv
  ),
  
  # Complex II figures
  "Complex II Core" = list(
    subunits = c("SDH1", "SDH2", "SDH3", "SDH4"),
    csv_path = complex2_csv
  ),
  "Complex II Accessory Scattered" = list(
    subunits = c("SDH5", "SDH6", "SDH7", "SDH8"),
    csv_path = complex2_csv
  ),
  "Complex II Assembly Conserved" = list(
    subunits = c("SDHAF1", "SDHAF2", "SDHAF3", "SDHAF4"),
    csv_path = complex2_csv
  ),
  
  # Complex III figures
  "Complex III Core" = list(
    subunits = c("QCR3", "QCR4", "QCR5"),
    csv_path = complex3_csv
  ),
  "Complex III Accessory Conserved" = list(
    subunits = c("QCR1", "QCR2", "QCR6", "QCR7", "QCR8", "QCR9"),
    csv_path = complex3_csv
  ),
  "Complex III Accessory Scattered" = list(
    subunits = c("QCR10"),
    csv_path = complex3_csv
  ),
  "Complex III Assembly Conserved" = list(
    subunits = c("CBP3", "LYRM7", "BCS1", "COQ8"),
    csv_path = complex3_csv
  ),
  "Complex III Assembly Scattered" = list(
    subunits = c("CBP6", "CBP4", "UQCC3", "CBP1", "CBP2", "CBS1", "CBS2", 
                "TTC19", "CCMA", "CCMB", "CCMC", "CCMD", "CCME", "CCMF", 
                "CCMG", "CCMH", "CCMI"),
    csv_path = complex3_csv
  ),
  
  # Complex IV figures  
  "Complex IV Core" = list(
    subunits = c("COX1", "COX2", "COX3"),
    csv_path = complex4_csv
  ),
  "Complex IV Accessory Conserved" = list(
    subunits = c("COX4", "COX5B", "COX6A", "COX6B"),
    csv_path = complex4_csv
  ),
  "Complex IV Accessory Scattered" = list(
    subunits = c("COX5A", "COX6C", "COX5C", "COX7A", "COX7B", "COX7C", "COX8"),
    csv_path = complex4_csv
  ),
  "Complex IV Assembly Conserved" = list(
    subunits = c("COXFA4", "CMC1", "CMC2", "COA4", "COA5", "COA6", "COX10", 
                "COX11", "COX15", "COX16", "COX17", "COX18", "OXA1", "COX19", 
                "COX20", "COX23", "PET100", "PET117", "TACO1", "SCO1", "SURF1"),
    csv_path = complex4_csv
  ),
  "Complex IV Assembly Scattered" = list(
    subunits = c("COA1", "COA3", "COA7", "COA2", "COX14", "FASTKD2", "SCO2"),
    csv_path = complex4_csv
  )
)
## -----------------------------------

## 1.  Newick tree (exact order as provided) - Modified to include LECA at the root
newick_raw <- "(LECA,(((((Metazoans,Holozoans),(Fungi,Rotosphaerids)),Apusomonads),(Acanthamoeba,Other_Amoebozoans)),((Collodictyonids,Rigifilids),Mantamonads),Ancyromonads,((((Kinetoplastids,Diplonemids),Euglenids),Heteroloboseans),Jakobids),((Telonemids,(Stramenopiles,(Colponemids,(Ciliates,(Apicomplexans,Perkinsozoa,Dinoflagellates)))),(Retarians,Other_Rhizarians)),(Haptophytes,Centrohelids,Ancoracysta)),((Cryptophytes,Palpitomonas),((Rhodophytes,Rhodelphids),(Glaucophytes,((Chlorophyceans,Other_Chlorophytes),Streptophytes))))));"

tr <- read.tree(text = newick_raw)
tr$tip.label <- gsub("_", " ", tr$tip.label)

## 3.  Hit helper
is_hit <- \(x) ifelse(!is.na(x) & str_starts(x, ">"), 1L, 0L)

## 4.  Palette + factor levels (shared across all figures) - Modified to include LECA colors
state_levels <- c("Absent","Patchy","Conserved","LECA_Possible")
pal <- c(Absent       = "#eef3f5",
         Patchy       = "#2c3f50",
         Conserved    = "#afc190",
         LECA_Possible = "#d97f48")

## 5. Load LECA data
leca_data <- read_csv(leca_csv, show_col_types = FALSE)

## 6.  Function to create hybrid tree + heatmap with LECA
create_heatmap <- function(subunits, title, tree_obj, csv_path) {
  
  # Read the appropriate spreadsheet
  data_df <- read_csv(csv_path, show_col_types = FALSE) |>
    select(-A, -MG) |>
    filter(!Group %in% ignored_gp)
  
  # Compute per-group presence
  grp_stats <- data_df |>
    mutate(across(all_of(subunits), is_hit)) |>
    group_by(Group) |>
    summarise(across(all_of(subunits), \(x) sum(x)/n(), .names = "{col}")) |>
    ungroup() |>
    mutate(across(all_of(subunits), \(p) case_when(
      p == 0     ~ "Absent",
      p <= 0.20  ~ "Patchy",
      TRUE       ~ "Conserved"
    )))
  
  # Define all core and conserved subunits that should be green for LECA
  core_conserved_subunits <- c(
    # Complex I Core
    "NAD1", "NAD2", "NAD3", "NAD4", "NAD4L", "NAD5", "NAD6", "NAD7", "NAD8", 
    "NAD9", "NAD10", "NAD11", "NDUFV1", "NDUFV2",
    # Complex I Accessory Conserved
    "NDUFA12", "NDUFS4", "NDUFS6", "NDUFAB1", "NDUFA1", "NDUFA2", "NDUFA5", 
    "NDUFA6", "NDUFA8", "NDUFA9", "NDUFA13", "NDUFB3", "NDUFB7", "NDUFB9", 
    "NDUFB10", "NDUFB11", "NDUFS5", "NDUFA3", "NDUFA7", "NDUFB2", "NDUFB8", 
    "NUXM", "NUUM",
    # Complex I Assembly Conserved
    "NADNUBPL", "NADNDUFAF2", "NADNDUFAF3", "NADNDUFAF5", "NADNDUFAF6", 
    "NADNDUFAF7", "NADNDUFAF8", "NADNDUFAF1", "NADFOXRED1", "NADAIF",
    # Complex II Core
    "SDH1", "SDH2", "SDH3", "SDH4",
    # Complex II Assembly Conserved
    "SDHAF1", "SDHAF2", "SDHAF3", "SDHAF4",
    # Complex III Core
    "QCR3", "QCR4", "QCR5",
    # Complex III Accessory Conserved
    "QCR1", "QCR2", "QCR6", "QCR7", "QCR8", "QCR9",
    # Complex III Assembly Conserved
    "CBP3", "LYRM7", "BCS1", "COQ8",
    # Complex IV Core
    "COX1", "COX2", "COX3",
    # Complex IV Accessory Conserved
    "COX4", "COX5B", "COX6A", "COX6B",
    # Complex IV Assembly Conserved
    "COXFA4", "CMC1", "CMC2", "COA4", "COA5", "COA6", "COX10", "COX11", 
    "COX15", "COX16", "COX17", "COX18", "OXA1", "COX19", "COX20", "COX23", 
    "PET100", "PET117", "TACO1", "SCO1", "SURF1"
  )
  
  # Add LECA row
  leca_row <- data.frame(Group = "LECA", stringsAsFactors = FALSE)
  
  # For each subunit, determine LECA status
  for (subunit in subunits) {
    if (subunit %in% core_conserved_subunits) {
      # All core and conserved subunits get green "Conserved" status
      leca_row[[subunit]] <- "Conserved"
    } else {
      # For scattered subunits, check the LECA spreadsheet
      # Handle subunit name mapping for Complex I Assembly Scattered
      search_subunit <- subunit
      if (str_starts(subunit, "NAD")) {
        # Remove "NAD" prefix for scattered assembly subunits
        search_subunit <- str_remove(subunit, "^NAD")
      }
      
      leca_entry <- leca_data[leca_data$Subunit == search_subunit, ]
      
      if (nrow(leca_entry) > 0 && leca_entry$LECA_possible[1]) {
        # Scattered subunits with LECA_possible = TRUE get the orange color
        leca_row[[subunit]] <- "LECA_Possible"
      } else {
        # All other scattered subunits are absent
        leca_row[[subunit]] <- "Absent"
      }
    }
  }
  
  # Combine LECA row with other data
  grp_stats <- bind_rows(leca_row, grp_stats)
  
  # Convert to matrix & reorder to match tree
  mat <- grp_stats |> column_to_rownames("Group")
  mat <- mat[tree_obj$tip.label, , drop = FALSE]
  
  # Convert to character matrix for ComplexHeatmap
  mat_char <- as.matrix(mat)
  n_tips <- nrow(mat_char)
  n_cols <- ncol(mat_char)
  
  # Calculate exact dimensions in millimeters
  # Base cell matrix height (before scaling)
  cell_matrix_height_mm <- n_tips * cell_size_mm
  
  # Calculate dynamic column label height based on longest column name
  max_column_name_length <- max(nchar(colnames(mat_char)))
  # For 45-degree rotated text, height ≈ character_length * char_height + min_height
  dynamic_column_label_height_mm <- max(
    min_column_label_height_mm,
    max_column_name_length * column_label_char_height
  )
  
  # Calculate independent heights for tree and heatmap
  matrix_height_for_layout <- cell_matrix_height_mm * tree_height_multiplier
  tree_height_for_layout <- cell_matrix_height_mm * tree_height_independent
  heatmap_height_mm <- matrix_height_for_layout + dynamic_column_label_height_mm
  heatmap_width_mm <- n_cols * cell_size_mm
  
  # Print exact measurements for verification
  cat("\n=== EXACT MEASUREMENTS ===")
  cat("\nDataset:", title)
  cat("\nTips (rows):", n_tips)
  cat("\nSubunits (cols):", n_cols)
  cat("\nCell size:", cell_size_mm, "mm")
  cat("\nLongest column name:", max_column_name_length, "chars")
  cat("\nBase cell matrix height:", cell_matrix_height_mm, "mm")
  cat("\nScaled matrix height (for layout):", matrix_height_for_layout, "mm")
  cat("\nDynamic column label height:", dynamic_column_label_height_mm, "mm")
  cat("\nTotal heatmap height:", heatmap_height_mm, "mm")
  cat("\nHeatmap width:", heatmap_width_mm, "mm")
  cat("\n========================\n")
  
  # Both tree and heatmap matrix use the same scaled height for perfect alignment
  # No separate tree adjustment needed - matrix_height_for_layout handles scaling
  
  # Create ggtree plot with Metazoans at TOP (scale_y_reverse)
  tree_plot <- ggtree(tree_obj,
                      ladderize = FALSE,
                      size = 0.5,
                      branch.length = "none",
                      layout = "rectangular") +  # Equal branch lengths
    geom_tiplab(size = tree_font_size, hjust = 0, nudge_x = 0.1) +
    # Remove any scale for y, then flip the y-limits manually:
    coord_cartesian(ylim = c(n_tips + 0.5 + tree_y_offset, 0.5 + tree_y_offset), 
                    clip = "off") +
    xlim_tree(tree_xlim) +  # Tree horizontal extent
    theme_tree() +  # Clean tree theme without axis
    theme(plot.margin = margin(2, 80, 2, 2),  # Reduced margins
          axis.text.y = element_blank(),
          axis.ticks.y = element_blank(),
          axis.line.y = element_blank(),
          plot.background = element_blank(),
          panel.background = element_blank())
  
  # Convert tree to grob
  tree_grob <- as.ggplot(tree_plot)
  
  # Create color mapping for discrete values - Updated with LECA color
  colors <- c("Absent" = "#eef3f5", 
              "Patchy" = "#2c3f50", 
              "Conserved" = "#afc190",
              "LECA_Possible" = "#d97f48")
  
  # Create the heatmap with scaled matrix height to match tree
  ht <- Heatmap(
    mat_char,
    name = "Status",
    col = colors,
    width = unit(ncol(mat_char) * cell_size_mm, "mm"),
    height = unit(matrix_height_for_layout, "mm"),  # Use scaled matrix height
    column_title = title,
    column_title_gp = gpar(fontsize = 14, fontface = "bold"),
    row_names_side = "right",
    row_names_gp = gpar(fontsize = subunit_font_size),
    show_heatmap_legend = FALSE,
    show_row_names = FALSE,  # Hide row names since tree shows them
    show_column_names = FALSE,  # Hide column names - will be added separately
    heatmap_legend_param = list(
      title = "Status",
      labels = c("Absent", "Patchy", "Conserved", "LECA_Possible"),
      at = c("Absent", "Patchy", "Conserved", "LECA_Possible")
    ),
    cell_fun = function(j, i, x, y, width, height, fill) {
      # Define Complex I core subunits
      complex1_core <- c("NAD1", "NAD2", "NAD3", "NAD4", "NAD4L", "NAD5", "NAD6", 
                         "NAD7", "NAD8", "NAD9", "NAD10", "NAD11", "NDUFV1", "NDUFV2")
      
      current_subunit <- colnames(mat_char)[j]
      current_group <- rownames(mat_char)[i]
      current_status <- mat_char[i, j]
      
      # Determine if this cell should have lighter green fill and "M"
      should_have_light_green <- FALSE
      
      # Check for Complex I core subunits that are absent but supergroup has ≥3 core subunits
      if (current_subunit %in% complex1_core && current_status == "Absent") {
        # Count how many core subunits this supergroup has (non-absent)
        group_row <- mat_char[current_group, , drop = FALSE]
        core_subunits_in_data <- intersect(complex1_core, colnames(group_row))
        non_absent_core_count <- sum(group_row[1, core_subunits_in_data] != "Absent")
        
        # If supergroup has ≥3 core subunits, use light green
        if (non_absent_core_count >= 3) {
          should_have_light_green <- TRUE
        }
      }
      
      # Special cases for specific subunits in specific groups
      special_cases <- (
        (current_group == "Rhodelphids" && current_subunit == "NAD2") ||
        (current_group == "Centrohelids" && current_subunit == "SDH2") ||
        (current_group == "Palpitomonas" && current_subunit == "SDH2") ||
        (current_group == "Centrohelids" && current_subunit == "QCR3") ||
        (current_group == "Rhodelphids" && current_subunit == "QCR3") ||
        (current_group == "Rigifilids" && current_subunit == "QCR3") ||
        (current_group == "Rigifilids" && current_subunit == "COX1") ||
        (current_group == "Rigifilids" && current_subunit == "COX2") ||
        (current_group == "Rigifilids" && current_subunit == "COX3") ||
        (current_group == "Telonemids" && current_subunit == "COX1") ||
        (current_group == "Telonemids" && current_subunit == "COX2") ||
        (current_group == "Telonemids" && current_subunit == "COX3") ||
        (current_group == "Retarians" && current_subunit == "COX1") ||
        (current_group == "Retarians" && current_subunit == "COX2") ||
        (current_group == "Retarians" && current_subunit == "COX3") ||
        (current_group == "Mantamonads" && current_subunit == "COX1") ||
        (current_group == "Mantamonads" && current_subunit == "COX3") ||
        (current_group == "Centrohelids" && current_subunit == "COX3") 
        
      )
      
      # Set fill color - light green for inferred subunits, original fill otherwise
      final_fill <- if (should_have_light_green || special_cases) "#d4e6c7" else fill
      
      # Draw the cell with appropriate fill
      grid.rect(x = x, y = y, width = width, height = height, 
                gp = gpar(col = "black", fill = final_fill, lwd = 0.5))
      
      # Add "M" to appropriate cells (non-bold)
      if (should_have_light_green || special_cases) {
        grid.text("M", x = x, y = y, 
                 gp = gpar(fontsize = 8, fontface = "plain", col = "black"))
      }
    }
  )
  
  # Convert heatmap to grob
  heatmap_grob <- grid.grabExpr(draw(ht, newpage = FALSE))
  
  # Create separate textGrob for rotated subunit names
  lab_x <- (seq_len(n_cols) - 0.5) / n_cols + label_x_offset
  col_label_grob <- textGrob(
    colnames(mat_char),
    x = unit(lab_x, "npc"),
    y = unit(1, "lines"),
    just = c("right", "bottom"),
    rot = 45,
    gp = gpar(fontsize = subunit_font_size)
  )
  
  # Create 2×3 grid layout with spacer column between tree and heatmap
  row1_height <- max(tree_height_for_layout, matrix_height_for_layout)
  combined_plot <- grid.arrange(
    tree_grob,      nullGrob(),     heatmap_grob,
    nullGrob(),     nullGrob(),     col_label_grob,
    nrow = 2,
    ncol = 3,
    widths = unit(c(tree_width_mm, heatmap_x_offset, heatmap_width_mm), "mm"),
    heights = unit(c(row1_height, dynamic_column_label_height_mm), "mm")
  )
  
  return(combined_plot)
}

## 7.  Create all heatmaps
all_heatmaps <- list()

for (i in seq_along(subunit_sets)) {
  set_name <- names(subunit_sets)[i]
  set_config <- subunit_sets[[i]]
  subunits <- set_config$subunits
  csv_path <- set_config$csv_path
  
  heatmap <- create_heatmap(subunits, set_name, tr, csv_path)
  all_heatmaps[[i]] <- heatmap
}

## 8.  Export multi-page PDF
pdf(out_file, width = 12, height = 8)
for (heatmap in all_heatmaps) {
  grid.newpage()
  grid.draw(heatmap)
}
dev.off()

## 9.  Export individual PNG files
if (export_individual_pngs) {
  for (i in seq_along(all_heatmaps)) {
    set_name <- names(subunit_sets)[i]
    png_filename <- paste0("figures/", gsub(" ", "_", set_name), "_with_LECA.png")
    
    # Use the same width calculation as in the plot creation
    # This ensures consistent sizing across all outputs
    ggsave(png_filename, all_heatmaps[[i]], 
           width = 12, height = 8, units = "in", dpi = dpi_out,
           bg = "white")
    
    cat("Saved PNG:", png_filename, "\n")
  }
}

cat("Multi-page PDF with LECA saved to:", out_file, "\n")
cat("Number of pages:", length(all_heatmaps), "\n")
if (export_individual_pngs) {
  cat("Individual PNG files exported at", dpi_out, "DPI with fixed cell sizes\n")
}