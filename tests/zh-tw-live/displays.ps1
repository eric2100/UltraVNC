$ErrorActionPreference='Stop'
try {
 Invoke-WebRequest https://www.amyuni.com/downloads/usbmmidd_v2.zip -OutFile display.zip
 $hash=(Get-FileHash display.zip).Hash
 Write-Host "Archive SHA256 $hash"
 if ($hash -ne '629b51e9944762bae73948171c65d09a79595cf4c771a82ebc003fbba5b24f51') {throw 'Unexpected display archive'}
 Expand-Archive display.zip display
 $exe=Get-ChildItem display -Recurse -Filter deviceinstaller64.exe | Select-Object -First 1
 if (!$exe) {throw 'Missing installer'}
 $cat=Get-ChildItem display -Recurse -Filter *.cat | Select-Object -First 1
 $sig=Get-AuthenticodeSignature $cat.FullName
 Write-Host $sig.Status $sig.SignerCertificate.Subject
 if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Microsoft') {throw 'Unverified driver catalog'}
 Push-Location $exe.DirectoryName
 & $exe.FullName install usbmmidd.inf usbmmidd
 Start-Sleep 5
 & $exe.FullName enableidd 1
 Start-Sleep 6
 DisplaySwitch.exe /extend
 Start-Sleep 5
 Pop-Location
} catch { Write-Warning $_ }
Get-PnpDevice -Class Display | Format-Table Status,FriendlyName
exit 0
