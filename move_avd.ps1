$src = "C:\Users\Administrator\.android\avd\Tablet_API_36.avd"
$dst = "D:\android_avd\Tablet_API_36.avd"
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Get-ChildItem $src | Copy-Item -Destination $dst -Recurse -Force
$ini = "C:\Users\Administrator\.android\avd\Tablet_API_36.ini"
(Get-Content $ini) -replace "path=.*", "path=D:\android_avd\Tablet_API_36.avd" | Set-Content $ini
Write-Host "Moved to D drive"
