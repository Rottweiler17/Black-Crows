import os
import glob
import zipfile
import xml.etree.ElementTree as ET

def parse_xlsx_deals(filepath):
    """Extract deals for July 23 and July 24 from XLSX MT5 report."""
    print(f"\n==========================================", flush=True)
    print(f"File: {os.path.basename(filepath)}", flush=True)
    print(f"Path: {filepath}", flush=True)
    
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
                
    # Filter July 23 and July 24 deals
    deals = []
    
    # Locate deals header
    header_idx = -1
    for i, r in enumerate(rows):
        line = " ".join(r)
        if "Time" in line and "Deal" in line and "Direction" in line:
            header_idx = i
            break
            
    if header_idx != -1:
        for r in rows[header_idx+1:]:
            if len(r) >= 11:
                time_str = r[0]
                if "2026.07.23" in time_str or "2026.07.24" in time_str:
                    deals.append(r)
                    
    print(f"Total July 23 & 24 deal entries found: {len(deals)}", flush=True)
    return deals

# Search for XAUUSD files
base_dir = r"d:\Trading\Entry Model Bot\Black Crows"
xau_files = []
for root, dirs, files in os.walk(base_dir):
    for f in files:
        if "XAUUSD" in f and (f.endswith(".xlsx") or f.endswith(".html") or f.endswith(".csv")):
            xau_files.append(os.path.join(root, f))

print(f"Found {len(xau_files)} XAUUSD data files across workspace:", flush=True)
for xf in xau_files:
    print(f" - {xf}", flush=True)

# Parse XLSX files
for xf in xau_files:
    if xf.endswith(".xlsx"):
        deals = parse_xlsx_deals(xf)
        if deals:
            # Analyze completed out deals
            out_deals = [d for d in deals if len(d) >= 11 and d[4] == 'out']
            print(f"   Completed Trades (out deals) on July 23-24: {len(out_deals)}", flush=True)
            
            j23_trades = [d for d in out_deals if "2026.07.23" in d[0]]
            j24_trades = [d for d in out_deals if "2026.07.24" in d[0]]
            
            print(f"   -> July 23, 2026 Trades: {len(j23_trades)}", flush=True)
            print(f"   -> July 24, 2026 Trades: {len(j24_trades)}", flush=True)
