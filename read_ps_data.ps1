$files = @(
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR2.0 Reciever.xlsx"; Title = "Live Receiver (RR 2.0 Inversed Account)" },
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR2.0 Master.xlsx"; Title = "Live Master (RR 2.0 Demo Account)" },
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\Live data\XAUUSD 1M RR1.0 Reciever.xlsx"; Title = "Live Receiver (RR 1.0 Account)" },
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\Just Checked\XAUUSD 1M RR 2.0 July.xlsx"; Title = "Backtest (EVERY_SIGNAL Mode)" },
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\One trade per side\XAUUSD 1M RR 2.0 July (1 trade per side).xlsx"; Title = "Backtest (ONE_TRADE_PER_SIDE Mode)" },
    @{ Path = "d:\Trading\Entry Model Bot\Black Crows\Every signal\XAUUSD 1M RR 2.0 July.xlsx 1 at a time.xlsx"; Title = "Backtest (ONE_TRADE_AT_A_TIME Mode)" }
)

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

foreach ($item in $files) {
    if (-not (Test-Path $item.Path)) { continue }
    $rows = Get-XlsxRows -filePath $item.Path
    $headerIdx = -1
    for ($i = 0; $i -lt $rows.Count; $i++) {
        $str = ($rows[$i] -join " ")
        if ($str -like "*Time*Deal*Symbol*Type*Direction*Volume*Price*") { $headerIdx = $i; break }
    }
    if ($headerIdx -eq -1) { continue }
    
    $j23 = @(); $j24 = @()
    for ($k = $headerIdx + 1; $k -lt $rows.Count; $k++) {
        $r = $rows[$k]
        if ($r.Count -ge 11 -and $r[4] -eq "out") {
            if ($r[0] -like "*2026.07.23*") { $j23 += ,$r }
            if ($r[0] -like "*2026.07.24*") { $j24 += ,$r }
        }
    }
    
    function Get-Data ($deals) {
        if ($deals.Count -eq 0) { return @{ Count=0; Wins=0; Losses=0; WR="0%"; Gross=0; CS=0; Net=0 } }
        $w=0; $l=0; $g=0.0; $cs=0.0
        foreach ($d in $deals) {
            $p = [double]$d[10]
            $c = if ($d.Count -gt 8 -and $d[8] -ne "") { [double]$d[8] } else { 0.0 }
            $s = if ($d.Count -gt 9 -and $d[9] -ne "") { [double]$d[9] } else { 0.0 }
            $g += $p
            $cs += ($c + $s)
            if ($p -gt 0) { $w++ } else { $l++ }
        }
        $wr = [Math]::Round(($w / $deals.Count) * 100, 2)
        return @{ Count=$deals.Count; Wins=$w; Losses=$l; WR="$wr%"; Gross=[Math]::Round($g,2); CS=[Math]::Round($cs,2); Net=[Math]::Round($g+$cs,2) }
    }
    
    $d23 = Get-Data $j23
    $d24 = Get-Data $j24
    $dCb = Get-Data ($j23 + $j24)
    
    Write-Host "DATASET: $($item.Title)"
    Write-Host "July 23: Trades=$($d23.Count) Wins=$($d23.Wins) Losses=$($d23.Losses) WR=$($d23.WR) Gross=$($d23.Gross) CommSwap=$($d23.CS) Net=$($d23.Net)"
    Write-Host "July 24: Trades=$($d24.Count) Wins=$($d24.Wins) Losses=$($d24.Losses) WR=$($d24.WR) Gross=$($d24.Gross) CommSwap=$($d24.CS) Net=$($d24.Net)"
    Write-Host "COMBINED: Trades=$($dCb.Count) Wins=$($dCb.Wins) Losses=$($dCb.Losses) WR=$($dCb.WR) Gross=$($dCb.Gross) CommSwap=$($dCb.CS) Net=$($dCb.Net)"
    Write-Host "--------------------------------------------------------------------------------------------------"
}
