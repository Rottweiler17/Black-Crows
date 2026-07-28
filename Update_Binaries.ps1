Get-ChildItem -Path "$env:APPDATA\MetaQuotes\Terminal" -Filter "ThreeBlackCrowsEA.ex5" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1 | ForEach-Object {
    Copy-Item -Path $_.FullName -Destination "d:\Trading\Entry Model Bot\Black Crows\ThreeBlackCrowsEA.ex5" -Force
    Copy-Item -Path $_.FullName -Destination "d:\Trading\Entry Model Bot\Black Crows\BlackCrows.ex5" -Force
    Write-Host "Successfully restored original compiled binary: $($_.FullName)"
}
