$ErrorActionPreference='Stop'
try {
 Invoke-WebRequest https://www.amyuni.com/downloads/usbmmidd_v2.zip -OutFile display.zip
 Expand-Archive display.zip display
 $exe=Get-ChildItem display -Recurse -Filter deviceinstaller64.exe | Select-Object -First 1
 if (!$exe) {throw 'Missing installer'}
 $sig=Get-AuthenticodeSignature $exe.FullName
 Write-Host $sig.Status $sig.SignerCertificate.Subject
 if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Amyuni') {throw 'Unverified display installer'}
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