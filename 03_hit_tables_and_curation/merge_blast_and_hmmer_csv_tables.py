import csv

# Paths to the input files
blast_file_path = "C:/Users/vayun/Downloads/BlastSubunitTable.xlsx - Worksheet.csv"
hmmer_file_path = "C:/Users/vayun/Downloads/OnlyHmmerHits.xlsx - Worksheet.csv"

# Path to the output file
combined_file_path = "C:/Users/vayun/Downloads/CombinedHits.csv"

# Read the Blast file
with open(blast_file_path, mode='r', newline='', encoding='utf-8') as blast_file:
    blast_reader = csv.reader(blast_file)
    blast_rows = list(blast_reader)

# Read the Hmmer file
with open(hmmer_file_path, mode='r', newline='', encoding='utf-8') as hmmer_file:
    hmmer_reader = csv.reader(hmmer_file)
    hmmer_rows = list(hmmer_reader)

# Combine the hits
combined_rows = []
for blast_row, hmmer_row in zip(blast_rows, hmmer_rows):
    combined_row = blast_row
    for i in range(1, len(blast_row)):  # Assuming the first column is organism names
        if hmmer_row[i].startswith(">"):
            combined_row[i] = hmmer_row[i]
    combined_rows.append(combined_row)

# Write the combined hits to a new CSV file
with open(combined_file_path, mode='w', newline='', encoding='utf-8') as combined_file:
    combined_writer = csv.writer(combined_file)
    combined_writer.writerows(combined_rows)

print(f"Combined hits file created at {combined_file_path}")
