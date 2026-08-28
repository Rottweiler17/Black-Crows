import os
import glob
import pandas as pd
import openpyxl

folder = r"d:\Trading\Entry Model Bot\Black Crows\One trade per side"
files = glob.glob(os.path.join(folder, "*.xlsx"))

results = []

for f in files:
    fname = os.path.basename(f)
    print(f"Processing {fname}...")
    is_gold = "XAUUSD" in fname.upper()
    is_1m = "1M" in fname.upper() and "3M" not in fname.upper()
    
    wb = openpyxl.load_workbook(f, data_only=True)
    ws = wb.active
    
    rows = list(ws.iter_rows(values_only=True))
    
    # Locate deals
    deals = []
    in_deals = False
    
    for r in rows:
        if not r or r[0] is None:
            continue
        text = " ".join([str(cell) for cell in r if cell is not None])
        
        if "Deals" in text:
            in_deals = True
            continue
        if "Positions" in text or "Orders" in text:
            if in_deals and len(deals) > 5:
                in_deals = False
                
        if in_deals:
            # Check if row looks like a deal (e.g. date in col 0, direction in col 4)
            if len(r) >= 11 and r[4] in ['in', 'out']:
                try:
                    vol = float(str(r[5]).replace(' ', '').replace(',', '.'))
                    pnl = float(str(r[10]).replace(' ', '').replace(',', '.')) if r[10] is not None else 0.0
                    deals.append({
                        'direction': r[4],
                        'volume': vol,
                        'profit': pnl
                    })
                except Exception as e:
                    pass

    df = pd.DataFrame(deals)
    if df.empty:
        # Fallback search across all rows
        deals = []
        for r in rows:
            if r and len(r) >= 11 and r[4] in ['in', 'out']:
                try:
                    vol = float(str(r[5]).replace(' ', '').replace(',', '.'))
                    pnl = float(str(r[10]).replace(' ', '').replace(',', '.')) if r[10] is not None else 0.0
                    deals.append({
                        'direction': r[4],
                        'volume': vol,
                        'profit': pnl
                    })
                except Exception as e:
                    pass
        df = pd.DataFrame(deals)
        
    out_deals = df[df['direction'] == 'out'].copy()
    total_trades = len(out_deals)
    
    if total_trades == 0:
        print(f"WARNING: No out deals found in {fname}")
        continue
        
    # Receiver logic: Master Loss -> Receiver Win
    master_wins = len(out_deals[out_deals['profit'] > 0])
    master_losses = len(out_deals[out_deals['profit'] < 0])
    
    receiver_wins = master_losses
    receiver_win_rate = (receiver_wins / total_trades) * 100
    
    total_vol = out_deals['volume'].sum()
    master_gross_pnl = out_deals['profit'].sum()
    inversed_gross_edge = -master_gross_pnl
    
    # Capital & Costs
    comm_per_lot = 7.0 if is_gold else 6.0
    total_commissions = total_vol * comm_per_lot
    total_slippage = total_vol * 1.0 # 0.1 pip = $1/lot FX & Gold
    
    net_profit = inversed_gross_edge - total_commissions - total_slippage
    
    # Drawdown & streak
    cum = 0.0
    peak = 0.0
    max_dd = 0.0
    curr_streak = 0
    max_streak = 0
    
    for idx, row in out_deals.iterrows():
        trade_net = -row['profit'] - (row['volume'] * (comm_per_lot + 1.0))
        cum += trade_net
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
            
    be_slip = (inversed_gross_edge - total_commissions) / (total_vol * (100.0 if is_gold else 10.0)) if total_vol > 0 else 0
    
    results.append({
        'Symbol': 'XAUUSD' if is_gold else fname.split()[0],
        'TF': '1M' if is_1m else '3M',
        'Trades': total_trades,
        'WinRate%': round(receiver_win_rate, 2),
        'GrossEdge$': round(inversed_gross_edge, 2),
        'VolumeLots': round(total_vol, 2),
        'Commissions$': round(total_commissions, 2),
        'Slippage$': round(total_slippage, 2),
        'NetProfit$': round(net_profit, 2),
        'MaxDrawdown$': round(max_dd, 2),
        'MaxLossStreak': max_streak,
        'BESlippagePips': round(be_slip, 2)
    })

res_df = pd.DataFrame(results)
print("\n" + "="*80)
print("     ONE TRADE PER SIDE JULY 2026 BACKTEST AUDIT (8 DATASETS)")
print("="*80)
print(res_df.to_string(index=False))

res_df.to_csv(r"d:\Trading\Entry Model Bot\Black Crows\One_Trade_Per_Side_Audit_Results.csv", index=False)
