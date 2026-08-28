$files = @(
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR2.0 Reciever.xlsx"; Title = "XAUUSD 1M RR 2.0 Live Receiver (Forward-Test Account)" },
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR2.0 Master.xlsx"; Title = "XAUUSD 1M RR 2.0 Live Master (Demo Account)" },
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR1.0 Reciever.xlsx"; Title = "XAUUSD 1M RR 1.0 Live Receiver (Forward-Test Account)" },
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\Just Checked\XAUUSD 1M RR 2.0 July.xlsx"; Title = "XAUUSD 1M RR 2.0 Backtest (EVERY_SIGNAL Mode)" },
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\One trade per side\XAUUSD 1M RR 2.0 July (1 trade per side).xlsx"; Title = "XAUUSD 1M RR 2.0 Backtest (ONE_TRADE_PER_SIDE Mode)" },
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\Every signal\XAUUSD 1M RR 2.0 July.xlsx 1 at a time.xlsx"; Title = "XAUUSD 1M RR 2.0 Backtest (ONE_TRADE_AT_A_TIME Mode)" }
)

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

Write-Host "===================================================================================================="
Write-Host "                  EXACT XAUUSD (GOLD) JULY 23 & JULY 24 AUDIT PERFORMANCE REPORT                    "
Write-Host "===================================================================================================="

foreach ($item in $files) {
    if (-not (Test-Path $item.Path)) { continue }
    
    $rows = Get-XlsxRows -filePath $item.Path
    
    $headerIdx = -1
    for ($i = 0; $i -lt $rows.Count; $i++) {
        $str = ($rows[$i] -join " ")
        if ($str -like "*Time*Deal*Symbol*Type*Direction*Volume*Price*") {
            $headerIdx = $i
            break
        }
    }
    
    if ($headerIdx -eq -1) { continue }
    
    $j23 = @()
    $j24 = @()
    
    for ($k = $headerIdx + 1; $k -lt $rows.Count; $k++) {
        $r = $rows[$k]
        if ($r.Count -ge 11 -and $r[4] -eq "out") {
            $t = $r[0]
            if ($t -like "*2026.07.23*") { $j23 += ,$r }
            if ($t -like "*2026.07.24*") { $j24 += ,$r }
        }
    }
    
    function Get-Stats ($deals) {
        $cnt = $deals.Count
        if ($cnt -eq 0) { return [PSCustomObject]@{ Count = 0; Wins = 0; Losses = 0; WinRate = "0.00%"; Gross = 0.0; CommSwap = 0.0; Net = 0.0; Volume = 0.0 } }
        
        $w = 0; $l = 0; $g = 0.0; $cs = 0.0; $v = 0.0
        foreach ($d in $deals) {
            $vol = [double]$d[5]
            $pnl = [double]$d[10]
            $comm = if ($d.Count -gt 8 -and $d[8] -ne "") { [double]$d[8] } else { 0.0 }
            $swap = if ($d.Count -gt 9 -and $d[9] -ne "") { [double]$d[9] } else { 0.0 }
            
            $v += $vol
            $g += $pnl
            $cs += ($comm + $swap)
            
            if ($pnl -gt 0) { $w++ } else { $l++ }
        }
        $wr = [Math]::Round(($w / $cnt) * 100, 2)
        $net = $g + $cs
        return [PSCustomObject]@{
            Count = $cnt
            Wins = $w
            Losses = $l
            WinRate = "$wr%"
            Gross = [Math]::Round($g, 2)
            CommSwap = [Math]::Round($cs, 2)
            Net = [Math]::Round($net, 2)
            Volume = [Math]::Round($v, 2)
        }
    }
    
    $st23 = Get-Stats -deals $j23
    $st24 = Get-Stats -deals $j24
    $stComb = Get-Stats -deals ($j23 + $j24)
    
    Write-Host "`n📊 DATASET: $($item.Title)"
    Write-Host "   File: $(Split-Path $item.Path -Leaf)"
    Write-Host "   -------------------------------------------------------------------------------------------------"
    Write-Host "   DATE          | TRADES | WINS | LOSSES | WIN RATE % | GROSS PNL ($)   | COMM/SWAP ($)   | NET PNL ($)"
    Write-Host "   -------------------------------------------------------------------------------------------------"
    $l23 = ("   July 23, 2026 | {0,6} | {1,4} | {2,6} | {3,10} | ${4,11:F2} | ${5,12:F2} | ${6,10:F2}" -f $st23.Count, $st23.Wins, $st23.Losses, $st23.WinRate, $st23.Gross, $st23.CommSwap, $st23.Net)
    $l24 = ("   July 24, 2026 | {0,6} | {1,4} | {2,6} | {3,10} | ${4,11:F2} | ${5,12:F2} | ${6,10:F2}" -f $st24.Count, $st24.Wins, $st24.Losses, $st24.WinRate, $st24.Gross, $st24.CommSwap, $st24.Net)
    $lCb = ("   COMBINED TOTAL| {0,6} | {1,4} | {2,6} | {3,10} | ${4,11:F2} | ${5,12:F2} | ${6,10:F2}" -f $stComb.Count, $stComb.Wins, $stComb.Losses, $stComb.WinRate, $stComb.Gross, $stComb.CommSwap, $stComb.Net)
    
    Write-Host $l23
    Write-Host $l24
    Write-Host $lCb
    Write-Host "   -------------------------------------------------------------------------------------------------"
}
