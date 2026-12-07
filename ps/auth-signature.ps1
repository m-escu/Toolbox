# Authenticode status + signer subject
# Run by Toolbox via PsScript("auth-signature"). Variables injected before this line: $Path
$s = Get-AuthenticodeSignature -LiteralPath $Path
Write-Output ("{0}|{1}" -f $s.Status, $s.SignerCertificate.Subject)
