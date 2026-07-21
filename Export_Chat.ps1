$jsonlPath = "C:\Users\nagar\.gemini\antigravity-ide\brain\099598c1-16c4-4704-90e2-68c2e98996b5\.system_generated\logs\transcript_full.jsonl"
$mdPath = "d:\Trading\Entry Model Bot\Black Crows\Full_Chat_Transcript.md"

$lines = Get-Content $jsonlPath
$out = @()
$out += "# Full Chat Transcript"
$out += ""

foreach ($line in $lines) {
    if (-not [string]::IsNullOrWhiteSpace($line)) {
        $obj = $line | ConvertFrom-Json
        if ($obj.type -eq "USER_INPUT") {
            # Clean up the XML tags from user input
            $content = $obj.content -replace "<USER_REQUEST>", "" -replace "</USER_REQUEST>", "" -replace "<ADDITIONAL_METADATA>[\s\S]*?</ADDITIONAL_METADATA>", ""
            $out += "### 👤 You:"
            $out += $content.Trim()
            $out += ""
            $out += "---"
            $out += ""
        }
        elseif ($obj.type -eq "PLANNER_RESPONSE") {
            if (-not [string]::IsNullOrWhiteSpace($obj.content)) {
                $out += "### 🤖 Assistant:"
                $out += $obj.content.Trim()
                $out += ""
                $out += "---"
                $out += ""
            }
        }
    }
}

$out | Out-File -FilePath $mdPath -Encoding UTF8
Write-Host "Transcript successfully exported to $mdPath"
