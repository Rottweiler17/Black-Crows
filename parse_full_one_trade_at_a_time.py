import os
import glob
import openpyxl
import sys

folder = r"d:\Trading\Entry Model Bot\Black Crows\Every signal"
files = glob.glob(os.path.join(folder, "*.xlsx"))

print(f"Found {len(files)} files in {folder}", flush=True)

results = []

for filepath in sorted(files):
    filename = os.path.basename(filepath)
    print(f"\nProcessing: {filename}", flush=True)
    
    wb = openpyxl.load_workbook(filepath, data_only=True)
    sheet = wb.active
    
    # Extract all rows
    all_rows = list(sheet.iter_rows(values_only=True))
    print(f"Total rows: {len(all_rows)}", flush=True)
    
    # Print header rows to understand structure
    trade_rows = []
    header_found = False
    
    for idx, r in enumerate(all_rows):
        if not r:
            continue
        row_str = [str(x) for x in r if x is not None]
        line = " ".join(row_str)
        
        if "Orders" in line or "Deals" in line or "Positions" in line:
            print(f"Header marker at line {idx}: {line[:100]}", flush=True)
            header_found = True
            
        # MT5 Positions / Deals table row typically has date in col 0
        # e.g. 2026.07.01 10:15:00
        if len(r) >= 10:
            first_val = str(r[0]) if r[0] is not None else ""
            if len(first_val) >= 10 and ("2026" in first_val or "2025" in first_val or "2024" in first_val):
                trade_rows.append(r)
                
    print(f"Extracted {len(trade_rows)} potential trade rows", flush=True)
    if trade_rows:
        print(f"Sample trade row 0: {trade_rows[0][:10]}", flush=True)

print("\nDONE INSPECTING!", flush=True)
