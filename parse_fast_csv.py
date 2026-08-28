import os
import glob
import pandas as pd

folder = r"d:\Trading\Entry Model Bot\Black Crows\One trade per side"
files = glob.glob(os.path.join(folder, "*.xlsx"))

results = []

for f in files:
    fname = os.path.basename(f)
    print(f"Reading {fname}...", flush=True)
    is_gold = "XAUUSD" in fname.upper()
    is_1m = "1M" in fname.upper() and "3M" not in fname.upper()
    comm_per_lot = 7.0 if is_gold else 6.0
    
    try:
        df_raw = pd.read_excel(f, header=None)
        
        # Find rows where deal direction is in col 4 (index 4) or contains 'out'
        # In MT5 report Excel export:
        # Col 0: Time, Col 1: Deal, Col 2: Symbol, Col 3: Type, Col 4: Direction (in/out), Col 5: Volume, Col 6: Price, Col 10: Profit
        
        out_rows = []
        for idx, row in df_raw.iterrows():
            vals = [str(v).strip() for v in row if pd.notna(v)]
            if len(vals) >= 8:
                if 'out' in vals:
                    # locate out index
                    out_idx = vals.index('out')
                    if out_idx + 1 < len(vals) and out_idx + 5 < len(vals):
                        try:
                            vol = float(vals[out_idx + 1].replace(' ', '').replace(',', '.'))
                            pnl = float(vals[-1].replace(' ', '').replace(',', '.')) # Profit is last element
                            out_rows.append({'volume': vol, 'profit': pnl})
                        except:
                            pass
                            
        df_out = pd.DataFrame(out_rows)
        total_trades = len(df_out)
        print(f"  -> Found {total_trades} out deals in {fname}", flush=True)
        
        if total_trades == 0:
            continue
            
        master_wins = len(df_out[df_out['profit'] > 0])
        master_losses = len(df_out[df_out['profit'] < 0])
        rec_wins = master_losses
        rec_win_rate = (rec_wins / total_trades) * 100.0
        
        total_vol = df_out['volume'].sum()
        gross_edge = -df_out['profit'].sum()
        
        commissions = total_vol * comm_per_lot
        slippage = total_vol * 1.0
        net_profit = gross_edge - commissions - slippage
        
        cum = 0.0
        peak = 0.0
        max_dd = 0.0
        curr_streak = 0
        max_streak = 0
        
        for idx, row in df_out.iterrows():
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
        print(f"Error processing {fname}: {e}", flush=True)

res_df = pd.DataFrame(results)
print("\n" + "="*90, flush=True)
print("     ONE TRADE PER SIDE JULY 2026 AUDIT RESULTS", flush=True)
print("="*90, flush=True)
print(res_df.to_string(index=False), flush=True)
res_df.to_csv(r"d:\Trading\Entry Model Bot\Black Crows\One_Trade_Per_Side_Audit_Results.csv", index=False)
