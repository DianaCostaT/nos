$dest = Join-Path $env:LOCALAPPDATA 'Nos'
$nomes = @(
  (Join-Path ([Environment]::GetFolderPath('Desktop'))  'Nós.lnk'),
  (Join-Path ([Environment]::GetFolderPath('Programs')) 'Nós.lnk'),
  (Join-Path ([Environment]::GetFolderPath('Startup'))  'Nós.lnk')
)
$nomes | Where-Object { Test-Path $_ } | Remove-Item -Force
Remove-Item 'HKCU:\Software\Classes\nos-update' -Recurse -Force -ErrorAction SilentlyContinue
Write-Host '  ✓ Atalhos e atualizador removidos' -ForegroundColor Green
$r = Read-Host '  Apagar também TODAS as mensagens, fotos e vídeos guardados neste computador? [S/N]'
if ($r -match '^[sS]') {
  Write-Host '  Feche a janela do Nós antes de continuar.' -ForegroundColor Yellow
  Read-Host '  Pressione Enter quando ela estiver fechada'
  Remove-Item -Recurse -Force $dest -ErrorAction SilentlyContinue
  Write-Host '  ✓ Dados apagados' -ForegroundColor Green
} else {
  Get-ChildItem $dest -File -ErrorAction SilentlyContinue | Remove-Item -Force
  Write-Host '  Histórico mantido (reinstale para usar de novo).' -ForegroundColor Cyan
}
Read-Host '  Pressione Enter para sair'
