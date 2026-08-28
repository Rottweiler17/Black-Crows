$folder = "d:\Trading\Entry Model Bot\Black Crows\One trade per side"
$csvFolder = "d:\Trading\Entry Model Bot\Black Crows\One trade per side\csv"

if (-not (Test-Path $csvFolder)) {
    New-Item -ItemType Directory -Path $csvFolder | Out-Null
}

$excel = New-Object -ComObject Excel.Application
$excel.Visible = $false
$excel.DisplayAlerts = $false

$files = Get-ChildItem -Path $folder -Filter "*.xlsx"

foreach ($file in $files) {
    Write-Host "Converting $($file.Name) to CSV..."
    $csvName = $file.Name -replace '\.xlsx$', '.csv'
    $csvPath = Join-Path $csvFolder $csvName
    
    $wb = $excel.Workbooks.Open($file.FullName)
    $wb.SaveAs($csvPath, 6) # 6 = xlCSV
    $wb.Close($false)
}

$excel.Quit()
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($excel) | Out-Null
Write-Host "All files converted to CSV successfully!"
