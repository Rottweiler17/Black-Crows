import os
import zipfile
import xml.etree.ElementTree as ET

filepath = "23, 24 every signal on xauusd 1000$ risk and RR2.0.xlsx"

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

j23 = [d for d in deals if "2026.07.23" in d[0]]
j24 = [d for d in deals if "2026.07.24" in d[0]]

def stats(d_list):
    cnt = len(d_list)
    if cnt == 0: return 0, 0, 0, 0.0, 0.0, 0.0, 0.0, 0.0
    w = sum(1 for d in d_list if float(d[10]) > 0)
    l = cnt - w
    wr = (w / cnt) * 100.0
    g = sum(float(d[10]) for d in d_list)
    c = sum(float(d[8]) if len(d)>8 and d[8]!="" else 0.0 for d in d_list)
    s = sum(float(d[9]) if len(d)>9 and d[9]!="" else 0.0 for d in d_list)
    v = sum(float(d[5]) for d in d_list)
    n = g + c + s
    return cnt, w, l, round(wr, 2), round(g, 2), round(c, 2), round(s, 2), round(n, 2), round(v, 2)

c23, w23, l23, wr23, g23, comm23, s23, n23, v23 = stats(j23)
c24, w24, l24, wr24, g24, comm24, s24, n24, v24 = stats(j24)
ccb, wcb, lcb, wrcb, gcb, commcb, scb, ncb, vcb = stats(deals)

out = []
out.append("# 📊 DIRECT LIVE RECEIVER ACCOUNT TRADE HISTORY AUDIT (JULY 23 & 24)\n")
out.append(f"*File:* `23, 24 every signal on xauusd 1000$ risk and RR2.0.xlsx`\n")
out.append("| Date | Trades Executed | Receiver Wins | Receiver Losses | Receiver Win Rate % | Gross PnL ($) | Commissions ($) | Swaps ($) | LIVE RECEIVER NET PROFIT ($) |")
out.append("| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |")
out.append(f"| **July 23, 2026** | {c23} | {w23} | {l23} | **{wr23:.2f}%** | ${g23:,.2f} | ${comm23:,.2f} | ${s23:,.2f} | **${n23:,.2f}** |")
out.append(f"| **July 24, 2026** | {c24} | {w24} | {l24} | **{wr24:.2f}%** | ${g24:,.2f} | ${comm24:,.2f} | ${s24:,.2f} | **${n24:,.2f}** |")
out.append(f"| 🏆 **2-DAY COMBINED** | **{ccb}** | **{wcb}** | **{lcb}** | **{wrcb:.2f}%** | **${gcb:,.2f}** | **${commcb:,.2f}** | **${scb:,.2f}** | **${ncb:,.2f}** |\n")

with open("Live_Receiver_July_23_24_Audit.md", "w", encoding="utf-8") as f:
    f.write("\n".join(out))

print("SUCCESSFULLY CREATED Live_Receiver_July_23_24_Audit.md")
