import os
from Bio import Entrez

# Configure your email for NCBI
Entrez.email = 'vayunchugh06@gmail.com'

def fetch_sequence(identifier):
    """Fetch sequence data from NCBI for the given identifier."""
    try:
        # Ensure to use the correct database ('protein' for protein identifiers)
        handle = Entrez.efetch(db="protein", id=identifier, rettype="fasta", retmode="text")
        record = handle.read()
        handle.close()
        return record
    except Exception as e:
        print(f"Failed to fetch {identifier}: {str(e)}")
        return None

def process_files(directory):
    for filename in os.listdir(directory):
        if filename.endswith("identifiersNCBI.txt"):
            input_path = os.path.join(directory, filename)
            base_name = filename.replace("identifiersNCBI.txt", "")
            fasta_output_path = os.path.join(directory, f"{base_name}ncbiSequences.fasta")
            missing_output_path = os.path.join(directory, f"{base_name}missing.txt")

            with open(input_path, 'r') as file:
                identifiers = [line.strip() for line in file if line.startswith('>') and not line.startswith('>EP')]

            with open(fasta_output_path, 'w') as fasta_file, open(missing_output_path, 'w') as missing_file:
                for identifier in identifiers:
                    identifier = identifier.strip('>')
                    sequence = fetch_sequence(identifier)
                    if sequence:
                        fasta_file.write(sequence)
                    else:
                        missing_file.write(identifier + '\n')

            print(f"Processing complete for {filename}. Check output files in {directory}.")

# Directory containing the identifier files
directory = r"C:\Users\vayun\OneDrive\Desktop\Complexes I-III\Complex I Subunits\NCBIHits"
process_files(directory)
