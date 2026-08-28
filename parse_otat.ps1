$folder = "d:\Trading\Entry Model Bot\Black Crows\Every signal"
$files = Get-ChildItem -Path $folder -Filter "*.xlsx"

Write-Host "Found $($files.Count) files in $folder"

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
    Write-Host "`n=========================================="
    Write-Host "File: $($file.Name)"
    $rows = Get-XlsxRows -filePath $file.FullName
    Write-Host "Total XML Rows: $($rows.Count)"
    
    # Find table header
    $headerIdx = -1
    for ($i = 0; $i -lt $rows.Count; $i++) {
        $str = ($rows[$i] -join " ")
        if ($str -like "*Positions*" -or $str -like "*Deals*" -or $str -like "*Symbol*Type*Volume*") {
            Write-Host "Header at line $i : $str"
            $headerIdx = $i
        }
    }
    
    # Let's inspect first 10 data rows after header
    if ($headerIdx -ne -1) {
        for ($k = $headerIdx; $k -lt [Math]::Min($headerIdx + 10, $rows.Count); $k++) {
            $lineStr = $rows[$k] -join ' | '
            Write-Host "Row ${k}: ${lineStr}"
        }
    } else {
        for ($k = 0; $k -lt [Math]::Min(15, $rows.Count); $k++) {
            $lineStr = $rows[$k] -join ' | '
            Write-Host "Row ${k}: ${lineStr}"
        }
    }
}
