import os
import glob
import zipfile
import xml.etree.ElementTree as ET

def parse_xlsx_file(filepath):
    """Fast parse MT5 backtest report XLSX file using zipfile & ElementTree."""
    print(f"Parsing: {os.path.basename(filepath)}")
    
    with zipfile.ZipFile(filepath, 'r') as z:
        # Read shared strings
        shared_strings = []
        if 'xl/sharedStrings.xml' in z.namelist():
            ss_tree = ET.fromstring(z.read('xl/sharedStrings.xml'))
            for si in ss_tree.findall('{http://schemas.openxmlformats.org/spreadsheetml/2006/main}si'):
                t_el = si.find('{http://schemas.openxmlformats.org/spreadsheetml/2006/main}t')
                if t_el is not None and t_el.text:
                    shared_strings.append(t_el.text)
                else:
                    # check for formatted text runs <r><t>
                    text_parts = [t.text for t in si.findall('.//{http://schemas.openxmlformats.org/spreadsheetml/2006/main}t') if t.text]
                    shared_strings.append(''.join(text_parts))
        
        # Read sheet1
        sheet_tree = ET.fromstring(z.read('xl/worksheets/sheet1.xml'))
        rows = []
        for row in sheet_tree.findall('.//{http://schemas.openxmlformats.org/spreadsheetml/2006/main}row'):
            row_vals = []
            for cell in row.findall('{http://schemas.openxmlformats.org/spreadsheetml/2006/main}c'):
                t = cell.get('t')
                v_el = cell.find('{http://schemas.openxmlformats.org/spreadsheetml/2006/main}v')
                v = v_el.text if v_el is not None else ""
                
                if t == 's' and v.isdigit():
                    idx = int(v)
                    v = shared_strings[idx] if idx < len(shared_strings) else v
                row_vals.append(v)
            if row_vals:
                rows.append(row_vals)
                
    return rows

def analyze_dataset(rows, filename):
    """Analyze MT5 trade history rows for inverse strategy."""
    trades = []
    # Find trade table header
    # Usually MT5 trade table has headers: Time, Order, Symbol, Type, Volume, Price, S / L, T / P, Time, Price, Commission, Swap, Profit
    is_gold = "XAUUSD" in filename.upper()
    
    # We parse rows looking for trade positions (in out / close trades)
    # In MT5 XLSX reports, deals/orders section has columns
    total_gross_profit = 0.0
    master_wins = 0
    master_losses = 0
    master_pnl_list = []
    total_volume_lots = 0.0
    
    for r in rows:
        # Check if row looks like a completed trade deal
        # Usually r has fields like [time, deal, symbol, type, direction, volume, price, ...]
        if len(r) >= 8:
            # Let's inspect string values in row
            row_str = " ".join(r).lower()
            if "buy" in row_str or "sell" in row_str:
                # Try to extract profit (last numeric element)
                # Let's find numeric values
                nums = []
                for val in r:
                    try:
                        clean_v = val.replace(" ", "").replace(",", "")
                        nums.append(float(clean_v))
                    except ValueError:
                        pass
                
                # In MT5 deals table: profit is usually at the end, lot size is in the middle
                # Let's inspect rows to find exact column structure
                pass

    return filename

# Let's run a test parse on one file to inspect row structure
folder = r"d:\Trading\Entry Model Bot\Black Crows\Every signal"
files = glob.glob(os.path.join(folder, "*.xlsx"))
print(f"Found {len(files)} files in {folder}:")
for f in files:
    print(f" - {os.path.basename(f)}")
    rows = parse_xlsx_file(f)
    print(f"   Total rows: {len(rows)}")
    print("   Sample row 0-5:")
    for i in range(min(15, len(rows))):
        print(f"    Line {i}: {rows[i][:8]}")
    break
