import csv
import os

# Path to the CSV file containing accessions
csv_path = "/home/vchugh1/Complex IV Organized Final Hits.xlsx - Sheet.csv"

# Base directory where the Full.fasta files are stored
fasta_dir = '/home/vchugh1/FullSequences/Complex4Full'

# Directory to store the combined hits
output_dir = '/home/vchugh1/FinalHits'
if not os.path.exists(output_dir):
    os.makedirs(output_dir)

# Function to read a fasta file and return its contents
def read_fasta(filepath):
    try:
        with open(filepath, 'r') as file:
            return file.read()
    except IOError:
        print(f"Error opening or reading file: {filepath}")
        return None

# Function to write sequences to a file
def write_sequence(output_path, sequence):
    with open(output_path, 'a') as file:
        file.write(sequence)

# Read the CSV file and process each column
with open(csv_path, 'r') as csvfile:
    reader = csv.reader(csvfile)
    headers = next(reader)  # Skip header row and get headers
    columns = {header: [] for header in headers}

    for row in reader:
        for header, value in zip(headers, row):
            if value.startswith('>'):
                columns[header].append(value)

# Process each subunit found in columns
for subunit, accessions in columns.items():
    fasta_path = os.path.join(fasta_dir, f'{subunit}Full.fasta')
    output_path = os.path.join(output_dir, f'{subunit}FinalHits.fasta')
    fasta_contents = read_fasta(fasta_path)

    if fasta_contents:
        for accession in accessions:
            start_index = fasta_contents.find(accession)
            if start_index != -1:
                end_index = fasta_contents.find('>', start_index + 1)
                if end_index == -1:
                    end_index = len(fasta_contents)
                sequence = fasta_contents[start_index:end_index]
                write_sequence(output_path, sequence)

print("All sequences have been aggregated based on subunits.")
