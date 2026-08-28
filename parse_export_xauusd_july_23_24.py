import os
import zipfile
import xml.etree.ElementTree as ET

def parse_deals(filepath):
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
            
    deals_j23 = []
    deals_j24 = []
    
    if header_idx != -1:
        for r in rows[header_idx+1:]:
            if len(r) >= 11 and r[4] == 'out':
                t = r[0]
                if "2026.07.23" in t:
                    deals_j23.append(r)
                elif "2026.07.24" in t:
                    deals_j24.append(r)
                    
    return deals_j23, deals_j24

def summarize(deals):
    if not deals:
        return 0, 0, 0, 0.0, 0.0, 0.0, 0.0
    cnt = len(deals)
    wins = sum(1 for d in deals if float(d[10]) > 0)
    losses = cnt - wins
    wr = (wins / cnt) * 100.0
    gross = sum(float(d[10]) for d in deals)
    cs = sum((float(d[8]) if len(d)>8 and d[8]!="" else 0.0) + (float(d[9]) if len(d)>9 and d[9]!="" else 0.0) for d in deals)
    net = gross + cs
    return cnt, wins, losses, round(wr, 2), round(gross, 2), round(cs, 2), round(net, 2)

files = [
    (r"d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR2.0 Reciever.xlsx", "Live Receiver (RR 2.0 Inversed)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR2.0 Master.xlsx", "Live Master (RR 2.0 Demo)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR1.0 Reciever.xlsx", "Live Receiver (RR 1.0 Inversed)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\Just Checked\XAUUSD 1M RR 2.0 July.xlsx", "Backtest (EVERY_SIGNAL)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\One trade per side\XAUUSD 1M RR 2.0 July (1 trade per side).xlsx", "Backtest (ONE_TRADE_PER_SIDE)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\Every signal\XAUUSD 1M RR 2.0 July.xlsx 1 at a time.xlsx", "Backtest (ONE_TRADE_AT_A_TIME)")
]

out = []
out.append("# 📊 EXACT XAUUSD (GOLD) JULY 23 & JULY 24 PERFORMANCE AUDIT REPORT\n")

for path, name in files:
    if os.path.exists(path):
        d23, d24 = parse_deals(path)
        c23, w23, l23, wr23, g23, cs23, n23 = summarize(d23)
        c24, w24, l24, wr24, g24, cs24, n24 = summarize(d24)
        c_cb, w_cb, l_cb, wr_cb, g_cb, cs_cb, n_cb = summarize(d23 + d24)
        
        out.append(f"### 📈 DATASET: {name}")
        out.append(f"*File:* `{os.path.basename(path)}`\n")
        out.append("| Date | Trades | Wins | Losses | Win Rate % | Gross PnL ($) | Commissions & Swaps ($) | Net PnL ($) |")
        out.append("| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |")
        out.append(f"| **July 23, 2026** | {c23} | {w23} | {l23} | **{wr23:.2f}%** | ${g23:,.2f} | ${cs23:,.2f} | **${n23:,.2f}** |")
        out.append(f"| **July 24, 2026** | {c24} | {w24} | {l24} | **{wr24:.2f}%** | ${g24:,.2f} | ${cs24:,.2f} | **${n24:,.2f}** |")
        out.append(f"| 🏆 **2-DAY COMBINED** | **{c_cb}** | **{w_cb}** | **{l_cb}** | **{wr_cb:.2f}%** | **${g_cb:,.2f}** | **${cs_cb:,.2f}** | **${n_cb:,.2f}** |\n")

with open(r"d:\Trading\Entry Model Bot\Black Crows\July_23_24_XAUUSD_Detailed_Audit_Report.md", "w", encoding="utf-8") as f:
    f.write("\n".join(out))

print("PARSING COMPLETE!")
