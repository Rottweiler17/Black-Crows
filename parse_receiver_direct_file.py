import os
import zipfile
import xml.etree.ElementTree as ET

filepath = r"d:\Trading\Entry Model Bot\Black Crows\23, 24 every signal on xauusd 1000$ risk and RR2.0.xlsx"

print(f"Parsing direct Live Receiver file: {filepath}", flush=True)

with zipfile.ZipFile(filepath, 'r') as z:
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

header_idx = -1
for i, r in enumerate(rows):
    line = " ".join(r)
    if "Time" in line and "Deal" in line and "Direction" in line:
        header_idx = i
        break

deals = []
if header_idx != -1:
    for r in rows[header_idx+1:]:
        if len(r) >= 11 and r[4] == 'out':
            deals.append(r)

print(f"Total Completed Deals in Receiver File: {len(deals)}")

j23_deals = [d for d in deals if "2026.07.23" in d[0]]
j24_deals = [d for d in deals if "2026.07.24" in d[0]]

def analyze_receiver_deals(deal_list, label):
    if not deal_list:
        return
    cnt = len(deal_list)
    wins = 0
    losses = 0
    gross_pnl = 0.0
    commissions = 0.0
    swaps = 0.0
    volume = 0.0
    
    print(f"\n--- {label} ---")
    print("Sample 5 deals:")
    for d in deal_list[:5]:
        print("  ", d)
        
    for d in deal_list:
        try:
            vol = float(d[5])
            pnl = float(d[10])
            c = float(d[8]) if len(d) > 8 and d[8] != "" else 0.0
            s = float(d[9]) if len(d) > 9 and d[9] != "" else 0.0
        except ValueError:
            continue
            
        volume += vol
        gross_pnl += pnl
        commissions += c
        swaps += s
        
        if pnl > 0:
            wins += 1
        else:
            losses += 1
            
    net_pnl = gross_pnl + commissions + swaps
    win_rate = (wins / cnt) * 100 if cnt > 0 else 0
    
    print(f"Trades: {cnt}")
    print(f"Volume: {volume:.2f} Lots")
    print(f"Receiver Wins: {wins} | Receiver Losses: {losses} | Receiver Win Rate: {win_rate:.2f}%")
    print(f"Gross PnL: ${gross_pnl:,.2f}")
    print(f"Commissions: ${commissions:,.2f} | Swaps: ${swaps:,.2f}")
    print(f"Net PnL (After Costs): ${net_pnl:,.2f}")

analyze_receiver_deals(j23_deals, "July 23, 2026 Receiver Trade History")
analyze_receiver_deals(j24_deals, "July 24, 2026 Receiver Trade History")
analyze_receiver_deals(deals, "Combined July 23-24 Receiver Trade History")
