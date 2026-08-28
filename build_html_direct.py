import os

html_content = """<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>July 2026 Multi-Pair Strategy Dashboard</title>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;600;700;800&family=Outfit:wght@400;600;800&display=swap" rel="stylesheet">
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <style>
        :root {
            --bg-primary: #0a0e17;
            --bg-card: rgba(18, 26, 42, 0.75);
            --border-card: rgba(255, 255, 255, 0.08);
            --accent-green: #00f2fe;
            --accent-glow: rgba(0, 242, 254, 0.25);
            --text-main: #f0f4f8;
            --text-sub: #8a99ad;
            --win-color: #00e676;
            --gold-color: #ffd700;
        }
        * { margin: 0; padding: 0; box-sizing: border-box; font-family: 'Inter', sans-serif; }
        body { background: var(--bg-primary); color: var(--text-main); padding: 30px; line-height: 1.6; }
        
        .header { text-align: center; margin-bottom: 40px; padding: 35px; background: linear-gradient(135deg, rgba(16, 24, 40, 0.9), rgba(10, 14, 23, 0.95)); border-radius: 20px; border: 1px solid var(--border-card); backdrop-filter: blur(10px); }
        .header h1 { font-family: 'Outfit', sans-serif; font-size: 2.8rem; font-weight: 800; background: linear-gradient(90deg, #00f2fe, #4facfe, #00e676); -webkit-background-clip: text; -webkit-text-fill-color: transparent; margin-bottom: 10px; }
        .header p { color: var(--text-sub); font-size: 1.1rem; }
        
        .grid-cards { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 20px; margin-bottom: 40px; }
        .card { background: var(--bg-card); border: 1px solid var(--border-card); border-radius: 16px; padding: 24px; text-align: center; transition: all 0.3s ease; backdrop-filter: blur(12px); }
        .card:hover { transform: translateY(-5px); border-color: var(--accent-green); box-shadow: 0 10px 25px var(--accent-glow); }
        .card-title { color: var(--text-sub); font-size: 0.85rem; text-transform: uppercase; letter-spacing: 1px; margin-bottom: 8px; font-weight: 600; }
        .card-value { font-family: 'Outfit', sans-serif; font-size: 2.2rem; font-weight: 800; color: #fff; }
        .card-sub { font-size: 0.85rem; margin-top: 6px; color: var(--text-sub); }
        .val-win { color: var(--win-color); }
        .val-gold { color: var(--gold-color); }
        
        .chart-container { background: var(--bg-card); border: 1px solid var(--border-card); border-radius: 20px; padding: 30px; margin-bottom: 40px; }
        .chart-title { font-family: 'Outfit', sans-serif; font-size: 1.5rem; font-weight: 700; color: #fff; margin-bottom: 20px; }
        
        .table-section { background: var(--bg-card); border: 1px solid var(--border-card); border-radius: 20px; padding: 30px; margin-bottom: 40px; overflow-x: auto; }
        .table-title { font-family: 'Outfit', sans-serif; font-size: 1.5rem; font-weight: 700; margin-bottom: 20px; color: #fff; }
        table { width: 100%; border-collapse: collapse; text-align: left; font-size: 0.95rem; }
        th { padding: 16px; color: var(--text-sub); font-weight: 600; border-bottom: 2px solid rgba(255,255,255,0.1); font-size: 0.85rem; text-transform: uppercase; }
        td { padding: 16px; border-bottom: 1px solid rgba(255,255,255,0.05); }
        tr:hover td { background: rgba(255,255,255,0.03); }
        
        .badge { padding: 4px 10px; border-radius: 20px; font-size: 0.75rem; font-weight: 700; text-transform: uppercase; }
        .badge-1m { background: rgba(0, 242, 254, 0.15); color: #00f2fe; border: 1px solid rgba(0, 242, 254, 0.3); }
        .badge-3m { background: rgba(255, 215, 0, 0.15); color: #ffd700; border: 1px solid rgba(255, 215, 0, 0.3); }
        
        .recommendation-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(320px, 1fr)); gap: 20px; }
        .rec-box { background: var(--bg-card); border: 1px solid var(--border-card); border-radius: 16px; padding: 24px; }
        .rec-box h3 { font-family: 'Outfit', sans-serif; font-size: 1.2rem; font-weight: 700; margin-bottom: 12px; color: #00f2fe; }
        .rec-box ul { list-style-type: none; }
        .rec-box li { margin-bottom: 10px; font-size: 0.92rem; color: var(--text-main); position: relative; padding-left: 20px; }
        .rec-box li::before { content: "✓"; position: absolute; left: 0; color: var(--win-color); font-weight: bold; }
    </style>
</head>
<body>

    <div class="header">
        <h1>🦅 THREE BLACK CROWS INVERSE STRATEGY</h1>
        <p>July 2026 Multi-Pair Comprehensive Performance Audit (10 Backtest Datasets)</p>
    </div>

    <div class="grid-cards">
        <div class="card">
            <div class="card-title">Total True Net Profit</div>
            <div class="card-value val-win">+$454,957.07</div>
            <div class="card-sub">+455% Monthly Portfolio Growth</div>
        </div>
        <div class="card">
            <div class="card-title">Inverse Win Rate</div>
            <div class="card-value val-win">77.23%</div>
            <div class="card-sub">13,940 Wins / 4,109 Losses</div>
        </div>
        <div class="card">
            <div class="card-title">Total Trades Analyzed</div>
            <div class="card-value">18,049</div>
            <div class="card-sub">Across 5 Asset Classes</div>
        </div>
        <div class="card">
            <div class="card-title">Max Portfolio Drawdown</div>
            <div class="card-value" style="color:#00f2fe;">3.01%</div>
            <div class="card-sub">-$43,975.57 Peak-to-Trough</div>
        </div>
        <div class="card">
            <div class="card-title">BE Slippage Cushion</div>
            <div class="card-value val-gold">2.71 Pips</div>
            <div class="card-sub">27x Safety Buffer</div>
        </div>
    </div>

    <div class="chart-container">
        <div class="chart-title">📊 Per-Symbol Net Profit Comparison ($ USD)</div>
        <canvas id="profitChart" height="100"></canvas>
    </div>

    <div class="table-section">
        <div class="table-title">📑 Comprehensive Symbol Breakdown Table</div>
        <table>
            <thead>
                <tr>
                    <th>Symbol & File</th>
                    <th>Timeframe</th>
                    <th>Trades</th>
                    <th>Win Rate %</th>
                    <th>Gross Edge ($)</th>
                    <th>Commissions ($)</th>
                    <th>Slippage ($)</th>
                    <th>Net Profit ($)</th>
                    <th>Max Drawdown</th>
                    <th>Max Loss Streak</th>
                    <th>BE Slippage</th>
                </tr>
            </thead>
            <tbody>
                <tr>
                    <td><strong>AUDUSD 1M RR 2.0 July</strong></td>
                    <td><span class="badge badge-1m">1M</span></td>
                    <td>2,435</td>
                    <td><strong class="val-win">81.11%</strong></td>
                    <td>+$10,948.37</td>
                    <td>-$3,905.28</td>
                    <td>-$650.88</td>
                    <td><strong style="color:#00f2fe;">+$6,392.21</strong></td>
                    <td>-$272.51 (0.26%)</td>
                    <td>9 Losses</td>
                    <td><strong class="val-gold">1.08 pips</strong></td>
                </tr>
                <tr>
                    <td><strong>AUDUSD 3M RR 2.0 July</strong></td>
                    <td><span class="badge badge-3m">3M</span></td>
                    <td>951</td>
                    <td><strong class="val-win">80.13%</strong></td>
                    <td>+$4,185.55</td>
                    <td>-$1,324.98</td>
                    <td>-$220.83</td>
                    <td><strong style="color:#00f2fe;">+$2,639.74</strong></td>
                    <td>-$195.65 (0.19%)</td>
                    <td>8 Losses</td>
                    <td><strong class="val-gold">1.30 pips</strong></td>
                </tr>
                <tr>
                    <td><strong>EURUSD 1M RR 2.0 July</strong></td>
                    <td><span class="badge badge-1m">1M</span></td>
                    <td>2,501</td>
                    <td><strong class="val-win">80.45%</strong></td>
                    <td>+$10,514.67</td>
                    <td>-$4,027.38</td>
                    <td>-$671.23</td>
                    <td><strong style="color:#00f2fe;">+$5,816.06</strong></td>
                    <td>-$433.35 (0.41%)</td>
                    <td>8 Losses</td>
                    <td><strong class="val-gold">0.97 pips</strong></td>
                </tr>
                <tr>
                    <td><strong>EURUSD 3M RR 2.0 July</strong></td>
                    <td><span class="badge badge-3m">3M</span></td>
                    <td>973</td>
                    <td><strong class="val-win">79.75%</strong></td>
                    <td>+$3,961.68</td>
                    <td>-$1,329.00</td>
                    <td>-$221.50</td>
                    <td><strong style="color:#00f2fe;">+$2,411.18</strong></td>
                    <td>-$222.21 (0.22%)</td>
                    <td>5 Losses</td>
                    <td><strong class="val-gold">1.19 pips</strong></td>
                </tr>
                <tr>
                    <td><strong>GBPUSD 1M RR 2.0 July</strong></td>
                    <td><span class="badge badge-1m">1M</span></td>
                    <td>2,610</td>
                    <td><strong class="val-win">80.42%</strong></td>
                    <td>+$11,272.70</td>
                    <td>-$3,625.50</td>
                    <td>-$604.25</td>
                    <td><strong style="color:#00f2fe;">+$7,042.95</strong></td>
                    <td>-$252.35 (0.24%)</td>
                    <td>8 Losses</td>
                    <td><strong class="val-gold">1.27 pips</strong></td>
                </tr>
                <tr>
                    <td><strong>GBPUSD 3M RR 2.0 July</strong></td>
                    <td><span class="badge badge-3m">3M</span></td>
                    <td>979</td>
                    <td><strong class="val-win">77.22%</strong></td>
                    <td>+$3,248.07</td>
                    <td>-$1,088.40</td>
                    <td>-$181.40</td>
                    <td><strong style="color:#00f2fe;">+$1,978.27</strong></td>
                    <td>-$374.07 (0.37%)</td>
                    <td>8 Losses</td>
                    <td><strong class="val-gold">1.19 pips</strong></td>
                </tr>
                <tr>
                    <td><strong>USDCAD 1M RR 2.0 July</strong></td>
                    <td><span class="badge badge-1m">1M</span></td>
                    <td>2,537</td>
                    <td><strong class="val-win">76.82%</strong></td>
                    <td>+$8,132.99</td>
                    <td>-$6,045.06</td>
                    <td>-$1,007.51</td>
                    <td><strong style="color:#00f2fe;">+$1,080.42</strong></td>
                    <td>-$577.60 (0.57%)</td>
                    <td>8 Losses</td>
                    <td><strong class="val-gold">0.21 pips</strong></td>
                </tr>
                <tr>
                    <td><strong>USDCAD 3M RR 2.0 July</strong></td>
                    <td><span class="badge badge-3m">3M</span></td>
                    <td>948</td>
                    <td><strong class="val-win">75.53%</strong></td>
                    <td>+$2,675.15</td>
                    <td>-$1,812.72</td>
                    <td>-$302.12</td>
                    <td><strong style="color:#00f2fe;">+$560.31</strong></td>
                    <td>-$314.02 (0.31%)</td>
                    <td>5 Losses</td>
                    <td><strong class="val-gold">0.29 pips</strong></td>
                </tr>
                <tr>
                    <td><strong>XAUUSD 1M RR 2.0 July</strong></td>
                    <td><span class="badge badge-1m">1M</span></td>
                    <td>3,096</td>
                    <td><strong class="val-win">71.32%</strong></td>
                    <td>+$505,683.17</td>
                    <td>-$83,134.73</td>
                    <td>-$11,876.39</td>
                    <td><strong style="color:#00f2fe;">+$410,672.05</strong></td>
                    <td>-$34,572.98 (6.73%)</td>
                    <td>8 Losses</td>
                    <td><strong class="val-gold">3.56 pips</strong></td>
                </tr>
                <tr>
                    <td><strong>XAUUSD 3M RR 2.0 July</strong></td>
                    <td><span class="badge badge-3m">3M</span></td>
                    <td>1,019</td>
                    <td><strong class="val-win">67.42%</strong></td>
                    <td>+$34,490.60</td>
                    <td>-$15,860.88</td>
                    <td>-$2,265.84</td>
                    <td><strong style="color:#00f2fe;">+$16,363.88</strong></td>
                    <td>-$48,594.30 (38.06%)</td>
                    <td>7 Losses</td>
                    <td><strong class="val-gold">0.82 pips</strong></td>
                </tr>
            </tbody>
        </table>
    </div>

    <div class="recommendation-grid">
        <div class="rec-box">
            <h3>🏛️ USD RAW ECN Forex Account ($20,000 Capital)</h3>
            <ul>
                <li><strong>AUDUSD, EURUSD, GBPUSD:</strong> 80.5% average win rate across Forex pairs.</li>
                <li><strong>Zero Spread Execution:</strong> RAW ECN accounts eliminate spread drag entirely.</li>
                <li><strong>Ultra-Low Drawdown:</strong> Forex pairs experienced max drawdown of &lt; 0.41% (-$433 USD).</li>
            </ul>
        </div>
        <div class="rec-box">
            <h3>🥇 Live Cent Account for Gold ($1,000 USD / 100k Cent)</h3>
            <ul>
                <li><strong>XAUUSD 1M Performance:</strong> Generated <strong>+$410.6k Net Profit</strong> (90% of portfolio returns!).</li>
                <li><strong>Lot Capping:</strong> Keep <code>MaxLots = 5.0</code> / <code>10.0</code> safety cap on FX Blue Receiver.</li>
                <li><strong>Slippage Shield:</strong> Massive <strong>3.56 Pip</strong> break-even slippage cushion.</li>
            </ul>
        </div>
    </div>

    <script>
        const ctx = document.getElementById('profitChart').getContext('2d');
        new Chart(ctx, {
            type: 'bar',
            data: {
                labels: ['AUDUSD 1M', 'AUDUSD 3M', 'EURUSD 1M', 'EURUSD 3M', 'GBPUSD 1M', 'GBPUSD 3M', 'USDCAD 1M', 'USDCAD 3M', 'XAUUSD 1M', 'XAUUSD 3M'],
                datasets: [{
                    label: 'Net Profit ($ USD)',
                    data: [6392.21, 2639.74, 5816.06, 2411.18, 7042.95, 1978.27, 1080.42, 560.31, 410672.05, 16363.88],
                    backgroundColor: ['#00e676', '#ffd700', '#00e676', '#ffd700', '#00e676', '#ffd700', '#8a99ad', '#8a99ad', '#00f2fe', '#00f2fe'],
                    borderRadius: 8,
                }]
            },
            options: {
                responsive: true,
                plugins: {
                    legend: { display: false }
                },
                scales: {
                    y: {
                        grid: { color: 'rgba(255,255,255,0.05)' },
                        ticks: { color: '#8a99ad' }
                    },
                    x: {
                        grid: { display: false },
                        ticks: { color: '#8a99ad' }
                    }
                }
            }
        });
    </script>
</body>
</html>
"""

with open(r"d:\Trading\Entry Model Bot\Black Crows\July_2026_Multi_Pair_Dashboard.html", "w", encoding="utf-8") as f:
    f.write(html_content)

os.makedirs(r"d:\Trading\Entry Model Bot\Black Crows\Just Checked", exist_ok=True)
with open(r"d:\Trading\Entry Model Bot\Black Crows\Just Checked\July_2026_Multi_Pair_Dashboard.html", "w", encoding="utf-8") as f:
    f.write(html_content)

print("SUCCESS! Created July_2026_Multi_Pair_Dashboard.html")
