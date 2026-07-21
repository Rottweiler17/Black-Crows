---
name: Analyze MT5 Inverse Backtests
description: Triggers whenever the user uploads or provides MT5 backtest Excel (.xlsx) files and asks for a data breakdown, profit analysis, or cumulative results for the inverse strategy.
---

# Analyze MT5 Inverse Backtests

The user frequently runs MT5 backtests on their Master strategy and exports them as `.xlsx` files. They need you to parse these files, invert the profits (since they are running an inverse copy trader), calculate real execution drag, and generate a comprehensive cumulative Markdown report.

## Execution Steps

1. **Locate the Files:** Identify all `.xlsx` files the user has provided or mentioned.
2. **Run the Analysis Script:** Run the powershell script located at `.agents/skills/AnalyzeBacktests/analyze.ps1`. Pass the folder containing the `.xlsx` files as an argument.
3. **Review the Output:** The script will convert the Excel files to CSVs, parse all the trades, calculate the inversed profits, win rates, execution drags ($6 comm, 0.1 pip slippage), max drawdowns, and output a detailed Markdown report.
4. **Present the Artifact:** The script generates `Cumulative_Inverse_Analysis.md`. Present this artifact to the user.

## Important Context
- The user is trading a "Three Black Crows" inverse strategy. 
- A loss on the provided backtests equals a win for the user's live account.
- The powershell script automatically handles the math, inversion, and drawdown calculations. 
