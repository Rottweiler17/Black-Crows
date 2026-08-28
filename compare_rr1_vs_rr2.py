import os
import zipfile
import xml.etree.ElementTree as ET

rr1_filepath = r"d:\Trading\Entry Model Bot\Black Crows\July RR1.0 fo every signal.xlsx"
rr2_filepath = r"d:\Trading\Entry Model Bot\Black Crows\Just Checked\XAUUSD 1M RR 2.0 July.xlsx"

print(f"Parsing RR 1.0 file: {rr1_filepath}", flush=True)

def parse_xlsx_deals(filepath):
    if not os.path.exists(filepath):
        return []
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
    return deals

rr1_deals = parse_xlsx_deals(rr1_filepath)
rr2_deals = parse_xlsx_deals(rr2_filepath)

print(f"RR 1.0 Deals Count: {len(rr1_deals)}", flush=True)
print(f"RR 2.0 Deals Count: {len(rr2_deals)}", flush=True)

def analyze_dataset(deals, label, is_gold=True):
    cnt = len(deals)
    if cnt == 0:
        return {}
    master_wins = sum(1 for d in deals if float(d[10]) > 0)
    master_losses = cnt - master_wins
    master_wr = (master_wins / cnt) * 100.0
    master_pnl = sum(float(d[10]) for d in deals)
    total_vol = sum(float(d[5]) for d in deals)
    
    # Inversed Receiver Math
    inv_wins = master_losses
    inv_losses = master_wins
    inv_wr = (inv_wins / cnt) * 100.0
    inv_gross = -master_pnl
    
    # Costs ($7/lot Gold comm + 0.1 pip slippage = $1/lot)
    comm_rate = 7.0 if is_gold else 6.0
    commissions = total_vol * comm_rate
    slippage = total_vol * 1.0
    inv_net = inv_gross - commissions - slippage
    
    # Scaled for $1k Cent Account ($10 risk / 0.01 lot multiplier)
    cent_net = inv_net * 0.01 if is_gold else inv_net / 2.0
    
    return {
        "label": label,
        "count": cnt,
        "master_wins": master_wins,
        "master_losses": master_losses,
        "master_wr": round(master_wr, 2),
        "master_pnl": round(master_pnl, 2),
        "inv_wins": inv_wins,
        "inv_losses": inv_losses,
        "inv_wr": round(inv_wr, 2),
        "inv_gross": round(inv_gross, 2),
        "total_vol": round(total_vol, 2),
        "commissions": round(commissions, 2),
        "slippage": round(slippage, 2),
        "inv_net_master_scale": round(inv_net, 2),
        "cent_net_profit": round(cent_net, 2)
    }

st1 = analyze_dataset(rr1_deals, "Master RR 1.0 (1:1 Ratio)")
st2 = analyze_dataset(rr2_deals, "Master RR 2.0 (1:2 Ratio)")

print("\n==========================================================================")
print("             HEAD-TO-HEAD COMPARISON: MASTER RR 1.0 VS RR 2.0 (JULY)      ")
print("==========================================================================")

for st in [st1, st2]:
    if st:
        print(f"\n📊 {st['label']}:")
        print(f"   • Total Trades: {st['count']}")
        print(f"   • Master Failure Rate: {100 - st['master_wr']:.2f}% (Master Wins: {st['master_wins']} / Losses: {st['master_losses']})")
        print(f"   • Live Receiver Inverse Win Rate: {st['inv_wr']}% WINS")
        print(f"   • Inversed Gross Edge: ${st['inv_gross']:,.2f}")
        print(f"   • Total Volume: {st['total_vol']} Lots | Commissions: ${st['commissions']:,.2f} | Slippage: ${st['slippage']:,.2f}")
        print(f"   • Receiver True Net Profit ($100k Master Scale): ${st['inv_net_master_scale']:,.2f}")
        print(f"   • 💰 Live Cent Account Net Profit ($1k Deposit / $10 Risk): ${st['cent_net_profit']:,.2f}")

print("\nDONE!")
