$filePath = "d:\Trading\Entry Model Bot\Black Crows\23, 24 every signal on xauusd 1000$ risk and RR2.0.xlsx"

Add-Type -AssemblyName System.IO.Compression.FileSystem

function Get-XlsxRows ($filePath) {
    $zip = [System.IO.Compression.ZipFile]::OpenRead($filePath)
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

$rows = Get-XlsxRows -filePath $filePath
Write-Host "Total XML Rows: $($rows.Count)"

$headerIdx = -1
for ($i = 0; $i -lt $rows.Count; $i++) {
    $str = ($rows[$i] -join " ")
    if ($str -like "*Time*Deal*Symbol*Type*Direction*Volume*Price*") { $headerIdx = $i; break }
}

Write-Host "Header Index: $headerIdx"

$j23 = @(); $j24 = @()
if ($headerIdx -ne -1) {
    for ($k = $headerIdx + 1; $k -lt $rows.Count; $k++) {
        $r = $rows[$k]
        if ($r.Count -ge 11 -and $r[4] -eq "out") {
            if ($r[0] -like "*2026.07.23*") { $j23 += ,$r }
            if ($r[0] -like "*2026.07.24*") { $j24 += ,$r }
        }
    }
}

function Analyze-Deals ($deals, $label) {
    $cnt = $deals.Count
    if ($cnt -eq 0) { Write-Host "No deals for $label"; return }
    
    $w = 0; $l = 0; $gross = 0.0; $comm = 0.0; $swap = 0.0; $vol = 0.0
    foreach ($d in $deals) {
        $v = [double]$d[5]
        $p = [double]$d[10]
        $c = if ($d.Count -gt 8 -and $d[8] -ne "") { [double]$d[8] } else { 0.0 }
        $s = if ($d.Count -gt 9 -and $d[9] -ne "") { [double]$d[9] } else { 0.0 }
        
        $vol += $v
        $gross += $p
        $comm += $c
        $swap += $s
        if ($p -gt 0) { $w++ } else { $l++ }
    }
    
    $masterWR = [Math]::Round(($w / $cnt) * 100, 2)
    $invWins = $l
    $invLosses = $w
    $invWR = [Math]::Round(($invWins / $cnt) * 100, 2)
    $invGross = -$gross
    
    # Scale for $1k Cent Account ($10 risk / 0.01 lot multiplier)
    $liveCentGross = [Math]::Round($invGross * 0.01, 2)
    $liveCentComm = [Math]::Round($vol * 0.01 * -7.0, 2)
    $liveCentNet = [Math]::Round($liveCentGross + $liveCentComm, 2)
    
    Write-Host "`n=== DATASET: $label ==="
    Write-Host "Total Trades Executed: $cnt"
    Write-Host "Total Master Lot Volume: $vol Lots"
    Write-Host "Master Demo Result: $w Wins / $l Losses (Master Win Rate: $masterWR%)"
    Write-Host "Master Gross PnL: `$$([Math]::Round($gross,2)) | Master Net PnL: `$$([Math]::Round($gross+$comm+$swap,2))"
    Write-Host "--------------------------------------------------------"
    Write-Host "🏆 INVERSED RECEIVER PERFORMANCE (Live Execution):"
    Write-Host "Inverse Receiver Wins: $invWins Wins / $invLosses Losses"
    Write-Host "Inverse Receiver Win Rate: $invWR% INVERSE WIN RATE!"
    Write-Host "Inverse Gross Edge (Master Scale): `$$([Math]::Round($invGross,2))"
    Write-Host "💰 Live Cent Account Net Profit (`$1k Deposit / 0.01 Lot Multiplier): `$$liveCentNet USD"
}

Analyze-Deals -deals $j23 -label "July 23, 2026"
Analyze-Deals -deals $j24 -label "July 24, 2026"
Analyze-Deals -deals ($j23 + $j24) -label "July 23 & 24 Combined (2-Day Total)"
