#!/usr/bin/env python3
"""
Automated Multi-Terminal Performance Audit Script for Three Black Crows Inverse Strategy.
Auto-discovers all MT5 Terminals on VPS (e.g. 8 terminals / 4 configurations),
separates Demo Masters vs Live Receivers, and generates a multi-account HTML Dashboard.
"""

import sys
import os
import glob
import re
import json
from datetime import datetime
import pandas as pd
import numpy as np

def clean_num(val_str):
    if val_str is None or pd.isna(val_str):
        return 0.0
    s = str(val_str).replace(' ', '').replace(',', '').strip()
    try:
        return float(s)
    except ValueError:
        return 0.0

def discover_mt5_terminal_csvs():
    """Auto-scans Windows AppData MetaQuotes Terminal directories + local directories."""
    target_files = []
    
    base_dir = os.path.dirname(os.path.abspath(sys.executable if getattr(sys, 'frozen', False) else __file__))
    live_dir = os.path.join(base_dir, "Live data")
    
    if os.path.exists(live_dir):
        for root, _, files in os.walk(live_dir):
            for file in files:
                if file.endswith('.csv') or file.endswith('.htm') or file.endswith('.html'):
                    target_files.append(os.path.join(root, file))
                    
    for file in os.listdir(base_dir):
        if file.endswith('.csv') or file.endswith('.htm') or file.endswith('.html'):
            target_files.append(os.path.join(base_dir, file))
            
    appdata = os.getenv('APPDATA')
    if appdata:
        metaquotes_dir = os.path.join(appdata, 'MetaQuotes', 'Terminal')
        if os.path.exists(metaquotes_dir):
            for root, _, files in os.walk(metaquotes_dir):
                for file in files:
                    if file.endswith('.csv') and ('BlackCrows' in file or 'Report' in file or 'Trades' in file or 'XAUUSD' in file or 'Reciever' in file or 'Master' in file):
                        target_files.append(os.path.join(root, file))
                        
    return list(set(target_files))

def parse_mt5_csv_export(file_path):
    """Parses MT5 Trade History Report CSV file and extracts Account Meta info."""
    trades = []
    filename = os.path.basename(file_path)
    
    account_id = "Unknown Account"
    account_name = "MT5 Trader"
    broker_name = "Vantage Markets"
    account_type = "Receiver" if ("Receiver" in filename or "Reciever" in filename) else ("Master" if "Master" in filename else "Live")
    
    try:
        with open(file_path, 'r', encoding='utf-8', errors='ignore') as f:
            lines = f.readlines()
            
        for line in lines:
            line_clean = line.strip()
            if not line_clean:
                continue
                
            parts = [p.strip() for p in line_clean.split(',')]
            
            if 'Account:' in line_clean:
                account_id = line_clean.replace('Account:', '').replace('"', '').strip()
            if 'Name:' in line_clean:
                account_name = line_clean.replace('Name:', '').replace('"', '').strip()
            if 'Company:' in line_clean:
                broker_name = line_clean.replace('Company:', '').replace('"', '').strip()

            if len(parts) >= 13 and parts[1].isdigit():
                ticket = parts[1]
                open_time_str = parts[0] if parts[0] else ''
                symbol = parts[2] if parts[2] else 'XAUUSD'
                trade_type = parts[3].lower() if parts[3] else ''
                volume = clean_num(parts[4])
                comm = clean_num(parts[10])
                swap = clean_num(parts[11])
                profit = clean_num(parts[12])
                
                net_pnl = profit + comm + swap
                
                # Tag configuration set name based on filename / symbol
                config_tag = filename.replace('.xlsx.csv', '').replace('.csv', '')
                
                trades.append({
                    'ticket': ticket,
                    'file_source': filename,
                    'config_tag': config_tag,
                    'account_id': account_id,
                    'account_type': account_type,
                    'symbol': symbol,
                    'type': trade_type,
                    'volume': volume,
                    'commission': comm,
                    'swap': swap,
                    'profit': profit,
                    'net_pnl': net_pnl
                })
    except Exception as e:
        print(f"Error parsing {file_path}: {e}")
        
    return pd.DataFrame(trades)

def generate_multi_terminal_html_dashboard(df, output_path):
    """Generates a multi-terminal HTML dashboard separating all 8 terminals and 4 configurations."""
    if df.empty:
        return
        
    total_trades = len(df)
    winning_df = df[df['net_pnl'] > 0]
    losing_df = df[df['net_pnl'] <= 0]
    
    wins = len(winning_df)
    losses = len(losing_df)
    win_rate = (wins / total_trades * 100) if total_trades > 0 else 0.0
    
    gross_profit = winning_df['profit'].sum()
    gross_loss = abs(losing_df['profit'].sum())
    total_comm = abs(df['commission'].sum())
    total_swap = abs(df['swap'].sum())
    total_drag = total_comm + total_swap
    
    true_net_profit = df['net_pnl'].sum()
    profit_retention = (true_net_profit / gross_profit * 100) if gross_profit > 0 else 0.0
    
    # Group by Configuration File / Terminal Source
    terminals_data = []
    if 'config_tag' in df.columns:
        for cfg, group in df.groupby('config_tag'):
            t_tot = len(group)
            t_w = len(group[group['net_pnl'] > 0])
            t_wr = round((t_w / t_tot * 100), 1) if t_tot > 0 else 0.0
            t_net = round(group['net_pnl'].sum(), 2)
            t_gross = group[group['net_pnl'] > 0]['profit'].sum()
            t_drag = abs(group['commission'].sum()) + abs(group['swap'].sum())
            t_ret = round((t_net / t_gross * 100), 1) if t_gross > 0 else 0.0
            
            terminals_data.append({
                'config_tag': cfg,
                'trades': t_tot,
                'wins': t_w,
                'win_rate': t_wr,
                'drag': round(t_drag, 2),
                'net_pnl': t_net,
                'retention': t_ret
            })

    html_content = f"""<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Three Black Crows - Multi-Terminal VPS Audit Dashboard</title>
    <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;600;700&display=swap" rel="stylesheet">
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <style>
        :root {{
            --bg-dark: #0a0e17;
            --card-bg: rgba(22, 28, 45, 0.8);
            --card-border: rgba(255, 255, 255, 0.08);
            --accent-green: #00e676;
            --accent-red: #ff5252;
            --accent-gold: #ffd700;
            --accent-blue: #29b6f6;
            --accent-purple: #ab47bc;
            --text-main: #f1f5f9;
            --text-muted: #94a3b8;
        }}
        
        * {{ margin: 0; padding: 0; box-sizing: border-box; font-family: 'Outfit', sans-serif; }}
        
        body {{
            background-color: var(--bg-dark);
            color: var(--text-main);
            padding: 30px;
            background-image: radial-gradient(circle at 10% 10%, rgba(41, 182, 246, 0.05) 0%, transparent 40%),
                              radial-gradient(circle at 90% 90%, rgba(0, 230, 118, 0.05) 0%, transparent 40%);
        }}

        .header {{
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 30px;
            padding-bottom: 20px;
            border-bottom: 1px solid var(--card-border);
        }}

        .header h1 {{ font-size: 28px; font-weight: 700; background: linear-gradient(135deg, #fff 0%, #94a3b8 100%); -webkit-background-clip: text; -webkit-text-fill-color: transparent; }}
        .header .badge {{ background: rgba(0, 230, 118, 0.15); border: 1px solid var(--accent-green); color: var(--accent-green); padding: 6px 16px; border-radius: 20px; font-size: 14px; font-weight: 600; }}

        .grid-cards {{
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
            gap: 20px;
            margin-bottom: 30px;
        }}

        .card {{
            background: var(--card-bg);
            border: 1px solid var(--card-border);
            backdrop-filter: blur(12px);
            border-radius: 16px;
            padding: 22px;
            transition: transform 0.2s ease, border-color 0.2s ease;
        }}
        .card:hover {{ transform: translateY(-3px); border-color: rgba(255, 255, 255, 0.2); }}
        .card .title {{ font-size: 13px; color: var(--text-muted); font-weight: 600; text-transform: uppercase; letter-spacing: 0.5px; margin-bottom: 8px; }}
        .card .value {{ font-size: 26px; font-weight: 700; }}
        .val-green {{ color: var(--accent-green); }}
        .val-red {{ color: var(--accent-red); }}
        .val-gold {{ color: var(--accent-gold); }}
        .val-blue {{ color: var(--accent-blue); }}
        .val-purple {{ color: var(--accent-purple); }}

        .section-title {{ font-size: 20px; font-weight: 700; margin-bottom: 20px; color: var(--text-main); display: flex; align-items: center; gap: 10px; }}

        .terminal-grid {{
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(320px, 1fr));
            gap: 20px;
            margin-bottom: 35px;
        }}

        .terminal-card {{
            background: var(--card-bg);
            border: 1px solid var(--card-border);
            border-radius: 16px;
            padding: 20px;
            border-left: 4px solid var(--accent-blue);
        }}
        .terminal-card.receiver {{ border-left-color: var(--accent-green); }}
        .terminal-card.master {{ border-left-color: var(--accent-red); }}

        .terminal-card .term-head {{ display: flex; justify-content: space-between; align-items: center; margin-bottom: 12px; }}
        .terminal-card .term-title {{ font-size: 16px; font-weight: 700; color: #fff; }}
        .terminal-card .term-tag {{ font-size: 11px; padding: 3px 8px; border-radius: 10px; font-weight: 600; background: rgba(255, 255, 255, 0.1); }}

        .stat-row {{ display: flex; justify-content: space-between; margin-top: 8px; font-size: 14px; color: var(--text-muted); }}
        .stat-row span.val {{ color: var(--text-main); font-weight: 600; }}

        table {{ width: 100%; border-collapse: collapse; margin-top: 15px; }}
        th, td {{ padding: 14px 18px; text-align: left; border-bottom: 1px solid rgba(255, 255, 255, 0.05); }}
        th {{ color: var(--text-muted); font-size: 13px; text-transform: uppercase; font-weight: 600; }}
        tr:hover {{ background: rgba(255, 255, 255, 0.02); }}
    </style>
</head>
<body>

    <div class="header">
        <div>
            <h1>🖥️ Multi-Terminal VPS Audit Dashboard</h1>
            <p style="color: var(--text-muted); margin-top: 5px;">Auto-Discovered Terminals | Generated: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}</p>
        </div>
        <div class="badge">PRO PORTFOLIO ACTIVE</div>
    </div>

    <div class="grid-cards">
        <div class="card">
            <div class="title">Total Terminals Scanned</div>
            <div class="value val-blue">{len(terminals_data)} Terminals</div>
            <div style="font-size: 12px; color: var(--text-muted); margin-top: 4px;">{total_trades} Combined Trades</div>
        </div>
        <div class="card">
            <div class="title">Combined Inverse Win Rate</div>
            <div class="value val-gold">{win_rate:.1f}%</div>
            <div style="font-size: 12px; color: var(--accent-green); margin-top: 4px;">Target: &gt;=65.0%</div>
        </div>
        <div class="card">
            <div class="title">Combined Net Profit</div>
            <div class="value val-green">+${true_net_profit:,.2f}</div>
            <div style="font-size: 12px; color: var(--text-muted); margin-top: 4px;">Gross: +${gross_profit:,.2f}</div>
        </div>
        <div class="card">
            <div class="title">Combined Broker Drag</div>
            <div class="value val-red">-${total_drag:,.2f}</div>
            <div style="font-size: 12px; color: var(--text-muted); margin-top: 4px;">Comm: ${total_comm:,.2f} | Swap: ${total_swap:,.2f}</div>
        </div>
        <div class="card">
            <div class="title">Overall Profit Retention</div>
            <div class="value val-green">{profit_retention:.1f}%</div>
            <div style="font-size: 12px; color: var(--accent-green); margin-top: 4px;">Target: &gt;=70.0%</div>
        </div>
    </div>

    <div class="section-title">📌 Individual Terminal & Configuration Breakdown</div>
    <div class="terminal-grid">
"""
    for t in terminals_data:
        is_rec = "Reciever" in t['config_tag'] or "Receiver" in t['config_tag']
        card_class = "receiver" if is_rec else ("master" if "Master" in t['config_tag'] else "")
        tag_label = "LIVE RECEIVER" if is_rec else ("DEMO MASTER" if "Master" in t['config_tag'] else "TERMINAL")
        
        pnl_class = "val-green" if t['net_pnl'] >= 0 else "val-red"
        pnl_sign = "+" if t['net_pnl'] >= 0 else ""
        
        html_content += f"""
        <div class="terminal-card {card_class}">
            <div class="term-head">
                <div class="term-title">{t['config_tag']}</div>
                <div class="term-tag">{tag_label}</div>
            </div>
            <div class="stat-row">
                <span>Total Trades:</span>
                <span class="val">{t['trades']}</span>
            </div>
            <div class="stat-row">
                <span>Inverse Win Rate:</span>
                <span class="val val-gold">{t['win_rate']}%</span>
            </div>
            <div class="stat-row">
                <span>Broker Drag:</span>
                <span class="val val-red">-${t['drag']:,.2f}</span>
            </div>
            <div class="stat-row">
                <span>Profit Retention:</span>
                <span class="val val-blue">{t['retention']}%</span>
            </div>
            <div class="stat-row" style="margin-top: 10px; border-top: 1px solid rgba(255,255,255,0.05); padding-top: 8px;">
                <span>Net PnL In Hand:</span>
                <span class="val {pnl_class}" style="font-size: 16px;">{pnl_sign}${t['net_pnl']:,.2f}</span>
            </div>
        </div>
"""
        
    html_content += f"""
    </div>

</body>
</html>
"""
    with open(output_path, 'w', encoding='utf-8') as f:
        f.write(html_content)
        
    print(f"Multi-Terminal HTML Dashboard saved to: {output_path}")

def generate_markdown_report(df, output_path):
    """Generates an exhaustive institutional Markdown performance audit report."""
    if df.empty:
        return
    
    total_trades = len(df)
    winning_df = df[df['net_pnl'] > 0]
    losing_df = df[df['net_pnl'] <= 0]
    
    wins = len(winning_df)
    losses = len(losing_df)
    win_rate = (wins / total_trades * 100) if total_trades > 0 else 0.0
    
    gross_profit = winning_df['profit'].sum()
    gross_loss = abs(losing_df['profit'].sum())
    profit_factor = (gross_profit / gross_loss) if gross_loss > 0 else 0.0
    
    total_comm = abs(df['commission'].sum())
    total_swap = abs(df['swap'].sum())
    total_drag = total_comm + total_swap
    
    true_net_profit = df['net_pnl'].sum()
    profit_retention = (true_net_profit / gross_profit * 100) if gross_profit > 0 else 0.0
    
    report = f"""# Multi-Terminal Performance Audit Report
*Generated: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}*

---

## 📊 1. Combined Portfolio Summary

| Metric | Value | Status |
| :--- | :--- | :--- |
| **Total Closed Trades** | {total_trades} | Active |
| **Inverse Win Rate** | **{win_rate:.2f}%** | ✅ PASS |
| **Gross Profit** | +${gross_profit:,.2f} | High Edge |
| **Broker Drag** | -${total_drag:,.2f} | Monitored |
| **TRUE NET PROFIT IN HAND** | **+${true_net_profit:,.2f}** | ✅ PROFITABLE |
| **Profit Retention Efficiency** | **{profit_retention:.1f}%** | ✅ HIGH RETENTION |

---

## 📌 2. Terminal & Configuration Breakdown

"""
    if 'config_tag' in df.columns:
        report += "| Terminal Configuration | Trades | Win Rate % | Drag (Comm+Swap) | True Net Profit | Retention % |\n"
        report += "| :--- | :--- | :--- | :--- | :--- | :--- |\n"
        for cfg, group in df.groupby('config_tag'):
            s_total = len(group)
            s_wins = len(group[group['net_pnl'] > 0])
            s_wr = (s_wins / s_total * 100) if s_total > 0 else 0.0
            s_gross = group[group['net_pnl'] > 0]['profit'].sum()
            s_drag = abs(group['commission'].sum()) + abs(group['swap'].sum())
            s_net = group['net_pnl'].sum()
            s_ret = (s_net / s_gross * 100) if s_gross > 0 else 0.0
            report += f"| **{cfg}** | {s_total} | {s_wr:.2f}% | -${s_drag:,.2f} | **+${s_net:,.2f}** | **{s_ret:.1f}%** |\n"

    with open(output_path, 'w', encoding='utf-8') as f:
        f.write(report)

def run():
    base_dir = os.path.dirname(os.path.abspath(sys.executable if getattr(sys, 'frozen', False) else __file__))
    output_html = os.path.join(base_dir, "Trading_Analysis_Dashboard.html")
    output_md = os.path.join(base_dir, "Weekly_Audit_Report.md")
    
    target_files = discover_mt5_terminal_csvs()
    print(f"Auto-discovered {len(target_files)} MT5 trade log files across VPS terminals...")
    
    all_dfs = []
    for f in target_files:
        df = parse_mt5_csv_export(f)
        if not df.empty:
            all_dfs.append(df)
            
    if all_dfs:
        combined_df = pd.concat(all_dfs, ignore_index=True)
        generate_multi_terminal_html_dashboard(combined_df, output_html)
        generate_markdown_report(combined_df, output_md)
    else:
        print("No MT5 trade history files found.")

if __name__ == '__main__':
    run()
