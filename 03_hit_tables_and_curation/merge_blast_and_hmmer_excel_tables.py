import openpyxl
from copy import copy

# Paths to the input files
blast_file_path = "C:/Users/vayun/Downloads/BlastSubunitTable.xlsx"
hmmer_file_path = "C:/Users/vayun/Downloads/OnlyHmmerHits2.xlsx"

# Path to the output file
combined_file_path = "C:/Users/vayun/Downloads/CombinedHits.xlsx"

# Load the workbooks
blast_wb = openpyxl.load_workbook(blast_file_path)
hmmer_wb = openpyxl.load_workbook(hmmer_file_path)

# Assuming the data is in the first sheet
blast_sheet = blast_wb.active
hmmer_sheet = hmmer_wb.active

# Create a new workbook for the combined hits
combined_wb = openpyxl.Workbook()
combined_sheet = combined_wb.active

# Iterate through rows
for row_num in range(1, blast_sheet.max_row + 1):
    for col_num in range(1, blast_sheet.max_column + 1):
        # Copy cell from Blast file
        blast_cell = blast_sheet.cell(row=row_num, column=col_num)
        combined_cell = combined_sheet.cell(row=row_num, column=col_num)
        combined_cell.value = blast_cell.value

        # Copy formatting
        if blast_cell.has_style:
            combined_cell.font = copy(blast_cell.font)
            combined_cell.border = copy(blast_cell.border)
            combined_cell.fill = copy(blast_cell.fill)
            combined_cell.number_format = copy(blast_cell.number_format)
            combined_cell.protection = copy(blast_cell.protection)
            combined_cell.alignment = copy(blast_cell.alignment)

        # Check and replace with Hmmer hits if available and starts with ">"
        if col_num <= hmmer_sheet.max_column and row_num <= hmmer_sheet.max_row:
            hmmer_cell = hmmer_sheet.cell(row=row_num, column=col_num)
            if hmmer_cell.value and str(hmmer_cell.value).startswith(">"):
                combined_cell.value = hmmer_cell.value
                # Copy Hmmer cell formatting
                if hmmer_cell.has_style:
                    combined_cell.font = copy(hmmer_cell.font)
                    combined_cell.fill = copy(hmmer_cell.fill)

# Save the combined workbook
combined_wb.save(combined_file_path)
print(f"Combined hits file created at {combined_file_path}")
