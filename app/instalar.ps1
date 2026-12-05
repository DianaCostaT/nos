# Instalador do "Nós" (por usuário, sem precisar de administrador)
# Uso normal: dois cliques em Instalar.bat
# Uso pelo atualizador: instalar.ps1 -Silencioso  (sem perguntas, mantém as escolhas atuais)
param([switch]$Silencioso)

$ErrorActionPreference = 'Stop'
$src  = Split-Path -Parent $MyInvocation.MyCommand.Path
$dest = Join-Path $env:LOCALAPPDATA 'Nos'

function Info([string]$m, [string]$cor = 'Gray') { if (-not $Silencioso) { Write-Host $m -ForegroundColor $cor } }

Info ''
Info '  Instalando o Nós...' 'Magenta'
Info ''

New-Item -ItemType Directory -Force -Path $dest | Out-Null
foreach ($f in 'Nos.html', 'Nos.ico', 'desinstalar.ps1', 'atualizar.ps1') {
  Copy-Item (Join-Path $src $f) $dest -Force
}

# ---------- navegador ----------
$candidatos = @(
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
  "$env:LOCALAPPDATA\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
  "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
  "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
)
$navegador = $candidatos | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $navegador) {
  Info 'Não encontrei o Microsoft Edge nem o Google Chrome. Instale um deles e rode de novo.' 'Red'
  if (-not $Silencioso) { Read-Host 'Pressione Enter para sair' }
  exit 1
}

# ---------- atalhos ----------
$url  = 'file:///' + ((Join-Path $dest 'Nos.html') -replace '\\', '/')
$argumentos = "--app=`"$url`" --user-data-dir=`"$dest\perfil`" --no-first-run --no-default-browser-check --window-size=980,720"
$shell = New-Object -ComObject WScript.Shell

function Criar-Atalho([string]$caminho) {
  $l = $shell.CreateShortcut($caminho)
  $l.TargetPath = $navegador
  $l.Arguments = $argumentos
  $l.IconLocation = "$dest\Nos.ico,0"
  $l.WorkingDirectory = $dest
  $l.Description = 'Nós - mensagens diretas'
  $l.Save()
}

$atalhoInicio = Join-Path ([Environment]::GetFolderPath('Startup')) 'Nós.lnk'
$jaIniciavaComWindows = Test-Path $atalhoInicio

Criar-Atalho (Join-Path ([Environment]::GetFolderPath('Desktop'))  'Nós.lnk')
Criar-Atalho (Join-Path ([Environment]::GetFolderPath('Programs')) 'Nós.lnk')
Info '  OK  Atalhos na Área de Trabalho e no Menu Iniciar' 'Green'

# ---------- protocolo nos-update: (o app chama isto quando você autoriza uma atualização) ----------
$k = 'HKCU:\Software\Classes\nos-update'
foreach ($p in $k, "$k\shell", "$k\shell\open", "$k\shell\open\command") {
  if (-not (Test-Path $p)) { New-Item -Path $p | Out-Null }
}
Set-ItemProperty -Path $k -Name '(default)' -Value 'URL:Atualizador do Nós'
New-ItemProperty -Path $k -Name 'URL Protocol' -Value '' -PropertyType String -Force | Out-Null
Set-ItemProperty -Path "$k\shell\open\command" -Name '(default)' `
  -Value "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$dest\atualizar.ps1`""
Info '  OK  Atualizador automático registrado' 'Green'

# ---------- iniciar com o Windows ----------
if ($Silencioso) {
  if ($jaIniciavaComWindows) { Criar-Atalho $atalhoInicio }
} else {
  $r = Read-Host '  Abrir o Nós automaticamente quando o Windows ligar? (recomendado) [S/N]'
  if ($r -notmatch '^[nN]') {
    Criar-Atalho $atalhoInicio
    Info '  OK  Vai abrir junto com o Windows' 'Green'
  } elseif ($jaIniciavaComWindows) {
    Remove-Item $atalhoInicio -Force
  }
}

Info ''
Info '  Pronto! Abrindo o Nós...' 'Magenta'
Start-Process -FilePath $navegador -ArgumentList $argumentos
if (-not $Silencioso) { Start-Sleep -Seconds 2 }
