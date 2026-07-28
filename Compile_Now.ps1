$compiler = "C:\Program Files\Vantage International MT5\MetaEditor64.exe"
$sourceMq5 = "d:\Trading\Entry Model Bot\Black Crows\ThreeBlackCrowsEA.mq5"

$terminalsDir = "$env:APPDATA\MetaQuotes\Terminal"
$expertDirs = Get-ChildItem -Path $terminalsDir -Filter "Experts" -Recurse -ErrorAction SilentlyContinue

foreach ($dir in $expertDirs) {
    $targetMq5 = Join-Path $dir.FullName "ThreeBlackCrowsEA.mq5"
    Copy-Item -Path $sourceMq5 -Destination $targetMq5 -Force
    
    $mql5Dir = $dir.Parent.FullName
    Write-Host "Compiling $targetMq5 with include path $mql5Dir..."
    Start-Process -FilePath $compiler -ArgumentList "/compile:`"$targetMq5`" /inc:`"$mql5Dir`"" -Wait -NoNewWindow
    
    $compiledEx5 = Join-Path $dir.FullName "ThreeBlackCrowsEA.ex5"
    $blackCrowsEx5 = Join-Path $dir.FullName "BlackCrows.ex5"
    
    if (Test-Path $compiledEx5) {
        Copy-Item -Path $compiledEx5 -Destination $blackCrowsEx5 -Force
        Copy-Item -Path $compiledEx5 -Destination "d:\Trading\Entry Model Bot\Black Crows\ThreeBlackCrowsEA.ex5" -Force
        Copy-Item -Path $compiledEx5 -Destination "d:\Trading\Entry Model Bot\Black Crows\BlackCrows.ex5" -Force
        Write-Host "✅ SUCCESS! Updated binaries in $($dir.FullName)"
    } else {
        Write-Host "⚠️ Warning: $compiledEx5 not found after compilation."
    }
}
