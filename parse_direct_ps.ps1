$folder = "d:\Trading\Entry Model Bot\Black Crows\One trade per side\csv"
$files = Get-ChildItem -Path $folder -Filter "*.csv"

$results = @()

foreach ($file in $files) {
    $isGold = $file.Name -like "*XAUUSD*"
    $is1M = ($file.Name -like "*1M*") -and ($file.Name -notlike "*3M*")
    $commPerLot = if ($isGold) { 7.0 } else { 6.0 }
    
    $lines = Get-Content $file.FullName
    
    $inDeals = $false
    $outDeals = @()
    
    foreach ($line in $lines) {
        if ($line -like "*Time,Deal,Symbol,Type,Direction*") {
            $inDeals = $true
            continue
        }
        if ($line -like "*Positions*" -or $line -like "*Orders*") {
            if ($inDeals -and $outDeals.Count -gt 2) {
                $inDeals = $false
            }
        }
        
        if ($inDeals) {
            $parts = $line.Split(',')
            if ($parts.Count -ge 11) {
                $dir = $parts[4].Trim('" ').Trim()
                if ($dir -eq "out") {
                    $volStr = $parts[5].Replace(' ', '').Replace(',', '.').Trim('" ')
                    $pnlStr = $parts[10].Replace(' ', '').Replace(',', '.').Trim('" ')
                    
                    [double]$vol = 0
                    [double]$pnl = 0
                    
                    if ([double]::TryParse($volStr, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$vol) -and
                        [double]::TryParse($pnlStr, [System.Globalization.NumberStyles]::Any, [System.Globalization.CultureInfo]::InvariantCulture, [ref]$pnl)) {
                        
                        $outDeals += [PSCustomObject]@{
                            Volume = $vol
                            MasterPnL = $pnl
                            RecPnL = -$pnl
                        }
                    }
                }
            }
        }
    }
    
    $tradeCount = $outDeals.Count
    if ($tradeCount -gt 0) {
        $masterWins = ($outDeals | Where-Object { $_.MasterPnL -gt 0 }).Count
        $masterLosses = ($outDeals | Where-Object { $_.MasterPnL -lt 0 }).Count
        
        $recWins = $masterLosses
        $recWinRate = [math]::Round(($recWins / $tradeCount) * 100, 2)
        
        $totalVol = ($outDeals | Measure-Object -Property Volume -Sum).Sum
        $grossEdge = -($outDeals | Measure-Object -Property MasterPnL -Sum).Sum
        
        $commissions = $totalVol * $commPerLot
        $slippage = $totalVol * 1.0 # 0.1 pip = $1/lot FX & Gold
        
        $netProfit = $grossEdge - $commissions - $slippage
        
        $cum = 0
        $peak = 0
        $maxDD = 0
        $currStreak = 0
        $maxStreak = 0
        
        foreach ($d in $outDeals) {
            $net = $d.RecPnL - ($d.Volume * ($commPerLot + 1.0))
            $cum += $net
            if ($cum -gt $peak) { $peak = $cum }
            $dd = $cum - $peak
            if ($dd -lt $maxDD) { $maxDD = $dd }
            
            if ($d.MasterPnL -gt 0) { # Rec Loss
                $currStreak++
                if ($currStreak -gt $maxStreak) { $maxStreak = $currStreak }
            } else {
                $currStreak = 0
            }
        }
        
        $pipMultiplier = if ($isGold) { 100.0 } else { 10.0 }
        $beSlip = if ($totalVol -gt 0) { ($grossEdge - $commissions) / ($totalVol * $pipMultiplier) } else { 0 }
        
        $sym = if ($isGold) { "XAUUSD" } else { $file.Name.Split(" ")[0] }
        $tf = if ($is1M) { "1M" } else { "3M" }
        
        $results += [PSCustomObject]@{
            Symbol = $sym
            Timeframe = $tf
            Trades = $tradeCount
            WinRate = "$recWinRate%"
            GrossEdge = [math]::Round($grossEdge, 2)
            VolumeLots = [math]::Round($totalVol, 2)
            Commissions = [math]::Round($commissions, 2)
            Slippage = [math]::Round($slippage, 2)
            NetProfit = [math]::Round($netProfit, 2)
            MaxDrawdown = [math]::Round($maxDD, 2)
            MaxStreak = $maxStreak
            BESlippagePips = [math]::Round($beSlip, 2)
        }
    }
}

$results | Format-Table -AutoSize
$results | Export-Csv -Path "d:\Trading\Entry Model Bot\Black Crows\One_Trade_Per_Side_Audit_Results.csv" -NoTypeInformation
