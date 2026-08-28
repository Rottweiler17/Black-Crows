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

def analyze_dataset(filepath, title):
    rows = get_xlsx_rows(filepath)
    
    header_idx = -1
    for i, r in enumerate(rows):
        line = " ".join(r)
        if "Time" in line and "Deal" in line and "Direction" in line:
            header_idx = i
            break
            
    if header_idx == -1:
        return None
        
    j23_deals = []
    j24_deals = []
    
    for r in rows[header_idx+1:]:
        if len(r) >= 11 and r[4] == 'out':
            time_str = r[0]
            if "2026.07.23" in time_str:
                j23_deals.append(r)
            elif "2026.07.24" in time_str:
                j24_deals.append(r)
                
    def calc_stats(deals):
        count = len(deals)
        if count == 0:
            return {"count": 0, "wins": 0, "losses": 0, "win_rate": 0.0, "gross": 0.0, "comm": 0.0, "swap": 0.0, "net": 0.0, "vol": 0.0}
            
        wins = 0
        losses = 0
        gross = 0.0
        comm = 0.0
        swap = 0.0
        vol = 0.0
        
        for d in deals:
            try:
                v = float(d[5])
                p = float(d[10])
                c = float(d[8]) if len(d) > 8 and d[8] != "" else 0.0
                s = float(d[9]) if len(d) > 9 and d[9] != "" else 0.0
            except ValueError:
                continue
                
            vol += v
            gross += p
            comm += c
            swap += s
            
            if p > 0:
                wins += 1
            else:
                losses += 1
                
        net = gross + comm + swap
        win_rate = (wins / count) * 100 if count > 0 else 0.0
        return {
            "count": count,
            "wins": wins,
            "losses": losses,
            "win_rate": round(win_rate, 2),
            "gross": round(gross, 2),
            "comm": round(comm, 2),
            "swap": round(swap, 2),
            "net": round(net, 2),
            "vol": round(vol, 2)
        }
        
    return {
        "title": title,
        "filename": os.path.basename(filepath),
        "j23": calc_stats(j23_deals),
        "j24": calc_stats(j24_deals),
        "comb": calc_stats(j23_deals + j24_deals)
    }

files = [
    (r"d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR2.0 Reciever.xlsx", "XAUUSD 1M RR 2.0 Live Receiver (Forward-Test Account)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR2.0 Master.xlsx", "XAUUSD 1M RR 2.0 Live Master (Demo Account)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR1.0 Reciever.xlsx", "XAUUSD 1M RR 1.0 Live Receiver (Forward-Test Account)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\Just Checked\XAUUSD 1M RR 2.0 July.xlsx", "XAUUSD 1M RR 2.0 Backtest (EVERY_SIGNAL Mode)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\One trade per side\XAUUSD 1M RR 2.0 July (1 trade per side).xlsx", "XAUUSD 1M RR 2.0 Backtest (ONE_TRADE_PER_SIDE Mode)"),
    (r"d:\Trading\Entry Model Bot\Black Crows\Every signal\XAUUSD 1M RR 2.0 July.xlsx 1 at a time.xlsx", "XAUUSD 1M RR 2.0 Backtest (ONE_TRADE_AT_A_TIME Mode)")
]

out_file = r"d:\Trading\Entry Model Bot\Black Crows\July_23_24_XAUUSD_Audit_Report.txt"
with open(out_file, "w", encoding="utf-8") as f:
    f.write("====================================================================================================\n")
    f.write("                  EXACT XAUUSD (GOLD) JULY 23 & JULY 24 AUDIT PERFORMANCE REPORT                    \n")
    f.write("====================================================================================================\n\n")

    for path, title in files:
        if os.path.exists(path):
            res = analyze_dataset(path, title)
            if res:
                f.write(f"📊 DATASET: {res['title']}\n")
                f.write(f"   File: {res['filename']}\n")
                f.write("   " + "-"*96 + "\n")
                f.write("   DATE          | TRADES | WINS | LOSSES | WIN RATE % | GROSS PNL ($)   | COMM/SWAP ($)   | NET PNL ($)\n")
                f.write("   " + "-"*96 + "\n")
                
                for key, name in [("j23", "July 23, 2026 "), ("j24", "July 24, 2026 "), ("comb", "COMBINED TOTAL")]:
                    st = res[key]
                    f.write(f"   {name} | {st['count']:6d} | {st['wins']:4d} | {st['losses']:6d} | {st['win_rate']:9.2f}% | ${st['gross']:13.2f} | ${st['comm']+st['swap']:13.2f} | ${st['net']:12.2f}\n")
                f.write("   " + "-"*96 + "\n\n")

print("SUCCESS! Output written to July_23_24_XAUUSD_Audit_Report.txt")
