import os
import zipfile
import xml.etree.ElementTree as ET

filepath = r"d:\Trading\Entry Model Bot\Black Crows\23, 24 every signal on xauusd 1000$ risk and RR2.0.xlsx"

print(f"Parsing user file: {filepath}", flush=True)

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

print(f"Total XML Rows in file: {len(rows)}", flush=True)

# Find Deals / Positions header
header_idx = -1
for i, r in enumerate(rows):
    line = " ".join(r)
    if "Time" in line and "Deal" in line and "Direction" in line:
        header_idx = i
        print(f"Found Deals Header at row {i}: {line[:100]}", flush=True)
        break

if header_idx == -1:
    # Try finding Orders or Positions header
    for i, r in enumerate(rows):
        line = " ".join(r)
        if "Symbol" in line and "Volume" in line:
            print(f"Found Header at row {i}: {line[:100]}", flush=True)

deals = []
if header_idx != -1:
    for r in rows[header_idx+1:]:
        if len(r) >= 11 and r[4] == 'out':
            deals.append(r)

print(f"Total Completed Deals ('out' direction): {len(deals)}", flush=True)

j23_deals = [d for d in deals if "2026.07.23" in d[0]]
j24_deals = [d for d in deals if "2026.07.24" in d[0]]

print(f"July 23 Deals: {len(j23_deals)}", flush=True)
print(f"July 24 Deals: {len(j24_deals)}", flush=True)

def calc_metrics(deal_list):
    if not deal_list:
        return {}
    cnt = len(deal_list)
    wins = sum(1 for d in deal_list if float(d[10]) > 0)
    losses = cnt - wins
    wr = (wins / cnt) * 100.0
    gross = sum(float(d[10]) for d in deal_list)
    comm = sum(float(d[8]) if len(d)>8 and d[8]!="" else 0.0 for d in deal_list)
    swap = sum(float(d[9]) if len(d)>9 and d[9]!="" else 0.0 for d in deal_list)
    vol = sum(float(d[5]) for d in deal_list)
    net = gross + comm + swap
    
    # Calculate Inversed Receiver Metrics
    inv_wins = losses
    inv_losses = wins
    inv_wr = (inv_wins / cnt) * 100.0
    inv_gross = -gross # Inversing raw PnL
    
    # Commission on Live Cent ($7/lot for Gold)
    # If this is Master Demo lots, live cent lots = master_lots * 0.01
    live_cent_comm = vol * 0.01 * -7.0
    live_cent_gross = inv_gross * 0.01
    live_cent_net = live_cent_gross + live_cent_comm
    
    return {
        "count": cnt,
        "master_wins": wins,
        "master_losses": losses,
        "master_wr": round(wr, 2),
        "master_gross": round(gross, 2),
        "master_comm": round(comm, 2),
        "master_swap": round(swap, 2),
        "master_net": round(net, 2),
        "vol_lots": round(vol, 2),
        "inv_wins": inv_wins,
        "inv_losses": inv_losses,
        "inv_wr": round(inv_wr, 2),
        "inv_gross": round(inv_gross, 2),
        "live_cent_gross": round(live_cent_gross, 2),
        "live_cent_comm": round(live_cent_comm, 2),
        "live_cent_net": round(live_cent_net, 2)
    }

m23 = calc_metrics(j23_deals)
m24 = calc_metrics(j24_deals)
mcomb = calc_metrics(deals)

out_text = []
out_text.append("==========================================================================================")
out_text.append("   EXACT AUDIT OF USER'S LIVELY TRADED FILE: 23, 24 every signal on xauusd 1000$ risk     ")
out_text.append("==========================================================================================\n")

for name, m in [("July 23, 2026", m23), ("July 24, 2026", m24), ("2-DAY COMBINED", mcomb)]:
    if m:
        out_text.append(f"📊 {name}:")
        out_text.append(f"   • Total Trades Executed: {m['count']}")
        out_text.append(f"   • Total Master Volume: {m['vol_lots']} Lots")
        out_text.append(f"   • Master Demo PnL: {m['master_wins']} Wins / {m['master_losses']} Losses (Master Win Rate: {m['master_wr']}%)")
        out_text.append(f"   • Master Gross PnL: ${m['master_gross']:,.2f} | Master Net PnL: ${m['master_net']:,.2f}")
        out_text.append(f"   ----------------------------------------------------------------------------------")
        out_text.append(f"   🏆 INVERSED RECEIVER PERFORMANCE (Live Execution):")
        out_text.append(f"   • Inverse Receiver Wins: {m['inv_wins']} Wins / {m['inv_losses']} Losses")
        out_text.append(f"   • Inverse Receiver Win Rate: {m['inv_wr']}% INVERSE WIN RATE!")
        out_text.append(f"   • Inverse Gross Edge (Master Account Scale): +${m['inv_gross']:,.2f}")
        out_text.append(f"   • 💰 Live Cent Account Net Profit ($1k Deposit / 0.01 Multiplier): +${m['live_cent_net']:,.2f}")
        out_text.append("\n")

summary_file = r"d:\Trading\Entry Model Bot\Black Crows\User_Lively_Traded_July_23_24_Audit.txt"
with open(summary_file, "w", encoding="utf-8") as f:
    f.write("\n".join(out_text))

print("PARSED USER FILE SUCCESSFULLY!")
