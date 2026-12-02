import openpyxl
from openpyxl import load_workbook
from openpyxl.styles import PatternFill

def is_white(color_hex):
    """
    Check if the hexadecimal color corresponds to white.
    """
    # Convert hex color to RGB and check if it's white
    if color_hex == '00000000':  # Check for ARGB full transparency (which appears as white)
        return True
    rgb = tuple(int(color_hex[i:i+2], 16) for i in (0, 2, 4))
    return rgb == (255, 255, 255)

# Load the workbook
wb = load_workbook(r"C:\Users\vayun\Downloads\Complex1SubunitTable (1).xlsx", data_only=True)
ws = wb.active

# Iterate over all cells in the worksheet
for row in ws.iter_rows():
    for cell in row:
        color_hex = cell.fill.start_color.index
        # Check if the cell has a non-white background and the value starts with ">EP"
        if not is_white(color_hex) and str(cell.value).startswith(">EP"):
            # Replace the cell content with "-" and reset the cell color to white
            cell.value = "-"
            cell.fill = PatternFill(start_color='FFFFFF', end_color='FFFFFF', fill_type='solid')

# Save the modified workbook
output_path = r"C:\Users\vayun\Downloads\Complex I Final Hits.xlsx"
wb.save(output_path)

print("The modified spreadsheet has been saved.")