import pandas as pd
import matplotlib.pyplot as plt
import numpy as np

# Load the Excel file
file_path = r"C:\\Users\\vayun\\Downloads\\Complex I Organized Final Hits.xlsx"  # Adjust the path to your file
data = pd.read_excel(file_path)

# Define the specific order for the groups
desired_order = [
    "Metazoans", "Holozoans", "Fungi", "Rotosphaerids", "Apusomonads", "Acanthamoeba",
    "Other Amoebozoans", "Collodictyonids", "Rigifilids", "Mantamonads", "Ancyromonads",
    "Kinetoplastids", "Diplonemids", "Euglenids", "Heteroloboseans", "Jakobids",
    "Stramenopiles", "Colponemids", "Ciliates", "Apicomplexans", "Perkinsozoa",
    "Dinoflagellates", "Retarians", "Other Rhizarians", "Telonemids", "Haptophytes",
    "Centrohelids", "Ancoracysta", "Cryptophytes", "Palpitomonas", "Rhodophytes",
    "Rhodelphids", "Glaucophytes", "Chlorophyceans", "Other Chlorophytes", "Streptophytes"
]

# Identify the subunit columns (assuming subunits start from column index 4)
subunit_columns = data.columns[4:]
# Select subunits 20 to 30 (zero-based indexing; adjust indices as needed)
subunits_to_use = subunit_columns[19:30]

# Convert the presence of subunits to binary format based on the '>' character
data_binary = data.copy()
for col in subunits_to_use:
    data_binary[col] = data_binary[col].apply(lambda x: 1 if pd.notnull(x) and isinstance(x, str) and x.startswith('>') else 0)

# Calculate the total number of organisms per group
group_counts = data.groupby('Group').size()

# Calculate the number of hits per group for each subunit
data_agg_hits = data_binary.groupby('Group')[subunits_to_use].sum()

# Calculate the fraction of organisms with a hit for each subunit in each group
data_agg_fraction = data_agg_hits.div(group_counts, axis=0)

# Filter to only include groups in the desired order list
data_agg_fraction = data_agg_fraction.loc[data_agg_fraction.index.isin(desired_order)]

# Add a temporary column to enforce the custom sort order
data_agg_fraction['GroupOrder'] = data_agg_fraction.index.map(lambda x: desired_order.index(x))

# Sort the groups by the specified order and remove the temporary column
data_agg_sorted = data_agg_fraction.sort_values('GroupOrder').drop('GroupOrder', axis=1)

# Identify subunits to exclude (less than 12 groups with hits)
subunit_group_hits = (data_agg_sorted > 0).sum(axis=0)
subunits_to_exclude = subunit_group_hits[subunit_group_hits < 12].index.tolist()

# Print out the names of the subunits not used
print("Subunits not included in the heatmap (less than 12 groups with hits):")
for subunit in subunits_to_exclude:
    print(subunit)

# Remove the subunits to exclude from data_agg_sorted
data_agg_filtered = data_agg_sorted.drop(columns=subunits_to_exclude)

# If no subunits remain after filtering, exit the script
if data_agg_filtered.empty:
    print("No subunits meet the criteria to be included in the heatmap.")
else:
    # Define a custom color map with three colors
    def custom_cmap(value):
        if pd.isnull(value):
            return "#ffffff"  # White for missing data
        elif value == 0:
            return "#ecf0f1"  # Light gray for absence
        elif 0 < value <= 0.20:
            return "#2c3e50"  # Navy if fraction is ≤ 20% and > 0%
        elif value > 0.20:
            return "#b0c291"  # Muted green for presence
        else:
            return "#ffffff"  # White for any other case

    # Apply custom color map to each cell in the DataFrame
    colored_data = data_agg_filtered.applymap(custom_cmap)

    # Setup matplotlib to use a serif font (Times New Roman), adjust font size
    plt.rcParams.update({
        'font.family': 'serif',
        'font.serif': ['Times New Roman'],
        'font.size': 12
    })

    # Calculate figure size based on the number of subunits and groups for better resolution
    fig_width = max(8, 0.5 * len(data_agg_filtered.columns))
    fig_height = max(6, 0.3 * len(data_agg_filtered.index))

    # Create the figure and axis with increased DPI for higher resolution
    fig, ax = plt.subplots(figsize=(fig_width, fig_height), dpi=300)

    # Hide the spines but keep the ticks and labels
    for spine in ax.spines.values():
        spine.set_visible(False)

    # Get dimensions
    n_rows, n_cols = data_agg_filtered.shape

    # Draw the colored cells
    for i in range(n_rows):
        for j in range(n_cols):
            value = data_agg_filtered.iloc[i, j]
            color = custom_cmap(value)
            rect = plt.Rectangle([j, i], 1, 1, facecolor=color, edgecolor='black', linewidth=0.5)
            ax.add_patch(rect)

    # Set x-axis labels at the top
    ax.set_xticks(np.arange(n_cols) + 0.5)
    ax.set_xticklabels(data_agg_filtered.columns, rotation=90, ha='center', fontsize=10)
    ax.xaxis.tick_top()

    # Set y-axis labels
    ax.set_yticks(np.arange(n_rows) + 0.5)
    ax.set_yticklabels(data_agg_filtered.index, va='center', fontsize=10)

    # Set axes labels
    ax.set_xlabel('Subunits', fontsize=14, labelpad=20)
    ax.xaxis.set_label_position('top')  # Move x-axis label to the top

    ax.set_ylabel('Groups', fontsize=14)

    # Adjust limits and aspect
    ax.set_xlim(0, n_cols)
    ax.set_ylim(0, n_rows)
    ax.invert_yaxis()
    ax.set_aspect('equal')

    # Add title
    plt.title('Presence of Subunits by Group', fontsize=18, fontweight='bold', pad=50, ha='center')

    plt.tight_layout()

    # Save the figure with high resolution
    output_file = 'high_resolution_heatmap.png'
    plt.savefig(output_file, dpi=600, bbox_inches='tight', format='png')
    plt.show()

    print(f"High-resolution heatmap saved as '{output_file}'.")
