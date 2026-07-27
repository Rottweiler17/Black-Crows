# Compile ThreeBlackCrowsEA.mq5 across MT5 Terminals
$source = "d:\Trading\Entry Model Bot\Black Crows\ThreeBlackCrowsEA.mq5"
$compiler = "C:\Program Files\Vantage International MT5\MetaEditor64.exe"

$expertDirs = Get-ChildItem -Path "$env:APPDATA\MetaQuotes\Terminal" -Filter "Experts" -Recurse -ErrorAction SilentlyContinue

foreach ($dir in $expertDirs) {
    $dest = Join-Path $dir.FullName "ThreeBlackCrowsEA.mq5"
    Copy-Item -Path $source -Destination $dest -Force
    Write-Host "Compiling in $($dir.FullName)..."
    Start-Process -FilePath $compiler -ArgumentList "/compile:`"$dest`"" -Wait -NoNewWindow
}

# Copy compiled .ex5 back to workspace root
$firstCompiled = Get-ChildItem -Path "$env:APPDATA\MetaQuotes\Terminal" -Filter "ThreeBlackCrowsEA.ex5" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
if ($firstCompiled) {
    Copy-Item -Path $firstCompiled.FullName -Destination "d:\Trading\Entry Model Bot\Black Crows\ThreeBlackCrowsEA.ex5" -Force
    Copy-Item -Path $firstCompiled.FullName -Destination "d:\Trading\Entry Model Bot\Black Crows\BlackCrows.ex5" -Force
    Write-Host "Successfully updated BlackCrows.ex5 in workspace root!"
} else {
    Write-Host "Checking compilation results..."
}
