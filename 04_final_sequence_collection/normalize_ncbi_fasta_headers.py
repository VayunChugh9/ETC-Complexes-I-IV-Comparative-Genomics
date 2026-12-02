import os

# Define the directory containing the original fasta files
input_dir = r"C:\Users\vayun\OneDrive\Desktop\Complexes I-III\Complex I Subunits\NCBIHits"

# Define the output directory for the modified fasta files
output_dir = input_dir  # If you want the output in the same directory
# Ensure the output directory exists
if not os.path.exists(output_dir):
    os.makedirs(output_dir)

# Function to process a single fasta file
def process_fasta_file(input_path, output_path):
    with open(input_path, 'r') as infile, open(output_path, 'w') as outfile:
        for line in infile:
            if line.startswith('>'):  # Header line
                # Replace spaces with underscores in the header line
                modified_header = line.strip().replace(' ', '_')
                outfile.write(modified_header + '\n')
            elif line.strip():  # Non-empty sequence line
                # Write the sequence line as is
                outfile.write(line.strip() + '\n')

# Iterate through all fasta files in the directory
for file_name in os.listdir(input_dir):
    if file_name.endswith("ncbiSequences.fasta"):
        input_path = os.path.join(input_dir, file_name)
        # Create the output file name
        base_name = file_name.replace("ncbiSequences.fasta", "FinalNcbiSequences.fasta")
        output_path = os.path.join(output_dir, base_name)

        # Process the fasta file
        print(f"Processing {file_name}...")
        process_fasta_file(input_path, output_path)

print("Processing complete. Modified files saved.")
