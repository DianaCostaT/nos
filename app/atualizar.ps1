# Atualizador do "Nós" (versão MSI)
# É chamado pelo próprio app (link nos-update:) depois que você clica em "Atualizar agora".
# Baixa o Nos.msi da última Release do GitHub, fecha o app, instala por cima e abre de novo.
# O histórico de mensagens fica em %LOCALAPPDATA%\Nos\perfil e não é tocado.

$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'

$REPO = 'DianaCostaT/nos'
$dest = Join-Path $env:LOCALAPPDATA 'Nos'
$log  = Join-Path $dest 'atualizacao.log'
$msi  = Join-Path $env:TEMP 'Nos-atualizacao.msi'

function Log([string]$m) {
  Add-Content -Path $log -Value ('[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) -Encoding UTF8
}
function Abrir-Nos {
  $exe = Join-Path $dest 'Nos.exe'
  if (Test-Path $exe) { Start-Process -FilePath $exe }
}

# evita duas atualizações ao mesmo tempo
$trava = Join-Path $env:TEMP 'nos-atualizando.lock'
if ((Test-Path $trava) -and ((Get-Date) - (Get-Item $trava).LastWriteTime).TotalMinutes -lt 5) { exit 0 }
New-Item -ItemType File -Path $trava -Force | Out-Null
$fechou = $false

try {
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  Log "Baixando https://github.com/$REPO/releases/latest/download/Nos.msi"
  Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/$REPO/releases/latest/download/Nos.msi" -OutFile $msi
  if ((Get-Item $msi).Length -lt 100KB) { throw 'O arquivo baixado é pequeno demais para ser o instalador.' }

  # fecha o Nós: o app 2.0 (Nos.exe) e, se houver, janelas da versão 1.x no Edge
  $exe = Join-Path $dest 'Nos.exe'
  Get-Process -Name 'Nos' -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -and ($_.Path -eq $exe) } |
    ForEach-Object { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
  $perfil = "$dest\perfil"
  Get-CimInstance Win32_Process -Filter "Name='msedge.exe' OR Name='chrome.exe'" |
    Where-Object { $_.CommandLine -and $_.CommandLine.Contains($perfil) } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
  $fechou = $true
  Start-Sleep -Seconds 2

  $p = Start-Process -FilePath 'msiexec.exe' -Wait -PassThru -ArgumentList @(
    '/i', "`"$msi`"", '/qn', '/norestart', '/l*v', "`"$dest\instalacao-msi.log`"")
  if (@(0, 3010) -notcontains $p.ExitCode) { throw "O Windows Installer terminou com o código $($p.ExitCode) (veja instalacao-msi.log)." }
  Log 'Atualização instalada.'
}
catch {
  Log ('ERRO: ' + $_.Exception.Message)
}
finally {
  # deu certo: abre a versão nova. Falhou: o MSI desfaz tudo e abre a versão que já estava instalada.
  if ($fechou) { Abrir-Nos }
  Remove-Item $msi -Force -ErrorAction SilentlyContinue
  Remove-Item $trava -Force -ErrorAction SilentlyContinue
}
