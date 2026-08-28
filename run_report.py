import os
import zipfile
import xml.etree.ElementTree as ET

def get_xlsx_rows(filepath):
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
    return rows

files = [
    (r"d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR2.0 Reciever.xlsx", "Live Receiver (Forward-Test)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR2.0 Master.xlsx", "Live Master (Demo Account)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\Just Checked\XAUUSD 1M RR 2.0 July.xlsx", "Backtest (EVERY_SIGNAL)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\One trade per side\XAUUSD 1M RR 2.0 July (1 trade per side).xlsx", "Backtest (ONE_TRADE_PER_SIDE)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\Every signal\XAUUSD 1M RR 2.0 July.xlsx 1 at a time.xlsx", "Backtest (ONE_TRADE_AT_A_TIME)")
]

lines = []
lines.append("==========================================================================================")
lines.append("                 EXACT XAUUSD (GOLD) JULY 23 & JULY 24 AUDIT PERFORMANCE REPORT           ")
lines.append("==========================================================================================\n")

for path, title in files:
    if os.path.exists(path):
        rows = get_xlsx_rows(path)
        header_idx = -1
        for i, r in enumerate(rows):
            line = " ".join(r)
            if "Time" in line and "Deal" in line and "Direction" in line:
                header_idx = i
                break
                
        if header_idx != -1:
            j23_deals = [r for r in rows[header_idx+1:] if len(r) >= 11 and r[4] == 'out' and "2026.07.23" in r[0]]
            j24_deals = [r for r in rows[header_idx+1:] if len(r) >= 11 and r[4] == 'out' and "2026.07.24" in r[0]]
            
            def stats(deals):
                if not deals: return {"count": 0, "wins": 0, "losses": 0, "win_rate": 0.0, "gross": 0.0, "comm_swap": 0.0, "net": 0.0}
                wins = sum(1 for d in deals if float(d[10]) > 0)
                losses = len(deals) - wins
                gross = sum(float(d[10]) for d in deals)
                comm_swap = sum((float(d[8]) if len(d)>8 and d[8]!="" else 0.0) + (float(d[9]) if len(d)>9 and d[9]!="" else 0.0) for d in deals)
                net = gross + comm_swap
                wr = (wins / len(deals)) * 100.0
                return {"count": len(deals), "wins": wins, "losses": losses, "win_rate": round(wr, 2), "gross": round(gross, 2), "comm_swap": round(comm_swap, 2), "net": round(net, 2)}
                
            s23 = stats(j23_deals)
            s24 = stats(j24_deals)
            scomb = stats(j23_deals + j24_deals)
            
            lines.append(f"📊 DATASET: {title}")
            lines.append(f"   File: {os.path.basename(path)}")
            lines.append("   " + "-"*90)
            lines.append("   DATE          | TRADES | WINS | LOSSES | WIN RATE % | GROSS PNL ($)   | COMM/SWAP ($)   | NET PNL ($)")
            lines.append("   " + "-"*90)
            lines.append(f"   July 23, 2026 | {s23['count']:6d} | {s23['wins']:4d} | {s23['losses']:6d} | {s23['win_rate']:9.2f}% | ${s23['gross']:13.2f} | ${s23['comm_swap']:13.2f} | ${s23['net']:12.2f}")
            lines.append(f"   July 24, 2026 | {s24['count']:6d} | {s24['wins']:4d} | {s24['losses']:6d} | {s24['win_rate']:9.2f}% | ${s24['gross']:13.2f} | ${s24['comm_swap']:13.2f} | ${s24['net']:12.2f}")
            lines.append(f"   COMBINED TOTAL| {scomb['count']:6d} | {scomb['wins']:4d} | {scomb['losses']:6d} | {scomb['win_rate']:9.2f}% | ${scomb['gross']:13.2f} | ${scomb['comm_swap']:13.2f} | ${scomb['net']:12.2f}")
            lines.append("   " + "-"*90 + "\n")

report_str = "\n".join(lines)
with open(r"d:\Trading\Entry Model Bot\Black Crows\July_23_24_XAUUSD_Audit_Report.txt", "w", encoding="utf-8") as f:
    f.write(report_str)

print("REPORT COMPLETED SUCCESSFULLY!")
