# Extract a zip
# Run by Toolbox via PsScript("expand-zip"). Variables injected before this line: $Zip, $Dest
Expand-Archive -LiteralPath $Zip -DestinationPath $Dest -Force
