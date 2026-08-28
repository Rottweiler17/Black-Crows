$folder = "d:\Trading\Entry Model Bot\Black Crows"
$files = Get-ChildItem -Path $folder -Recurse -Include "*XAUUSD*.xlsx","*XAUUSD*.html","*XAUUSD*.csv"

Write-Host "Found $($files.Count) XAUUSD files across workspace:`n"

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

foreach ($file in $files) {
    if ($file.Extension -eq ".xlsx") {
        Write-Host "=========================================="
        Write-Host "Parsing XLSX: $($file.FullName)"
        $rows = Get-XlsxRows -filePath $file.FullName
        
        $j23_trades = @()
        $j24_trades = @()
        
        foreach ($r in $rows) {
            if ($r.Count -ge 11 -and $r[4] -eq "out") {
                $timeStr = $r[0]
                if ($timeStr -like "*2026.07.23*") { $j23_trades += ,$r }
                if ($timeStr -like "*2026.07.24*") { $j24_trades += ,$r }
            }
        }
        
        Write-Host "-> July 23, 2026 Completed Trades: $($j23_trades.Count)"
        Write-Host "-> July 24, 2026 Completed Trades: $($j24_trades.Count)"
        Write-Host "-> Total July 23-24 Trades: $($j23_trades.Count + $j24_trades.Count)"
    }
}
