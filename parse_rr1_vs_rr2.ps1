$rr1Path = "d:\Trading\Entry Model Bot\Black Crows\July RR1.0 fo every signal.xlsx"
$rr2Path = "d:\Trading\Entry Model Bot\Black Crows\Just Checked\XAUUSD 1M RR 2.0 July.xlsx"

Add-Type -AssemblyName System.IO.Compression.FileSystem

function Get-XlsxRows ($filePath) {
    if (-not (Test-Path $filePath)) { return @() }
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

function Analyze-File ($path, $title) {
    $rows = Get-XlsxRows -filePath $path
    $headerIdx = -1
    for ($i = 0; $i -lt $rows.Count; $i++) {
        $str = ($rows[$i] -join " ")
        if ($str -like "*Time*Deal*Symbol*Type*Direction*Volume*Price*") { $headerIdx = $i; break }
    }
    if ($headerIdx -eq -1) { return }
    
    $deals = @()
    for ($k = $headerIdx + 1; $k -lt $rows.Count; $k++) {
        $r = $rows[$k]
        if ($r.Count -ge 11 -and $r[4] -eq "out") { $deals += ,$r }
    }
    
    $cnt = $deals.Count
    $w = 0; $l = 0; $gross = 0.0; $vol = 0.0
    foreach ($d in $deals) {
        $v = [double]$d[5]
        $p = [double]$d[10]
        $vol += $v
        $gross += $p
        if ($p -gt 0) { $w++ } else { $l++ }
    }
    
    $masterWR = [Math]::Round(($w / $cnt) * 100, 2)
    $invWins = $l
    $invLosses = $w
    $invWR = [Math]::Round(($invWins / $cnt) * 100, 2)
    $invGross = -$gross
    
    $comm = $vol * 7.0
    $slip = $vol * 1.0
    $invNet = $invGross - $comm - $slip
    $centNet = $invNet * 0.01
    
    Write-Host "=========================================="
    Write-Host "DATASET: $title"
    Write-Host "=========================================="
    Write-Host "Total Trades Executed: $cnt"
    Write-Host "Total Lot Volume: $([Math]::Round($vol, 2)) Lots"
    Write-Host "Master Demo Result: $w Wins / $l Losses"
    Write-Host "Master Win Rate: $masterWR%"
    Write-Host "Master Failure Rate: $(100 - $masterWR)%"
    Write-Host "------------------------------------------"
    Write-Host "INVERSED RECEIVER PERFORMANCE:"
    Write-Host "Inverse Receiver Wins: $invWins Wins / $invLosses Losses"
    Write-Host "Inverse Receiver Win Rate: $invWR%"
    Write-Host "Inversed Gross Edge: `$$([Math]::Round($invGross, 2))"
    Write-Host "Commissions Paid: `$$([Math]::Round($comm, 2))"
    Write-Host "Slippage Cost: `$$([Math]::Round($slip, 2))"
    Write-Host "Receiver True Net Profit (100k Master Scale): `$$([Math]::Round($invNet, 2))"
    Write-Host "Live Cent Account Net Profit (1k Deposit / 10 Risk): `$$([Math]::Round($centNet, 2)) USD"
    Write-Host " "
}

Analyze-File -path $rr1Path -title "Master RR 1.0 (1:1 Ratio - July Full Month)"
Analyze-File -path $rr2Path -title "Master RR 2.0 (1:2 Ratio - July Full Month)"
