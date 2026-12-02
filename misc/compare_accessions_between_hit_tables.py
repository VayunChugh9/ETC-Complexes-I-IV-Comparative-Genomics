import csv

# Paths to the CSV files
file_path_1 = r"C:\Users\vayun\Downloads\Complex IV.xlsx - Sheet1 (1).csv"
file_path_2 = "C:/Users/vayun/Downloads/SubunitTableNew.csv"
output_path = "C:/Users/vayun/Downloads/differences.txt"

# Function to read CSV file into a dictionary of hits
def read_csv_to_dict(file_path):
    with open(file_path, newline='', encoding='utf-8') as csvfile:
        reader = csv.reader(csvfile)
        headers = next(reader, None)  # Skip header row
        data = {}
        for row_index, row in enumerate(reader, start=2):  # Start from 2 considering the header row
            for col_index, value in enumerate(row, start=1):
                if value not in data:
                    data[value] = []
                data[value].append((row_index, col_index))
    return data, headers

# Read both files
data_1, headers_1 = read_csv_to_dict(file_path_1)
data_2, headers_2 = read_csv_to_dict(file_path_2)

# Find differences
unique_to_file_1 = {key: data_1[key] for key in data_1 if key not in data_2}
unique_to_file_2 = {key: data_2[key] for key in data_2 if key not in data_1}

# Write differences to a file
with open(output_path, 'w', encoding='utf-8') as output_file:
    output_file.write("Hits File 1 had that File 2 doesn't:\n")
    for hit, positions in unique_to_file_1.items():
        for position in positions:
            output_file.write(f"1. {hit} located at (ROW {position[0]}, COLUMN {position[1]})\n")
    
    output_file.write("\nHits File 2 had that File 1 doesn't:\n")
    for hit, positions in unique_to_file_2.items():
        for position in positions:
            output_file.write(f"1. {hit} located at (ROW {position[0]}, COLUMN {position[1]})\n")

print(f"Differences written to {output_path}")
