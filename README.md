# ♥ Nós

App de mensagens diretas para Windows (Tauri + WebView2) entre **dois computadores**, para compartilhar links, fotos, vídeos e arquivos com facilidade. Visual em *glassmorphism*.

<p align="center">
  <img src="docs/login.png" width="32%">
  <img src="docs/contatos.png" width="32%">
  <img src="docs/galeria.png" width="32%">
</p>
<p align="center">
  <img src="docs/conversa.png" width="48%">
  <img src="docs/jogos.png" width="48%">
</p>
<p align="center">
  <img src="docs/emojis.png" width="48%">
  <img src="docs/temas.png" width="48%">
</p>

## Recursos

- 🔐 Login com usuário e senha; o código de pareamento fica criptografado com a senha
- 🖼️ Foto de perfil com ajuste de enquadramento, sincronizada com o contato
- 👥 Tela de contatos com status online, "visto por último", última mensagem e não lidas
- 📦 Instalador **MSI** convencional, listado em *Aplicativos instalados*
- 🖥️ App nativo com **ícone na bandeja**: fechar a janela não desconecta
- 💾 **Backup e restauração** do histórico, criptografados com a senha
- 💬 Mensagens de texto com links clicáveis, respostas com citação, reações, edição e exclusão
- 🎮 Sala de jogos: jogo da velha, Lig 4 e batalha naval, com placar
- 📞 Chamadas de voz e vídeo diretas, com compartilhamento de tela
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

1. Baixe o **Nos.msi** em [Releases](../../releases/latest).
2. Dê dois cliques e siga o instalador (não precisa de administrador).
   Se aparecer "O Windows protegeu o computador", clique em *Mais informações → Executar assim mesmo* (o instalador não tem assinatura digital paga).
3. Crie sua conta (usuário e senha) e digite o **código de pareamento**. Os dois computadores precisam usar o mesmo código.

**Desinstalar:** Configurações › Aplicativos › Aplicativos instalados › **Nós** › Desinstalar. O histórico fica em `%LOCALAPPDATA%\Nos\perfil`, que pode ser apagado à mão.

Requisitos: Windows 10/11 e internet. O app usa o WebView2, que já vem no Windows.

**Vindo da versão 1.x?** Ao atualizar, abra o Nós e clique em **Transferir histórico da versão anterior**: a versão antiga abre, você entra com sua senha e o histórico é importado sozinho.

## Como funciona

| Parte | O que faz |
|---|---|
| `app/Nos.html` | O app inteiro (interface, login, conexão P2P) em um único arquivo |
| `src-tauri/` | App nativo (Rust/Tauri 2): janela, bandeja, notificações, arquivos, atualizador, transferência da 1.x |
| `installer/Nos.wxs` | Definição do instalador MSI (WiX Toolset v5), instalação por usuário |
| `app/atualizar.ps1` | Baixa o `Nos.msi` da última Release, fecha o app, instala e reabre |
| `app/instalar.ps1` | Ponte para quem ainda está na v1.2 (instalação por scripts) migrar para o MSI |
| `.github/workflows/release.yml` | Compila o `Nos.exe` (Rust), gera o `Nos.msi`, testa a instalação num Windows real e publica a Release |
| PeerJS | Só ajuda os dois PCs a se encontrarem. O conteúdo vai direto de um para o outro |

- **Conta:** a senha nunca é guardada. Dela o app deriva (PBKDF2-SHA256, 210 mil iterações) um verificador e uma chave AES-GCM que cifra o código de pareamento. Sem a senha o app não se conecta. Após 5 tentativas erradas há espera progressiva. "Esqueci minha senha" pede o código de pareamento.
- O código de pareamento gera (via SHA-256) os IDs de conexão e um token de autenticação. Quem não souber o código não consegue entrar.
- O histórico fica no navegador do app (IndexedDB), em `%LOCALAPPDATA%\Nos\perfil`, só nos dois computadores.
- Arquivos são enviados em blocos de 64 KB, com controle de fluxo e confirmação de entrega.

## Atualizar

### Para quem usa
O app procura atualizações sozinho (ao abrir e a cada 6 horas) na última Release do GitHub. Quando há uma versão nova com `Nos.msi`, aparece uma barra no topo:
**Ver novidades → Atualizar agora**. O Edge pergunta se pode abrir o atualizador: clique em **Abrir**.
O Nós fecha, instala a nova versão e abre de novo. As mensagens são mantidas.

Também dá para procurar manualmente em ⚙ Configurações › Atualizações.

### Como funciona por dentro
1. O app consulta `api.github.com/repos/DianaCostaT/nos/releases/latest` e compara a tag com `APP_VERSION`.
2. Se houver versão maior com `Nos.msi`, mostra as seções correspondentes do `CHANGELOG.md`.
3. Ao autorizar, o app abre o link `nos-update:`, um protocolo registrado pelo MSI em `HKCU\Software\Classes\nos-update`, que executa `atualizar.ps1`.
4. O `atualizar.ps1` baixa o `Nos.msi`, fecha só as janelas do Nós, roda `msiexec /i Nos.msi /qn` (atualização maior, por usuário) e reabre o app.
5. Logs em `%LOCALAPPDATA%\Nos\atualizacao.log` e `instalacao-msi.log`. Se o MSI falhar, o Windows desfaz a instalação e a versão anterior continua.

### Para publicar uma nova versão
1. Faça as alterações (normalmente em `app/Nos.html`).
2. Aumente a versão **nos dois lugares**: no arquivo `VERSION` e em `const APP_VERSION = '…'` no `app/Nos.html`.
3. Adicione uma seção `## X.Y.Z` no topo do `CHANGELOG.md` com os itens da versão.
4. `git commit -am "..." && git push`

Pronto: em até 6 horas os dois computadores recebem o aviso. O GitHub Actions compila o `Nos.exe` (Rust/Tauri), gera o `Nos.msi`, instala e testa num Windows real e só então publica a Release (uns 5 a 8 minutos). O build falha se `VERSION` e `APP_VERSION` não forem iguais.

## Desenvolvimento do app nativo

```bash
mkdir ui && cp app/Nos.html ui/index.html
cargo run --manifest-path src-tauri/Cargo.toml
```

## Testar localmente

Abra `app/Nos.html` em duas janelas anônimas diferentes (ou em dois navegadores), crie uma conta em cada uma com o mesmo código de pareamento e converse consigo mesmo.
