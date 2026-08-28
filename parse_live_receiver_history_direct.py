import os
import zipfile
import xml.etree.ElementTree as ET

filepath = r"d:\Trading\Entry Model Bot\Black Crows\23, 24 every signal on xauusd 1000$ risk and RR2.0.xlsx"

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

j23_deals = [d for d in deals if "2026.07.23" in d[0]]
j24_deals = [d for d in deals if "2026.07.24" in d[0]]

def get_receiver_stats(deal_list):
    cnt = len(deal_list)
    if cnt == 0:
        return {"cnt": 0, "wins": 0, "losses": 0, "wr": 0.0, "gross": 0.0, "comm": 0.0, "swap": 0.0, "net": 0.0, "vol": 0.0}
    wins = 0
    losses = 0
    gross = 0.0
    comm = 0.0
    swap = 0.0
    vol = 0.0
    
    for d in deal_list:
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
    wr = (wins / cnt) * 100.0
    return {
        "cnt": cnt,
        "wins": wins,
        "losses": losses,
        "wr": round(wr, 2),
        "gross": round(gross, 2),
        "comm": round(comm, 2),
        "swap": round(swap, 2),
        "net": round(net, 2),
        "vol": round(vol, 2)
    }

s23 = get_receiver_stats(j23_deals)
s24 = get_receiver_stats(j24_deals)
scb = get_receiver_stats(deals)

out = []
out.append("# 📊 DIRECT LIVE RECEIVER ACCOUNT PERFORMANCE AUDIT (JULY 23 & 24)\n")
out.append(f"*Attached File:* `23, 24 every signal on xauusd 1000$ risk and RR2.0.xlsx`\n")

out.append("| Date | Trades Executed | Receiver Wins | Receiver Losses | Receiver Win Rate % | Gross PnL ($) | Commissions ($) | Swaps ($) | LIVE NET PROFIT ($) |")
out.append("| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |")
out.append(f"| **July 23, 2026** | {s23['cnt']} | {s23['wins']} | {s23['losses']} | **{s23['wr']:.2f}%** | ${s23['gross']:,.2f} | ${s23['comm']:,.2f} | ${s23['swap']:,.2f} | **${s23['net']:,.2f}** |")
out.append(f"| **July 24, 2026** | {s24['cnt']} | {s24['wins']} | {s24['losses']} | **{s24['wr']:.2f}%** | ${s24['gross']:,.2f} | ${s24['comm']:,.2f} | ${s24['swap']:,.2f} | **${s24['net']:,.2f}** |")
out.append(f"| 🏆 **2-DAY COMBINED** | **{scb['cnt']}** | **{scb['wins']}** | **{scb['losses']}** | **{scb['wr']:.2f}%** | **${scb['gross']:,.2f}** | **${scb['comm']:,.2f}** | **${scb['swap']:,.2f}** | **${scb['net']:,.2f}** |\n")

with open(r"d:\Trading\Entry Model Bot\Black Crows\Live_Receiver_July_23_24_Audit.md", "w", encoding="utf-8") as f:
    f.write("\n".join(out))

print("LIVE RECEIVER AUDIT COMPLETED!")
