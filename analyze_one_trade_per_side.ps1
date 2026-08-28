$folder = "d:\Trading\Entry Model Bot\Black Crows\One trade per side"
$files = Get-ChildItem -Path $folder -Filter "*.xlsx"

$summaryList = @()

foreach ($file in $files) {
    Write-Host "Analyzing $($file.Name)..."
    
    $isGold = $file.Name -like "*XAUUSD*"
    $is1M = ($file.Name -like "*1M*") -and ($file.Name -notlike "*3M*")
    $commPerLot = if ($isGold) { 7.0 } else { 6.0 }
    
    $content = [System.IO.File]::ReadAllText($file.FullName)
    
    # Extract tr lines containing deal data
    $regex = '(?s)<tr[^>]*>(.*?)</tr>'
    $matches = [System.Text.RegularExpressions.Regex]::Matches($content, $regex)
    
    $outDeals = @()
    
    foreach ($m in $matches) {
        $rowText = $m.Groups[1].Value
        # Check if row has td elements
        $tdRegex = '(?s)<td[^>]*>(.*?)</td>'
        $tdMatches = [System.Text.RegularExpressions.Regex]::Matches($rowText, $tdRegex)
        
        if ($tdMatches.Count -ge 10) {
            $cols = @()
            foreach ($td in $tdMatches) {
                # strip html tags
                $val = [System.Text.RegularExpressions.Regex]::Replace($td.Groups[1].Value, '<[^>]+>', '').Trim()
                $cols += $val
            }
            
            # Check if direction is out
            if ($cols.Count -ge 11 -and $cols[4] -eq "out") {
                $volStr = $cols[5].Replace(' ', '').Replace(',', '.')
                $pnlStr = $cols[10].Replace(' ', '').Replace(',', '.')
                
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
        
        # Calculate drawdown & streak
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
        
        $beSlip = if ($totalVol -gt 0) { ($grossEdge - $commissions) / ($totalVol * (if ($isGold) { 100.0 } else { 10.0 })) } else { 0 }
        
        $summaryList += [PSCustomObject]@{
            FileName = $file.Name
            Symbol = if ($isGold) { "XAUUSD" } else { $file.Name.Split(" ")[0] }
            Timeframe = if ($is1M) { "1M" } else { "3M" }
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

$summaryList | Format-Table -AutoSize
$summaryList | Export-Csv -Path "d:\Trading\Entry Model Bot\Black Crows\One_Trade_Per_Side_Audit_Results.csv" -NoTypeInformation
