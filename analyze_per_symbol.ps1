# Per-Symbol Detailed Analysis Script
param(
    [string]$FolderPath = "d:\Trading\Entry Model Bot\Black Crows\Just Checked",
    [string]$OutputFile = "Per_Symbol_Detailed_Analysis.md"
)

$excelFiles = Get-ChildItem -Path $FolderPath -Filter "*.xlsx"
$results = New-Object System.Collections.Generic.List[PSCustomObject]
$tempCsvPath = "$FolderPath\temp_symbol_analysis.csv"

foreach ($file in $excelFiles) {
    Write-Host "Analyzing $($file.Name)..."
    
    $excel = New-Object -ComObject Excel.Application
    $excel.Visible = $false
    $excel.DisplayAlerts = $false
    $excel.ScreenUpdating = $false
    
    $workbook = $excel.Workbooks.Open($file.FullName, 0, $true)
    $workbook.SaveAs($tempCsvPath, 6)
    $workbook.Close($false)
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($workbook) | Out-Null
    
    $excel.Quit()
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($excel) | Out-Null
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()
    
    $deals = New-Object System.Collections.Generic.List[PSCustomObject]
    $inDealsSection = $false
    
    foreach ($line in [System.IO.File]::ReadLines($tempCsvPath)) {
        if ($line.StartsWith("Time,Deal,Symbol")) { $inDealsSection = $true; continue }
        if ($inDealsSection -and [string]::IsNullOrWhiteSpace($line)) { $inDealsSection = $false; break }
        if ($inDealsSection -and $line.Contains(",out,")) {
            $parts = $line.Split(",")
            $timeStr = $parts[0]
            $symbolName = $parts[2]
            $vol = [double]($parts[5].Replace(" ", "").Replace("`t", ""))
            $profit = [double]($parts[10].Replace(" ", "").Replace("`t", ""))
            
            # Commission calculation: $7/lot for XAUUSD, $6/lot for Forex
            $commRate = 6.00
            if ($symbolName.Contains("XAU") -or $symbolName.Contains("GOLD")) {
                $commRate = 7.00
            }
            
            $comm = $vol * $commRate
            $slippageDrag = $vol * 1.00 # 0.1 pip slippage ($1/lot)
            $totalDrag = $comm + $slippageDrag
            
            $inverseGross = -$profit
            $trueNetProfit = $inverseGross - $totalDrag
            $date = [datetime]::ParseExact($timeStr, "yyyy.MM.dd HH:mm:ss", $null)
            
            $deals.Add([PSCustomObject]@{
                Date = $date
                Symbol = $symbolName
                Volume = $vol
                Profit = $trueNetProfit
                GrossProfit = $inverseGross
                Comm = $comm
                Slippage = $slippageDrag
                TotalDrag = $totalDrag
                IsWin = $trueNetProfit -gt 0
            })
        }
    }
    Remove-Item $tempCsvPath -Force
    
    if ($deals.Count -gt 0) {
        $deals = $deals | Sort-Object Date
        $totalTrades = $deals.Count
        $winsCount = ($deals | Where-Object { $_.IsWin }).Count
        $lossesCount = $totalTrades - $winsCount
        $winRate = [math]::Round(($winsCount / $totalTrades) * 100, 2)
        
        $totalGross = [math]::Round(($deals | Measure-Object GrossProfit -Sum).Sum, 2)
        $totalComm = [math]::Round(($deals | Measure-Object Comm -Sum).Sum, 2)
        $totalSlippage = [math]::Round(($deals | Measure-Object Slippage -Sum).Sum, 2)
        $totalDrag = [math]::Round(($deals | Measure-Object TotalDrag -Sum).Sum, 2)
        $totalNet = [math]::Round(($deals | Measure-Object Profit -Sum).Sum, 2)
        $totalVol = [math]::Round(($deals | Measure-Object Volume -Sum).Sum, 2)
        
        # Calculate streaks
        $maxWinStreak = 0; $maxLossStreak = 0; $curWin = 0; $curLoss = 0
        foreach ($d in $deals) {
            if ($d.IsWin) {
                $curWin++
                if ($curLoss -gt $maxLossStreak) { $maxLossStreak = $curLoss }
                $curLoss = 0
            } else {
                $curLoss++
                if ($curWin -gt $maxWinStreak) { $maxWinStreak = $curWin }
                $curWin = 0
            }
        }
        if ($curWin -gt $maxWinStreak) { $maxWinStreak = $curWin }
        if ($curLoss -gt $maxLossStreak) { $maxLossStreak = $curLoss }
        
        # Drawdown calculation
        $balance = 100000.0; $peak = $balance; $maxDD_usd = 0; $peakDate = $deals[0].Date; $maxDD_days = 0
        foreach ($d in $deals) {
            $balance += $d.Profit
            if ($balance -gt $peak) {
                $peak = $balance
                $ddDays = ($d.Date - $peakDate).TotalDays
                if ($ddDays -gt $maxDD_days) { $maxDD_days = $ddDays }
                $peakDate = $d.Date
            }
            $dd_usd = $peak - $balance
            if ($dd_usd -gt $maxDD_usd) { $maxDD_usd = $dd_usd }
        }
        $maxDD_percent = [math]::Round(($maxDD_usd / $peak) * 100, 2)
        $maxDD_usd = [math]::Round($maxDD_usd, 2)
        $maxDD_days = [math]::Round($maxDD_days, 1)
        
        # Break-Even Slippage
        $breakEvenSlippage = 0
        if ($totalVol -gt 0) {
            $breakEvenSlippage = [math]::Round(($totalGross - $totalComm) / ($totalVol * 10.00), 2)
        }
        
        $results.Add([PSCustomObject]@{
            FileName = $file.Name
            Symbol = $deals[0].Symbol
            Trades = $totalTrades
            Wins = $winsCount
            Losses = $lossesCount
            WinRate = $winRate
            GrossProfit = $totalGross
            Commissions = $totalComm
            Slippage = $totalSlippage
            TotalDrag = $totalDrag
            NetProfit = $totalNet
            TotalVolume = $totalVol
            MaxDD_USD = $maxDD_usd
            MaxDD_Percent = $maxDD_percent
            MaxDD_Days = $maxDD_days
            MaxWinStreak = $maxWinStreak
            MaxLossStreak = $maxLossStreak
            BreakEvenSlippage = $breakEvenSlippage
        })
    }
}

# Output Generation
$out = @()
$out += "# Per-Symbol Detailed Performance Analysis (July 2026)"
$out += "---"
$out += "## Master Symbol Comparison Table"
$out += ""
$out += "| Symbol & Timeframe | Trades | Win Rate % | Gross Edge ($) | Commissions ($) | Slippage ($) | Net Profit ($) | Max Drawdown | Max Loss Streak | BE Slippage |"
$out += "| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |"

foreach ($r in $results) {
    $tf = "3M"
    if ($r.FileName.Contains("1M")) { $tf = "1M" }
    
    $nameClean = $r.FileName.Replace(".xlsx", "")
    $out += "| **$nameClean** | $r.Trades | **$($r.WinRate)%** | +$($r.GrossProfit) | -$($r.Commissions) | -$($r.Slippage) | **+$($r.NetProfit)** | -$($r.MaxDD_USD) ($($r.MaxDD_Percent)%) | $($r.MaxLossStreak) | **$($r.BreakEvenSlippage) pips** |"
}

$outPath = Join-Path $FolderPath $OutputFile
$out | Out-File -FilePath $outPath -Encoding UTF8
Write-Host "Successfully generated $OutputFile!"
