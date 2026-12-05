# Atualizador do "Nós"
# É chamado pelo próprio app (link nos-update:) depois que você clica em "Atualizar agora".
# Baixa a versão mais recente do GitHub, fecha o app, instala por cima e abre de novo.
# O histórico de mensagens fica em %LOCALAPPDATA%\Nos\perfil e não é tocado.

$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'   # deixa o download muito mais rápido no PowerShell 5

$REPO = 'DianaCostaT/nos'
$dest = Join-Path $env:LOCALAPPDATA 'Nos'
$log  = Join-Path $dest 'atualizacao.log'
$tmp  = $null
$fechou = $false

function Log([string]$m) {
  Add-Content -Path $log -Value ('[{0}] {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) -Encoding UTF8
}

# evita duas atualizações ao mesmo tempo
$trava = Join-Path $env:TEMP 'nos-atualizando.lock'
if ((Test-Path $trava) -and ((Get-Date) - (Get-Item $trava).LastWriteTime).TotalMinutes -lt 5) { exit 0 }
New-Item -ItemType File -Path $trava -Force | Out-Null

try {
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $tmp = Join-Path $env:TEMP ('nos-update-' + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $tmp | Out-Null
  $zip = Join-Path $tmp 'nos.zip'

  Log "Baixando https://github.com/$REPO (main)..."
  Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/$REPO/archive/refs/heads/main.zip" -OutFile $zip
  Expand-Archive -Path $zip -DestinationPath $tmp -Force

  $pacote = Get-ChildItem $tmp -Directory |
    Where-Object { (Test-Path (Join-Path $_.FullName 'app\Nos.html')) -and (Test-Path (Join-Path $_.FullName 'app\instalar.ps1')) } |
    Select-Object -First 1
  if (-not $pacote) { throw 'O pacote baixado não tem os arquivos esperados.' }

  $html = Get-Content (Join-Path $pacote.FullName 'app\Nos.html') -Raw -Encoding UTF8
  if ($html -notmatch "APP_VERSION\s*=\s*'([0-9.]+)'") { throw 'Não encontrei a versão dentro do Nos.html baixado.' }
  $versao = $Matches[1]
  Log "Versão baixada: $versao"

  # fecha as janelas do Nós (só as que usam o perfil do app, o resto do navegador continua aberto)
  $perfil = "$dest\perfil"
  Get-CimInstance Win32_Process -Filter "Name='msedge.exe' OR Name='chrome.exe'" |
    Where-Object { $_.CommandLine -and $_.CommandLine.Contains($perfil) } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
  $fechou = $true
  Start-Sleep -Seconds 2

  # guarda a versão anterior, por segurança
  if (Test-Path "$dest\Nos.html") { Copy-Item "$dest\Nos.html" "$dest\Nos.anterior.html" -Force }

  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $pacote.FullName 'app\instalar.ps1') -Silencioso
  if ($LASTEXITCODE -ne 0) { throw "O instalador terminou com erro ($LASTEXITCODE)." }
  Log "Atualizado para $versao"
}
catch {
  Log ('ERRO: ' + $_.Exception.Message)
  # se o app já tinha sido fechado, abre de novo a versão que estava instalada
  if ($fechou) {
    $atalho = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Nós.lnk'
    if (Test-Path $atalho) { Start-Process $atalho }
  }
}
finally {
  if ($tmp) { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
  Remove-Item $trava -Force -ErrorAction SilentlyContinue
}
