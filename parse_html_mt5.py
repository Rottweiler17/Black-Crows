import os
import glob
import pandas as pd
from bs4 import BeautifulSoup

folder = r"d:\Trading\Entry Model Bot\Black Crows\One trade per side"
files = glob.glob(os.path.join(folder, "*.xlsx"))

results = []

for f in files:
    fname = os.path.basename(f)
    print(f"Parsing {fname}...")
    is_gold = "XAUUSD" in fname.upper()
    is_1m = "1M" in fname.upper() and "3M" not in fname.upper()
    comm_per_lot = 7.0 if is_gold else 6.0
    
    with open(f, "r", encoding="utf-8", errors="ignore") as file_in:
        soup = BeautifulSoup(file_in.read(), "html.parser")
        
    rows = soup.find_all("tr")
    out_deals = []
    
    for r in rows:
        tds = r.find_all("td")
        if len(tds) >= 11:
            txts = [td.get_text(strip=True) for td in tds]
            if txts[4] == "out":
                try:
                    vol = float(txts[5].replace(" ", "").replace(",", "."))
                    pnl = float(txts[10].replace(" ", "").replace(",", "."))
                    out_deals.append({'volume': vol, 'profit': pnl})
                except Exception as e:
                    pass
                    
    df = pd.DataFrame(out_deals)
    total_trades = len(df)
    
    if total_trades == 0:
        print(f"No out deals found for {fname}")
        continue
        
    master_wins = len(df[df['profit'] > 0])
    master_losses = len(df[df['profit'] < 0])
    
    rec_wins = master_losses
    rec_win_rate = (rec_wins / total_trades) * 100.0
    
    total_vol = df['volume'].sum()
    master_pnl = df['profit'].sum()
    gross_edge = -master_pnl
    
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
            
        if row['profit'] > 0: # Receiver loss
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

res_df = pd.DataFrame(results)
print("\n" + "="*90)
print("     ONE TRADE PER SIDE JULY 2026 COMPREHENSIVE AUDIT")
print("="*90)
print(res_df.to_string(index=False))
res_df.to_csv(r"d:\Trading\Entry Model Bot\Black Crows\One_Trade_Per_Side_Audit_Results.csv", index=False)
