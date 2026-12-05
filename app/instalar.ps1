# Ponte da instalação antiga (scripts, até a v1.2) para o instalador MSI.
#
# Quem está na v1.2 e clica em "Atualizar" roda este arquivo (o atualizador antigo baixa o
# repositório e executa app\instalar.ps1 -Silencioso). Ele baixa o Nos.msi da última Release,
# remove os atalhos/arquivos da instalação por scripts e instala o MSI. O histórico é mantido.
#
# Instalações novas: use o Nos.msi da página de Releases, não este arquivo.
param([switch]$Silencioso)

$ErrorActionPreference = 'Stop'
$ProgressPreference    = 'SilentlyContinue'

$REPO = 'DianaCostaT/nos'
$dest = Join-Path $env:LOCALAPPDATA 'Nos'
$msi  = Join-Path $env:TEMP 'Nos-instalador.msi'
$bkp  = Join-Path $env:TEMP ('nos-backup-' + [guid]::NewGuid().ToString('N'))
$movidos = @()

function Info([string]$m, [string]$cor = 'Gray') { if (-not $Silencioso) { Write-Host $m -ForegroundColor $cor } }

try {
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  Info '  Baixando o instalador do Nós...' 'Magenta'
  Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/$REPO/releases/latest/download/Nos.msi" -OutFile $msi
  if ((Get-Item $msi).Length -lt 100KB) { throw 'O instalador ainda não está disponível. Tente de novo em alguns minutos.' }

  # atalhos da instalação antiga (o MSI cria os próprios)
  foreach ($pasta in 'Desktop', 'Programs', 'Startup') {
    $lnk = Join-Path ([Environment]::GetFolderPath($pasta)) 'Nós.lnk'
    if (Test-Path $lnk) { Remove-Item $lnk -Force }
  }

  # arquivos antigos saem do caminho (com backup) para o MSI gravar os novos; a pasta perfil fica
  New-Item -ItemType Directory -Path $bkp | Out-Null
  foreach ($f in 'Nos.html', 'Nos.ico', 'atualizar.ps1', 'desinstalar.ps1') {
    $alvo = Join-Path $dest $f
    if (Test-Path $alvo) { Move-Item $alvo $bkp -Force; $movidos += $f }
  }

  Info '  Instalando...' 'Magenta'
  $p = Start-Process -FilePath 'msiexec.exe' -Wait -PassThru -ArgumentList @(
    '/i', "`"$msi`"", '/qn', '/norestart', '/l*v', "`"$dest\instalacao-msi.log`"")
  if (@(0, 3010) -notcontains $p.ExitCode) { throw "O Windows Installer terminou com o código $($p.ExitCode)." }

  Remove-Item $bkp -Recurse -Force -ErrorAction SilentlyContinue
  Info '  Pronto! O Nós agora aparece em Configurações > Aplicativos.' 'Green'
  Start-Process -FilePath (Join-Path $dest 'Nos.exe')
  exit 0
}
catch {
  # devolve os arquivos antigos para a versão anterior continuar funcionando
  foreach ($f in $movidos) { Move-Item (Join-Path $bkp $f) $dest -Force -ErrorAction SilentlyContinue }
  Info ('  ERRO: ' + $_.Exception.Message) 'Red'
  exit 1
}
finally {
  Remove-Item $msi -Force -ErrorAction SilentlyContinue
}
