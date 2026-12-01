# Aguarda o Windows Terminal fechar e migra as abas salvas (ubuntu.exe -> wsl.exe -d <distro>).
# ubuntu.exe ignora o diretorio inicial; sem essa migracao as abas restauradas sempre voltam para ~.
param(
    [string]$state = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\state.json",
    [string]$Distro = 'Ubuntu',
    [switch]$NoWait
)
$oldGuid = '{51855cb2-8cce-5362-8f54-464b92b32386}'
$newGuid = '{8f1d6b2e-4c3a-4e7b-9a51-2d6c0e7f3a10}'
$log     = "$env:TEMP\wt-migrate-state.log"

$deadline = (Get-Date).AddHours(12)
while (-not $NoWait -and (Get-Process WindowsTerminal -ErrorAction SilentlyContinue)) {
    if ((Get-Date) -gt $deadline) { "timeout" | Out-File $log; exit 1 }
    Start-Sleep -Seconds 2
}
if (-not $NoWait) { Start-Sleep -Seconds 2 }

Copy-Item $state "$state.bak" -Force
$json = Get-Content $state -Raw | ConvertFrom-Json
foreach ($w in $json.persistedWindowLayouts) {
    $w.tabLayout = @($w.tabLayout | Where-Object { $_.action -ne 'openSettings' } | ForEach-Object {
        if ($_.action -eq 'newTab') {
            if ($_.commandline -eq 'ubuntu.exe' -or $_.profile -eq $oldGuid) {
                $_.commandline = "wsl.exe -d $Distro"
                $_.profile = $newGuid
            }
        }
        $_
    })
    # indice de switchToTab pode ficar fora do intervalo apos remover openSettings
    foreach ($a in $w.tabLayout) { if ($a.action -eq 'switchToTab') { $a.index = 0 } }
}
$json | ConvertTo-Json -Depth 20 | Set-Content $state -Encoding UTF8
"ok $(Get-Date)" | Out-File $log
