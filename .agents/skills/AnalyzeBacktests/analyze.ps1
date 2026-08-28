param(
    [string]$FolderPath = ".",
    [string]$Filter = "*.xlsx",
    [string]$OutputFile = "Cumulative_Inverse_Analysis.md"
)
$FolderPath = (Resolve-Path $FolderPath).Path

Write-Host "Starting Cumulative Backtest Analysis for filter: $Filter..."
$excelFiles = Get-ChildItem -Path $FolderPath -Filter $Filter
if ($excelFiles.Count -eq 0) {
    Write-Host "No Excel files found matching '$Filter' in $FolderPath"
    exit
}

$deals = New-Object System.Collections.Generic.List[PSCustomObject]
$tempCsvPath = "$FolderPath\temp_analysis.csv"

foreach ($file in $excelFiles) {
    Write-Host "Processing $($file.Name)..."
    
    $excel = New-Object -ComObject Excel.Application
    $excel.Visible = $false
    $excel.DisplayAlerts = $false
    $excel.ScreenUpdating = $false
    
    $workbook = $excel.Workbooks.Open($file.FullName, 0, $true)
    $workbook.SaveAs($tempCsvPath, 6) # Save as CSV
    $workbook.Close($false)
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($workbook) | Out-Null
    
    $excel.Quit()
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($excel) | Out-Null
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()
    
    $inDealsSection = $false
    foreach ($line in [System.IO.File]::ReadLines($tempCsvPath)) {
        if ($line.StartsWith("Time,Deal,Symbol")) { $inDealsSection = $true; continue }
        if ($inDealsSection -and [string]::IsNullOrWhiteSpace($line)) { $inDealsSection = $false; break }
        if ($inDealsSection -and $line.Contains(",out,")) {
            $parts = $line.Split(",")
            $timeStr = $parts[0]
            $profit = [double]($parts[10].Replace(" ", "").Replace("`t", ""))
            $vol = [double]($parts[5].Replace(" ", "").Replace("`t", ""))
            
            $symbolName = $parts[2]
            $commRate = if ($symbolName -like "*XAU*" -or $symbolName -like "*GOLD*") { 7.00 } else { 6.00 }
            
            # Drag calculation ($7/lot for XAUUSD, $6/lot for Forex + 0.1 pips slippage = $1 per lot)
            $drag = ($vol * $commRate) + ($vol * 1.00)
            
            # Inverse calculation
            $inverseGross = -$profit
            $trueNetProfit = $inverseGross - $drag
            
            $date = [datetime]::ParseExact($timeStr, "yyyy.MM.dd HH:mm:ss", $null)
            
            $deals.Add([PSCustomObject]@{
                Date = $date
                Month = $date.ToString("yyyy-MM")
                Year = $date.Year
                DayOfWeek = $date.DayOfWeek
                Hour = $date.Hour
                Volume = $vol
                Profit = $trueNetProfit
                GrossProfit = $inverseGross
                Drag = $drag
                IsWin = $trueNetProfit -gt 0
            })
        }
    }
    Remove-Item $tempCsvPath -Force
}

# Sort chronologically
$deals = $deals | Sort-Object Date

# 1. Core Metrics Initialization
$totalTrades = $deals.Count
$totalNetProfit = 0.0
$totalGrossProfit = 0.0
$totalDrag = 0.0
$totalVolume = 0.0
$winsCount = 0
$lossesCount = 0
$sumWinProfit = 0.0
$sumLossProfit = 0.0

$asianSum = 0.0
$londonSum = 0.0
$nySum = 0.0

$monthlyStats = @{}
$yearlyStats = @{}
$dayStats = @{}

foreach ($d in $deals) {
    # Main stats
    $totalNetProfit += $d.Profit
    $totalGrossProfit += $d.GrossProfit
    $totalDrag += $d.Drag
    $totalVolume += $d.Volume
    if ($d.IsWin) {
        $winsCount++
        $sumWinProfit += $d.Profit
    } else {
        $lossesCount++
        $sumLossProfit += $d.Profit
    }
    
    # Session stats
    if ($d.Hour -ge 0 -and $d.Hour -lt 8) { $asianSum += $d.Profit }
    elseif ($d.Hour -ge 8 -and $d.Hour -lt 15) { $londonSum += $d.Profit }
    else { $nySum += $d.Profit }
    
    # Monthly stats
    $m = $d.Month
    if (-not $monthlyStats.ContainsKey($m)) {
        $monthlyStats[$m] = @{ Deals = New-Object System.Collections.Generic.List[PSCustomObject]; Net = 0.0; Gross = 0.0; Drag = 0.0; Wins = 0; Losses = 0 }
    }
    $mStat = $monthlyStats[$m]
    $mStat.Deals.Add($d)
    $mStat.Net += $d.Profit
    $mStat.Gross += $d.GrossProfit
    $mStat.Drag += $d.Drag
    if ($d.IsWin) { $mStat.Wins++ } else { $mStat.Losses++ }
    
    # Yearly stats
    $y = $d.Year
    if (-not $yearlyStats.ContainsKey($y)) {
        $yearlyStats[$y] = @{ Deals = New-Object System.Collections.Generic.List[PSCustomObject]; Net = 0.0; Gross = 0.0; Drag = 0.0; Wins = 0; Losses = 0 }
    }
    $yStat = $yearlyStats[$y]
    $yStat.Deals.Add($d)
    $yStat.Net += $d.Profit
    $yStat.Gross += $d.GrossProfit
    $yStat.Drag += $d.Drag
    if ($d.IsWin) { $yStat.Wins++ } else { $yStat.Losses++ }
    
    # Day stats
    $day = $d.DayOfWeek
    if (-not $dayStats.ContainsKey($day)) {
        $dayStats[$day] = @{ Deals = New-Object System.Collections.Generic.List[PSCustomObject]; Net = 0.0 }
    }
    $dayStats[$day].Deals.Add($d)
    $dayStats[$day].Net += $d.Profit
}

$winRate = [math]::Round(($winsCount / $totalTrades) * 100, 2)
$totalNetProfit = [math]::Round($totalNetProfit, 2)
$totalGrossProfit = [math]::Round($totalGrossProfit, 2)
$totalDrag = [math]::Round($totalDrag, 2)
$totalVolume = [math]::Round($totalVolume, 2)

$avgWin = if ($winsCount -gt 0) { [math]::Round($sumWinProfit / $winsCount, 2) } else { 0 }
$avgLoss = if ($lossesCount -gt 0) { [math]::Round($sumLossProfit / $lossesCount, 2) } else { 0 }

# Consecutive Streaks
$maxWinStreak = 0
$maxLossStreak = 0
$currentWinStreak = 0
$currentLossStreak = 0
$winStreaks = @{}
$lossStreaks = @{}

foreach ($d in $deals) {
    if ($d.IsWin) {
        $currentWinStreak++
        if ($currentLossStreak -gt 0) { 
            if ($currentLossStreak -gt $maxLossStreak) { $maxLossStreak = $currentLossStreak }
            if (-not $lossStreaks.ContainsKey($currentLossStreak)) { $lossStreaks[$currentLossStreak] = 0 }
            $lossStreaks[$currentLossStreak]++
            $currentLossStreak = 0 
        }
    } else {
        $currentLossStreak++
        if ($currentWinStreak -gt 0) { 
            if ($currentWinStreak -gt $maxWinStreak) { $maxWinStreak = $currentWinStreak }
            if (-not $winStreaks.ContainsKey($currentWinStreak)) { $winStreaks[$currentWinStreak] = 0 }
            $winStreaks[$currentWinStreak]++
            $currentWinStreak = 0 
        }
    }
}
if ($currentLossStreak -gt 0) {
    if (-not $lossStreaks.ContainsKey($currentLossStreak)) { $lossStreaks[$currentLossStreak] = 0 }
    $lossStreaks[$currentLossStreak]++
}
if ($currentWinStreak -gt 0) {
    if (-not $winStreaks.ContainsKey($currentWinStreak)) { $winStreaks[$currentWinStreak] = 0 }
    $winStreaks[$currentWinStreak]++
}

# Max Drawdown Calc
function Get-Drawdown ($groupDeals) {
    $balance = 1000000.00
    $peak = $balance
    $maxDD_usd = 0
    $peakDate = $groupDeals[0].Date
    $maxDrawdownDays = 0
    
    foreach ($d in $groupDeals) {
        $balance += $d.Profit
        if ($balance -gt $peak) { 
            $peak = $balance 
            $daysInDrawdown = ($d.Date - $peakDate).TotalDays
            if ($daysInDrawdown -gt $maxDrawdownDays) {
                $maxDrawdownDays = $daysInDrawdown
            }
            $peakDate = $d.Date
        }
        $dd_usd = $peak - $balance
        if ($dd_usd -gt $maxDD_usd) { $maxDD_usd = $dd_usd }
    }
    # Check final active drawdown
    $finalDD_days = ($groupDeals[-1].Date - $peakDate).TotalDays
    if ($finalDD_days -gt $maxDrawdownDays) { $maxDrawdownDays = $finalDD_days }

    return @([math]::Round($maxDD_usd, 2), [math]::Round(($maxDD_usd / $peak) * 100, 2), [math]::Round($maxDrawdownDays, 1))
}

$totalDD = Get-Drawdown $deals

# Slippage Break-Even Calc
# Formula: (GrossProfit - Commission) / (TotalVolume * 10)
$totalCommission = $totalVolume * 6.00
$breakEvenSlippage = ($totalGrossProfit - $totalCommission) / ($totalVolume * 10.00)
$breakEvenSlippage = [math]::Round($breakEvenSlippage, 2)



# Output Generation
$out = @()
$out += "# Cumulative Inverse Strategy Analysis"
$out += "### Analyzed $($excelFiles.Count) backtest files."
$out += "---"
$out += "## 1. Core Cumulative Metrics"
$out += "* **Total Trades Executed:** $totalTrades *(Wins: $winsCount / Losses: $lossesCount)*"
$out += "* **Inverse Win Rate:** $winRate %"
$out += "* **Gross Edge (Before Costs):** +`$$totalGrossProfit"
$out += "* **Total Execution Drag:** -`$$totalDrag"
$totalSlippage = $totalVolume * 1.00
$out += "  * *(Commissions: -`$$totalCommission | Slippage Assumed: -`$$totalSlippage)*"
$out += "* **TRUE NET PROFIT:** +`$$totalNetProfit"
$out += "* **Maximum Overall Drawdown:** -`$$($totalDD[0]) ($($totalDD[1]) %)"
$out += "* **Maximum Drawdown Duration (Recovery Time):** $($totalDD[2]) days"

$out += "`n## 2. Risk & Performance Ratios"
$out += "* **Average Winning Trade:** +`$$avgWin"
$out += "* **Average Losing Trade:** -`$$([math]::Abs($avgLoss))"
$out += "* **Maximum Consecutive Wins:** $maxWinStreak"
$out += "* **Maximum Consecutive Losses:** $maxLossStreak *(Crucial for psychology)*"

$out += "`n## 3. Advanced Quantitative Metrics"
$out += "### Streak Distribution"
$out += "| Streak Length | Win Streaks Count | Loss Streaks Count |"
$out += "| :--- | :--- | :--- |"
$maxStreakLen = [math]::Max($maxWinStreak, $maxLossStreak)
for ($i = 1; $i -le $maxStreakLen; $i++) {
    $wCount = if ($winStreaks.ContainsKey($i)) { $winStreaks[$i] } else { 0 }
    $lCount = if ($lossStreaks.ContainsKey($i)) { $lossStreaks[$i] } else { 0 }
    if ($wCount -gt 0 -or $lCount -gt 0) {
        $out += "| **$i in a row** | $wCount | $lCount |"
    }
}

$out += "`n## 4. Slippage Sensitivity Analysis"
$out += "* **Current Slippage Assumed:** 0.1 pips"
$out += "* **BREAK-EVEN SLIPPAGE:** **$breakEvenSlippage pips**"
$out += "*If average slippage on the VPS exceeds $breakEvenSlippage pips per trade, this strategy will begin losing money overall.*"

$asianSum = [math]::Round($asianSum, 2)
$londonSum = [math]::Round($londonSum, 2)
$nySum = [math]::Round($nySum, 2)

$out += "* **Asian Session (00:00 - 08:00):** +`$$asianSum"
$out += "* **London Session (08:00 - 15:00):** +`$$londonSum"
$out += "* **New York Session (15:00 - 23:00):** +`$$nySum"

$out += "`n## 6. Monthly Breakdown"
$out += "| Month | Trades | Wins | Losses | Net Profit | Max Drawdown | Gross Edge | Execution Drag |"
$out += "| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |"
$monthlyStats.Keys | Sort-Object | ForEach-Object {
    $m = $_
    $mStat = $monthlyStats[$m]
    $mTrades = $mStat.Deals.Count
    $mWins = $mStat.Wins
    $mLosses = $mStat.Losses
    $mNet = [math]::Round($mStat.Net, 2)
    $mGross = [math]::Round($mStat.Gross, 2)
    $mDrag = [math]::Round($mStat.Drag, 2)
    $dd = Get-Drawdown $mStat.Deals
    $out += "| **$m** | $mTrades | $mWins | $mLosses | +`$$mNet | -`$$($dd[0]) ($($dd[1]) %) | +`$$mGross | -`$$mDrag |"
}

$out += "`n## 7. Yearly Breakdown"
$out += "| Year | Trades | Wins | Losses | Net Profit | Max Drawdown | Gross Edge | Execution Drag |"
$out += "| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |"
$yearlyStats.Keys | Sort-Object | ForEach-Object {
    $y = $_
    $yStat = $yearlyStats[$y]
    $yTrades = $yStat.Deals.Count
    $yWins = $yStat.Wins
    $yLosses = $yStat.Losses
    $yNet = [math]::Round($yStat.Net, 2)
    $yGross = [math]::Round($yStat.Gross, 2)
    $yDrag = [math]::Round($yStat.Drag, 2)
    $dd = Get-Drawdown $yStat.Deals
    $out += "| **$y** | $yTrades | $yWins | $yLosses | +`$$yNet | -`$$($dd[0]) ($($dd[1]) %) | +`$$yGross | -`$$yDrag |"
}

$out += "`n## 8. Day of the Week Breakdown"
$dayStats.Keys | Sort-Object | ForEach-Object {
    $day = $_
    $dStat = $dayStats[$day]
    $sum = [math]::Round($dStat.Net, 2)
    $dd = Get-Drawdown $dStat.Deals
    $out += "* **${day}:** +`$$sum (Max DD: $($dd[1]) %)"
}

$outPath = Join-Path $FolderPath $OutputFile
$out | Out-File -FilePath $outPath -Encoding UTF8
Write-Host "Successfully generated $OutputFile!"
