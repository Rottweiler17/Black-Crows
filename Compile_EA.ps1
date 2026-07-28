# Direct MT5 MetaEditor Compilation Script
$sourceMq5 = "d:\Trading\Entry Model Bot\Black Crows\ThreeBlackCrowsEA.mq5"
$compiler = "C:\Program Files\Vantage International MT5\MetaEditor64.exe"
$logPath = "d:\Trading\Entry Model Bot\Black Crows\compile.log"

Write-Host "Running MetaEditor compilation on $sourceMq5..."
Start-Process -FilePath $compiler -ArgumentList "/compile:`"$sourceMq5`" /log:`"$logPath`"" -Wait -NoNewWindow

$localEx5 = "d:\Trading\Entry Model Bot\Black Crows\ThreeBlackCrowsEA.ex5"
$localBlackCrows = "d:\Trading\Entry Model Bot\Black Crows\BlackCrows.ex5"

if (Test-Path $localEx5) {
    Copy-Item -Path $localEx5 -Destination $localBlackCrows -Force
    Write-Host "Local BlackCrows.ex5 updated successfully!"
}

# Deploy to ALL MT5 Terminal Expert folders
$expertDirs = Get-ChildItem -Path "$env:APPDATA\MetaQuotes\Terminal" -Filter "Experts" -Recurse -ErrorAction SilentlyContinue

foreach ($dir in $expertDirs) {
    if (Test-Path $localEx5) {
        Copy-Item -Path $localEx5 -Destination (Join-Path $dir.FullName "ThreeBlackCrowsEA.ex5") -Force
        Copy-Item -Path $localEx5 -Destination (Join-Path $dir.FullName "BlackCrows.ex5") -Force
        Write-Host "Updated binaries in $($dir.FullName)"
    }
}
