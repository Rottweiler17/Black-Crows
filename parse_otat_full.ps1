$folder = "d:\Trading\Entry Model Bot\Black Crows\Every signal"
$files = Get-ChildItem -Path $folder -Filter "*.xlsx"

Add-Type -AssemblyName System.IO.Compression.FileSystem

function Get-XlsxRows ($filePath) {
    $zip = [System.IO.Compression.ZipFile]::OpenRead($filePath)
    
    # Load sharedStrings
    $ssEntry = $zip.Entries | Where-Object { $_.FullName -eq 'xl/sharedStrings.xml' }
    $sharedStrings = @()
    if ($ssEntry) {
        $stream = $ssEntry.Open()
        $xml = [xml](New-Object System.IO.StreamReader($stream)).ReadToEnd()
        $stream.Close()
        
        $ns = New-Object System.Xml.XmlNamespaceManager($xml.NameTable)
        $ns.AddNamespace("s", "http://schemas.openxmlformats.org/spreadsheetml/2006/main")
        
        $nodes = $xml.SelectNodes("//s:si", $ns)
        foreach ($node in $nodes) {
            $t = $node.SelectSingleNode(".//s:t", $ns)
            if ($t) { $sharedStrings += $t.InnerText } else { $sharedStrings += "" }
        }
    }
    
    # Load Sheet1
    $sheetEntry = $zip.Entries | Where-Object { $_.FullName -eq 'xl/worksheets/sheet1.xml' }
    $stream = $sheetEntry.Open()
    $sheetXml = [xml](New-Object System.IO.StreamReader($stream)).ReadToEnd()
    $stream.Close()
    $zip.Dispose()
    
    $ns = New-Object System.Xml.XmlNamespaceManager($sheetXml.NameTable)
    $ns.AddNamespace("s", "http://schemas.openxmlformats.org/spreadsheetml/2006/main")
    
    $rows = $sheetXml.SelectNodes("//s:row", $ns)
    $parsedRows = @()
    
    foreach ($r in $rows) {
        $cells = $r.SelectNodes("s:c", $ns)
        $rowVals = @()
        foreach ($c in $cells) {
            $t = $c.getAttribute("t")
            $vNode = $c.SelectSingleNode("s:v", $ns)
            $val = if ($vNode) { $vNode.InnerText } else { "" }
            if ($t -eq "s" -and $val -ne "") {
                $idx = [int]$val
                if ($idx -lt $sharedStrings.Count) { $val = $sharedStrings[$idx] }
            }
            $rowVals += $val
        }
        $parsedRows += ,$rowVals
    }
    return $parsedRows
}

$results = @()

foreach ($file in $files) {
    $rows = Get-XlsxRows -filePath $file.FullName
    $isGold = $file.Name -like "*XAUUSD*"
    
    # Find Deals table start
    $dealsHeaderIdx = -1
    for ($i = 0; $i -lt $rows.Count; $i++) {
        $str = ($rows[$i] -join " ")
        if ($str -like "*Time*Deal*Symbol*Type*Direction*Volume*Price*") {
            $dealsHeaderIdx = $i
            break
        }
    }
    
    if ($dealsHeaderIdx -eq -1) { continue }
    
    $totalTrades = 0
    $recWins = 0
    $recLosses = 0
    $grossEdge = 0.0
    $totalVol = 0.0
    $recBalance = 0.0
    $recEquityCurve = @(0.0)
    $maxDD = 0.0
    $peak = 0.0
    
    $winStreak = 0
    $maxWinStreak = 0
    $lossStreak = 0
    $maxLossStreak = 0
    
    for ($k = $dealsHeaderIdx + 1; $k -lt $rows.Count; $k++) {
        $r = $rows[$k]
        if ($r.Count -lt 11) { continue }
        
        $dir = $r[4]
        if ($dir -eq "out") {
            $vol = [double]$r[5]
            $pnl = [double]$r[10]
            
            $totalTrades++
            $totalVol += $vol
            
            # Inverse Trade Math:
            # If Master lost ($pnl < 0), Receiver WON +abs($pnl)
            # If Master won ($pnl > 0), Receiver LOST -abs($pnl)
            $invPnL = -$pnl
            $grossEdge += $invPnL
            $recBalance += $invPnL
            $recEquityCurve += $recBalance
            
            if ($recBalance -gt $peak) { $peak = $recBalance }
            $dd = $recBalance - $peak
            if ($dd -lt $maxDD) { $maxDD = $dd }
            
            if ($pnl -lt 0) {
                # Master lost -> Receiver Won
                $recWins++
                $winStreak++
                $lossStreak = 0
                if ($winStreak -gt $maxWinStreak) { $maxWinStreak = $winStreak }
            } else {
                # Master won -> Receiver Lost
                $recLosses++
                $lossStreak++
                $winStreak = 0
                if ($lossStreak -gt $maxLossStreak) { $maxLossStreak = $lossStreak }
            }
        }
    }
    
    $winRate = if ($totalTrades -gt 0) { ($recWins / $totalTrades) * 100 } else { 0 }
    
    # Costs
    $commRate = if ($isGold) { 7.0 } else { 6.0 }
    $commissions = $totalVol * $commRate
    $slippage = $totalVol * 1.0 # 0.1 pip = $1/lot
    $netProfit = $grossEdge - $commissions - $slippage
    
    # Scale Gold for $1k Cent Account ($10 risk / 0.01 lot multiplier)
    $scaledNetProfit = if ($isGold) { $netProfit * 0.01 } else { $netProfit / 2.0 } # Normal FX $1k account is $10 risk (Demo was $20 risk)
    
    $pipMultiplier = if ($isGold) { 100.0 } else { 10.0 }
    $beSlip = if ($totalVol -gt 0) { ($grossEdge - $commissions) / ($totalVol * $pipMultiplier) } else { 0 }
    
    $sym = if ($isGold) { "XAUUSD" } else { $file.Name.Split(" ")[0] }
    
    $results += [PSCustomObject]@{
        Symbol = $sym
        Timeframe = "1M"
        Trades = $totalTrades
        WinRate = "$([Math]::Round($winRate, 2))%"
        GrossEdge = [Math]::Round($grossEdge, 2)
        VolumeLots = [Math]::Round($totalVol, 2)
        Commissions = [Math]::Round($commissions, 2)
        Slippage = [Math]::Round($slippage, 2)
        NetProfitRaw = [Math]::Round($netProfit, 2)
        NetProfitScaled = [Math]::Round($scaledNetProfit, 2)
        MaxDrawdown = [Math]::Round($maxDD, 2)
        MaxLossStreak = $maxLossStreak
        BESlippage = "$([Math]::Round($beSlip, 2)) pips"
    }
}

$results | Format-Table -AutoSize
