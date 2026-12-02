#!/usr/bin/env python3
import csv
import os

def read_list(path):
    with open(path, "r") as f:
        return [line.strip() for line in f if line.strip()]

# Inputs
organisms_file_path = "/home/vchugh1/noneukaryotes_list.txt"
subunits_file_path = "/home/vchugh1/Complex1subunits.txt"

# Folder containing the per-subunit FASTAs you want to scan
directory = "/home/vchugh1/Non-Eukaryotes/HMMERsearches/Complex 1"

# Output
csv_filename = "/home/vchugh1/Non-Eukaryotes/NonEuk_Complex1_SubunitTable.csv"

# Load lists
organisms = read_list(organisms_file_path)
subunits = read_list(subunits_file_path)

# Initialize table with empty cells (or "-" if you prefer)
data = {org: {sub: "" for sub in subunits} for org in organisms}

# Helper: parse organism ID from a FASTA header token
# Example token: >3300062617_NonEuk|g117.t1
# Organism = 3300062617  (prefix before "_NonEuk")
def organism_from_header_token(token: str):
    if not token.startswith(">"):
        return None
    token = token.split()[0]  # first whitespace-delimited token
    raw = token[1:]           # drop leading '>'
    if "_NonEuk" not in raw:
        return None
    return raw.split("_NonEuk", 1)[0]

# Process each subunit file in the target directory
for subunit in subunits:
    fasta_path = os.path.join(directory, f"{subunit}hmmerFinalFullSequences.fasta")
    if not os.path.exists(fasta_path):
        print(f"[WARN] Missing file: {fasta_path}")
        continue

    # Read headers and record the first header per organism for this subunit
    seen = set()
    with open(fasta_path, "r") as f:
        for line in f:
            if not line.startswith(">"):
                continue

            header_token = line.strip().split()[0]  # keep only header token
            org = organism_from_header_token(header_token)
            if org is None:
                continue

            # Only fill if organism is in your list and not already filled
            if org in data and org not in seen:
                data[org][subunit] = header_token
                seen.add(org)

# Write CSV
os.makedirs(os.path.dirname(csv_filename), exist_ok=True)
with open(csv_filename, "w", newline="") as csvfile:
    writer = csv.writer(csvfile)
    writer.writerow(["Organism", "Supergroup"] + subunits)
    for org in organisms:
        row = [org, "Non-Eukaryotes"] + [data[org][sub] for sub in subunits]
        writer.writerow(row)

print(f"CSV file created at {csv_filename}")
