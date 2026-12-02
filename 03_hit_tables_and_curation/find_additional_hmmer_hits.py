import csv

# Paths to the input CSV files
blast_csv_path = "C:/Users/vayun/Downloads/CombinedHits.xlsx - Sheet (1).csv"
hmmer_csv_path = "C:/Users/vayun/Downloads/HmmerTable.xlsx - Worksheet.csv"

# Path to the output CSV file
output_csv_path = "C:/Users/vayun/Downloads/OnlyHmmerHits3.csv"

# Read the BLAST CSV file into a dictionary
blast_hits = {}
with open(blast_csv_path, mode='r', newline='', encoding='utf-8') as blast_file:
    reader = csv.DictReader(blast_file)
    for row in reader:
        blast_hits[row['Organism']] = row

# Read the HMMER CSV file and compare with BLAST hits
only_hmmer_hits = []
with open(hmmer_csv_path, mode='r', newline='', encoding='utf-8') as hmmer_file:
    reader = csv.DictReader(hmmer_file)
    fieldnames = reader.fieldnames
    for row in reader:
        organism = row['Organism']
        # Initialize a dictionary to hold the unique hits or a "-" for empty cells
        unique_hits = {k: (row[k] if (blast_hits[organism].get(k, '-') == '-' and row[k] != '-') else '-') for k in fieldnames}
        unique_hits['Organism'] = organism  # Ensure the organism name is included
        only_hmmer_hits.append(unique_hits)

# Write the unique HMMER hits to a new CSV file
with open(output_csv_path, mode='w', newline='', encoding='utf-8') as output_file:
    writer = csv.DictWriter(output_file, fieldnames=fieldnames)
    writer.writeheader()
    for hit in only_hmmer_hits:
        writer.writerow(hit)

print(f"Only HMMER hits CSV file created at {output_csv_path}")
