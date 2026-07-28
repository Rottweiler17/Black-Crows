$compiler = "C:\Program Files\Vantage International MT5\MetaEditor64.exe"
$target = "C:\Users\nagar\AppData\Roaming\MetaQuotes\Terminal\056E42FAFD7E87C95919E1A6431CD090\MQL5\Experts\ThreeBlackCrowsEA.mq5"
$inc = "C:\Users\nagar\AppData\Roaming\MetaQuotes\Terminal\056E42FAFD7E87C95919E1A6431CD090\MQL5"

Start-Process -FilePath $compiler -ArgumentList "/compile:`"$target`" /inc:`"$inc`"" -Wait -NoNewWindow

$ex5 = "C:\Users\nagar\AppData\Roaming\MetaQuotes\Terminal\056E42FAFD7E87C95919E1A6431CD090\MQL5\Experts\ThreeBlackCrowsEA.ex5"
if (Test-Path $ex5) {
    Write-Host "SUCCESS! Created $ex5"
} else {
    Write-Host "Searching for any newly created .ex5 files..."
    Get-ChildItem -Path "C:\Users\nagar\AppData\Roaming\MetaQuotes\Terminal" -Filter "*.ex5" -Recurse | Sort-Object LastWriteTime -Descending | Select-Object -First 5
}
