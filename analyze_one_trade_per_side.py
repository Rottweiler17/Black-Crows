import os
import glob
import re
# pyrefly: ignore [missing-import]
from bs4 import BeautifulSoup
import pandas as pd

def parse_mt5_html_report(file_path):
    print(f"Parsing {os.path.basename(file_path)}...")
    with open(file_path, 'r', encoding='utf-8', errors='ignore') as f:
        content = f.read()
    
    soup = BeautifulSoup(content, 'html.parser')
    rows = soup.find_all('tr')
    
    deals = []
    headers = []
    
    # Locate deals table
    in_deals = False
    for r in rows:
        text = r.get_text(separator=" ", strip=True)
        if "Deals" in text:
            in_deals = True
            continue
        if "Positions" in text or "Orders" in text:
            if in_deals and len(deals) > 10:
                in_deals = False
        
        cols = [c.get_text(strip=True) for c in r.find_all(['td', 'th'])]
        if not cols:
            continue
            
        if in_deals:
            if "Time" in cols and "Deal" in cols:
                headers = cols
            elif len(cols) >= 10 and cols[0].replace('.', '').isdigit():
                deals.append(cols)
    
    if not deals:
        # Fallback for alternative MT5 report layout
        for r in rows:
            cols = [c.get_text(strip=True) for c in r.find_all(['td', 'th'])]
            if len(cols) >= 10 and cols[0].replace('.', '').isdigit():
                deals.append(cols)

    # Process deals
    # Typical columns: Time, Deal, Symbol, Type, Direction, Volume, Price, Order, Commission, Swap, Profit, Balance
    parsed_deals = []
    for d in deals:
        try:
            time_str = d[0]
            deal_id = d[1]
            symbol = d[2]
            type_str = d[3] # buy/sell
            dir_str = d[4]  # in/out/in/out
            vol = float(d[5].replace(' ', '').replace(',', '.'))
            price = float(d[6].replace(' ', '').replace(',', '.'))
            pnl = float(d[10].replace(' ', '').replace(',', '.')) if len(d) > 10 else 0.0
            
            parsed_deals.append({
                'time': time_str,
                'deal': deal_id,
                'symbol': symbol,
                'type': type_str,
                'direction': dir_str,
                'volume': vol,
                'price': price,
                'profit': pnl
            })
        except Exception as e:
            continue

    df = pd.DataFrame(parsed_deals)
    return df

# Main analysis
folder = r"d:\Trading\Entry Model Bot\Black Crows\One trade per side"
files = glob.glob(os.path.join(folder, "*.xlsx"))

results = []

for f in files:
    fname = os.path.basename(f)
    is_gold = "XAUUSD" in fname.upper()
    is_1m = "1M" in fname.upper() and "3M" not in fname.upper()
    
    # Capital and risk rules
    comm_per_lot = 7.0 if is_gold else 6.0
    slip_pts = 10.0
    pip_val_per_lot = 1.0 if is_gold else 10.0 # $1 per lot for 10 pts gold, $10 per lot for 1 pip fx
    
    df = parse_mt5_html_report(f)
    if df.empty:
        print(f"ERROR: Could not parse {fname}")
        continue
        
    out_deals = df[df['direction'] == 'out'].copy()
    total_trades = len(out_deals)
    
    # Master PnL is inverted for Receiver
    # Master Loss (profit < 0) -> Receiver WIN
    # Master Win (profit > 0) -> Receiver LOSS
    master_wins = len(out_deals[out_deals['profit'] > 0])
    master_losses = len(out_deals[out_deals['profit'] < 0])
    
    receiver_wins = master_losses
    receiver_losses = master_wins
    receiver_win_rate = (receiver_wins / total_trades * 100) if total_trades > 0 else 0.0
    
    # Volume and costs
    total_volume = out_deals['volume'].sum()
    total_commissions = total_volume * comm_per_lot
    total_slippage = total_volume * slip_pts * (0.10 if not is_gold else 0.10) # 0.1 pip = $1/lot FX, $1/lot Gold
    
    master_gross_pnl = out_deals['profit'].sum()
    inversed_gross_edge = -master_gross_pnl
    
    receiver_net_profit = inversed_gross_edge - total_commissions - total_slippage
    
    # Drawdown calculation on receiver cumulative curve
    out_deals['receiver_gross'] = -out_deals['profit']
    out_deals['receiver_cost'] = out_deals['volume'] * (comm_per_lot + 1.0)
    out_deals['receiver_net'] = out_deals['receiver_gross'] - out_deals['receiver_cost']
    
    out_deals['cum_net'] = out_deals['receiver_net'].cumsum()
    out_deals['peak'] = out_deals['cum_net'].cummax()
    out_deals['dd'] = out_deals['cum_net'] - out_deals['peak']
    max_dd = out_deals['dd'].min()
    
    # Streaks
    out_deals['rec_is_win'] = out_deals['profit'] < 0
    streaks = []
    curr_streak = 0
    for w in out_deals['rec_is_win']:
        if not w: # loss for receiver
            curr_streak += 1
        else:
            if curr_streak > 0:
                streaks.append(curr_streak)
            curr_streak = 0
    if curr_streak > 0:
        streaks.append(curr_streak)
    max_loss_streak = max(streaks) if streaks else 0
    
    # Break-even slippage
    be_slippage = (inversed_gross_edge - total_commissions) / (total_volume * (10.0 if not is_gold else 100.0)) if total_volume > 0 else 0
    
    results.append({
        'file': fname,
        'symbol': 'XAUUSD' if is_gold else fname.split()[0],
        'tf': '1M' if is_1m else '3M',
        'trades': total_trades,
        'rec_win_rate': receiver_win_rate,
        'gross_edge': inversed_gross_edge,
        'volume': total_volume,
        'commissions': total_commissions,
        'slippage': total_slippage,
        'net_profit': receiver_net_profit,
        'max_dd': max_dd,
        'max_loss_streak': max_loss_streak,
        'be_slippage_pips': be_slippage
    })

res_df = pd.DataFrame(results)
print("\n--- ONE TRADE PER SIDE JULY AUDIT RESULTS ---")
print(res_df.to_string())

res_df.to_csv(r"d:\Trading\Entry Model Bot\Black Crows\One_Trade_Per_Side_Audit_Results.csv", index=False)
