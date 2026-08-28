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

$headerIdx = -1
for ($i = 0; $i -lt $rows.Count; $i++) {
    $str = ($rows[$i] -join " ")
    if ($str -like "*Time*Deal*Symbol*Type*Direction*Volume*Price*") { $headerIdx = $i; break }
}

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

function Direct-Receiver-Analysis ($deals, $title) {
    $cnt = $deals.Count
    if ($cnt -eq 0) { return }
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
    $wr = [Math]::Round(($w / $cnt) * 100, 2)
    $net = $gross + $comm + $swap
    
    Write-Host "=========================================="
    Write-Host "📊 DIRECT LIVE RECEIVER ANALYSIS: $title"
    Write-Host "=========================================="
    Write-Host "Total Trades Completed: $cnt"
    Write-Host "Total Receiver Lot Volume: $vol Lots"
    Write-Host "Receiver Win/Loss: $w Wins / $l Losses"
    Write-Host "Receiver Win Rate: $wr%"
    Write-Host "Gross PnL (Before Costs): `$$([Math]::Round($gross, 2))"
    Write-Host "Commissions Paid: `$$([Math]::Round($comm, 2))"
    Write-Host "Swaps Paid: `$$([Math]::Round($swap, 2))"
    Write-Host "LIVE RECEIVER NET PROFIT: `$$([Math]::Round($net, 2))"
}

Direct-Receiver-Analysis -deals $j23 -title "July 23, 2026 (Live Receiver)"
Direct-Receiver-Analysis -deals $j24 -title "July 24, 2026 (Live Receiver)"
$titleComb = "July 23 and 24 Combined (Live Receiver)"
Direct-Receiver-Analysis -deals ($j23 + $j24) -title $titleComb
