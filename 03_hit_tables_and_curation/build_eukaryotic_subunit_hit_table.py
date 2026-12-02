import csv
import os

# Function to read names from a file into a list
def read_names_from_file(file_path):
    with open(file_path, 'r') as file:
        return [line.strip() for line in file.readlines() if line.strip()]

# Read organism and new subunit names from files
organisms_file_path = "/home/vchugh1/organisms_file.txt"
subunits_file_path = "/home/vchugh1/Complex1subunits.txt"
organisms = read_names_from_file(organisms_file_path)
subunits = read_names_from_file(subunits_file_path)

# Directory containing hmmerAllOrganismHits files for Complex I
directory = "/home/vchugh1/HmmerAllOrganismHits/Hmmer Complex 1/"

# Prepare the data structure
data = {organism: {subunit: "-" for subunit in subunits} for organism in organisms}

# Process each subunit file
for subunit in subunits:
    filename = os.path.join(directory, f"{subunit}hmmerAllOrganismHits.fasta")
    if not os.path.exists(filename):
        print(f"File {filename} not found.")
        continue
    with open(filename, 'r') as file:
        lines = file.readlines()
        for organism in organisms:
            search_term = organism.replace(" ", "_")
            for line in lines:
                if f"_{search_term}_" in line or line.startswith(f">{search_term}"):
                    identifier = line.split()[0]
                    data[organism][subunit] = identifier
                    break

# Write the data to a CSV file
csv_filename = "/home/vchugh1/Complex1SubunitTable.csv"
with open(csv_filename, 'w', newline='') as csvfile:
    writer = csv.writer(csvfile)
    writer.writerow(["Organism"] + subunits)
    for organism in organisms:
        row = [organism] + [data[organism][subunit] for subunit in subunits]
        writer.writerow(row)

print(f"CSV file created at {csv_filename}")
