import csv
from collections import defaultdict

# Path to the CSV file
csv_file_path = r"C:\Users\vayun\Downloads\Complex I Final Hits.xlsx - Worksheet.csv"

def find_duplicates_in_csv(file_path):
    # Dictionary to hold each entry and count occurrences
    entry_count = defaultdict(int)

    # Read the CSV file
    with open(file_path, mode='r', newline='') as file:
        reader = csv.reader(file)
        headers = next(reader)  # Read the header row to get column indices

        # Get index of 'OXA1' column to skip it
        try:
            oxa1_index = headers.index('OXA1')
        except ValueError:
            oxa1_index = -1  # 'OXA1' not found in headers

        # Iterate through rows of the CSV
        for row in reader:
            for i, entry in enumerate(row):
                # Check if entry starts with '>' and it's not in the 'OXA1' column
                if entry.startswith('>') and i != oxa1_index:
                    entry_count[entry] += 1

    # Check for duplicates
    duplicates = {entry: count for entry, count in entry_count.items() if count > 1}

    if duplicates:
        print("Duplicate entries found:")
        for entry, count in duplicates.items():
            print(f"{entry}: Appears {count} times")
    else:
        print("No duplicate entries found.")

# Run the function with the specified CSV file
find_duplicates_in_csv(csv_file_path)
