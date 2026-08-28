import os
import glob
import zipfile
import xml.etree.ElementTree as ET
import pandas as pd

folder = r"d:\Trading\Entry Model Bot\Black Crows\One trade per side"
files = glob.glob(os.path.join(folder, "*.xlsx"))

results = []

for f in files:
    fname = os.path.basename(f)
    print(f"Fast zip parsing {fname}...", flush=True)
    is_gold = "XAUUSD" in fname.upper()
    is_1m = "1M" in fname.upper() and "3M" not in fname.upper()
    comm_per_lot = 7.0 if is_gold else 6.0
    
    try:
        with zipfile.ZipFile(f, 'r') as z:
            # Load shared strings
            shared_strings = []
            if 'xl/sharedStrings.xml' in z.namelist():
                ss_tree = ET.fromstring(z.read('xl/sharedStrings.xml'))
                for si in ss_tree.findall('{http://schemas.openxmlformats.org/spreadsheetml/2006/main}si'):
                    t = si.find('{http://schemas.openxmlformats.org/spreadsheetml/2006/main}t')
                    shared_strings.append(t.text if t is not None and t.text else "")
            
            # Load sheet1
            sheet_xml = z.read('xl/worksheets/sheet1.xml')
            sheet_tree = ET.fromstring(sheet_xml)
            
            rows_data = []
            sheetData = sheet_tree.find('{http://schemas.openxmlformats.org/spreadsheetml/2006/main}sheetData')
            for row in sheetData.findall('{http://schemas.openxmlformats.org/spreadsheetml/2006/main}row'):
                row_cells = []
                for c in row.findall('{http://schemas.openxmlformats.org/spreadsheetml/2006/main}c'):
                    t_attr = c.attrib.get('t', '')
                    v = c.find('{http://schemas.openxmlformats.org/spreadsheetml/2006/main}v')
                    val_text = v.text if v is not None else ""
                    if t_attr == 's' and val_text.isdigit():
                        idx = int(val_text)
                        val_text = shared_strings[idx] if idx < len(shared_strings) else ""
                    row_cells.append(val_text)
                rows_data.append(row_cells)
                
        out_deals = []
        for r in rows_data:
            if len(r) >= 11:
                # check if direction 'out'
                if 'out' in r:
                    out_idx = r.index('out')
                    if out_idx + 1 < len(r):
                        try:
                            vol = float(r[out_idx + 1].replace(' ', '').replace(',', '.'))
                            pnl = float(r[-1].replace(' ', '').replace(',', '.'))
                            out_deals.append({'volume': vol, 'profit': pnl})
                        except:
                            pass
                            
        df = pd.DataFrame(out_deals)
        total_trades = len(df)
        print(f" -> {fname}: Found {total_trades} deals", flush=True)
        
        if total_trades == 0:
            continue
            
        master_wins = len(df[df['profit'] > 0])
        master_losses = len(df[df['profit'] < 0])
        rec_wins = master_losses
        rec_win_rate = (rec_wins / total_trades) * 100.0
        
        total_vol = df['volume'].sum()
        gross_edge = -df['profit'].sum()
        
        commissions = total_vol * comm_per_lot
        slippage = total_vol * 1.0
        net_profit = gross_edge - commissions - slippage
        
        cum = 0.0
        peak = 0.0
        max_dd = 0.0
        curr_streak = 0
        max_streak = 0
        
        for idx, row in df.iterrows():
            rec_pnl = -row['profit'] - (row['volume'] * (comm_per_lot + 1.0))
            cum += rec_pnl
            if cum > peak:
                peak = cum
            dd = cum - peak
            if dd < max_dd:
                max_dd = dd
                
            if row['profit'] > 0: # Rec Loss
                curr_streak += 1
                if curr_streak > max_streak:
                    max_streak = curr_streak
            else:
                curr_streak = 0
                
        be_slip = (gross_edge - commissions) / (total_vol * (100.0 if is_gold else 10.0)) if total_vol > 0 else 0.0
        
        results.append({
            'Symbol': 'XAUUSD' if is_gold else fname.split()[0],
            'TF': '1M' if is_1m else '3M',
            'Trades': total_trades,
            'WinRate%': round(rec_win_rate, 2),
            'GrossEdge$': round(gross_edge, 2),
            'VolumeLots': round(total_vol, 2),
            'Commissions$': round(commissions, 2),
            'Slippage$': round(slippage, 2),
            'NetProfit$': round(net_profit, 2),
            'MaxDrawdown$': round(max_dd, 2),
            'MaxLossStreak': max_streak,
            'BESlippagePips': round(be_slip, 2)
        })
    except Exception as e:
        print(f"Error parsing {fname}: {e}", flush=True)

res_df = pd.DataFrame(results)
print("\n" + "="*95, flush=True)
print("     ONE TRADE PER SIDE JULY 2026 AUDIT RESULTS (FAST ZIP PARSER)", flush=True)
print("="*95, flush=True)
print(res_df.to_string(index=False), flush=True)

res_df.to_csv(r"d:\Trading\Entry Model Bot\Black Crows\One_Trade_Per_Side_Audit_Results.csv", index=False)
