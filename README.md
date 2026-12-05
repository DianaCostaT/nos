# ♥ Nós

App de mensagens diretas para Windows, **só entre duas pessoas**, para compartilhar links, fotos, vídeos e arquivos com facilidade. Visual em *glassmorphism*.

<p align="center">
  <img src="docs/tela-inicial.png" width="32%">
  <img src="docs/conversa.png" width="32%">
  <img src="docs/galeria.png" width="32%">
</p>
<p align="center">
  <img src="docs/emojis.png" width="48%">
  <img src="docs/temas.png" width="48%">
</p>

## Recursos

- 💬 Mensagens de texto com links clicáveis
- 📷 Fotos, 🎬 vídeos e 📄 arquivos: clipe, arrastar e soltar ou **Ctrl+V**
- 🖼️ Galeria com abas: Mídia · Links · Arquivos
- 🟢 Status online, "digitando…", 🕓 pendente / ✓✓ entregue
- 📮 Fila offline: o que você enviar com o outro desligado é entregue quando ele(a) abrir o app
- 😊 Seletor de emojis por categoria, com recentes e emojis grandes quando enviados sozinhos
- 🎞️ GIFs e figurinhas grátis do GIPHY (só um de vocês precisa configurar a chave; ela é passada para o outro)
- 🎨 6 temas: Aurora, Oceano, Pôr do sol, Floresta, Cereja e Meia-noite
- 🔔 Notificações e som
- ⬆️ **Atualização automática**: avisa quando há versão nova no GitHub, mostra o que mudou e se atualiza sozinho quando você autoriza
- 🔒 Conexão **ponto a ponto e criptografada** (WebRTC). Nada fica guardado em servidor

## Instalar (nos dois computadores)

1. Baixe o **Nos.zip** na página de [Releases](../../releases/latest) e extraia.
2. Dê dois cliques em **`Instalar.bat`**.
   Se aparecer "O Windows protegeu o computador", clique em *Mais informações → Executar assim mesmo*.
3. Digite seu nome e o **código secreto do casal**. Os dois precisam usar exatamente o mesmo código.

Requisitos: Windows 10/11, internet e Microsoft Edge (já vem no Windows) ou Google Chrome.

## Como funciona

| Parte | O que faz |
|---|---|
| `app/Nos.html` | O app inteiro (interface + conexão P2P) em um único arquivo |
| `app/instalar.ps1` | Copia para `%LOCALAPPDATA%\Nos` e cria atalhos que abrem o Edge em modo app |
| `app/atualizar.ps1` | Baixa a `main` do GitHub, fecha o app, reinstala em modo silencioso e reabre |
| `app/desinstalar.ps1` | Remove atalhos e, se você quiser, o histórico |
| PeerJS | Só ajuda os dois PCs a se encontrarem. O conteúdo vai direto de um para o outro |

- O código secreto gera (via SHA-256) os IDs de conexão e um token de autenticação. Quem não souber o código não consegue entrar.
- O histórico fica no navegador do app (IndexedDB), em `%LOCALAPPDATA%\Nos\perfil`, só nos dois computadores.
- Arquivos são enviados em blocos de 64 KB, com controle de fluxo e confirmação de entrega.

## Atualizar

### Para quem usa
O app procura atualizações sozinho (ao abrir e a cada 6 horas). Quando há uma versão nova, aparece uma barra no topo:
**Ver novidades → Atualizar agora**. O Edge pergunta se pode abrir o atualizador: clique em **Abrir**.
O Nós fecha, instala a nova versão e abre de novo. As mensagens são mantidas.

Também dá para procurar manualmente em ⚙ Configurações › Atualizações.

### Como funciona por dentro
1. O app lê `VERSION` em `raw.githubusercontent.com/DianaCostaT/nos/main/` e compara com `APP_VERSION` (dentro de `app/Nos.html`).
2. Se for maior, mostra as seções correspondentes do `CHANGELOG.md`.
3. Ao autorizar, o app abre o link `nos-update:`, um protocolo registrado pelo instalador em `HKCU\Software\Classes\nos-update`, que executa `atualizar.ps1`.
4. O `atualizar.ps1` baixa o zip da branch `main`, confere o pacote, fecha só as janelas do Nós, guarda o HTML anterior em `Nos.anterior.html` e roda `instalar.ps1 -Silencioso`.
5. Log em `%LOCALAPPDATA%\Nos\atualizacao.log`. Se algo falhar depois de fechar o app, ele reabre a versão que estava instalada.

> ⚠️ A verificação e o download usam endereços públicos do GitHub, então **o repositório precisa ser público** para a atualização automática funcionar.

### Para publicar uma nova versão
1. Faça as alterações (normalmente em `app/Nos.html`).
2. Aumente a versão **nos dois lugares**: no arquivo `VERSION` e em `const APP_VERSION = '…'` no `app/Nos.html`.
3. Adicione uma seção `## X.Y.Z` no topo do `CHANGELOG.md` com os itens da versão.
4. `git commit -am "..." && git push`

Pronto: em até 6 horas os dois computadores recebem o aviso. O GitHub Actions também gera uma Release com o `Nos.zip` para instalações novas.

## Testar localmente

Abra `app/Nos.html` em duas janelas anônimas diferentes (ou em dois navegadores), use o mesmo código nas duas e converse consigo mesmo.
