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
| `app/desinstalar.ps1` | Remove atalhos e, se você quiser, o histórico |
| PeerJS | Só ajuda os dois PCs a se encontrarem. O conteúdo vai direto de um para o outro |

- O código secreto gera (via SHA-256) os IDs de conexão e um token de autenticação. Quem não souber o código não consegue entrar.
- O histórico fica no navegador do app (IndexedDB), em `%LOCALAPPDATA%\Nos\perfil`, só nos dois computadores.
- Arquivos são enviados em blocos de 64 KB, com controle de fluxo e confirmação de entrega.

## Atualizar

**Para quem usa:** baixe o novo `Nos.zip` em Releases e rode o `Instalar.bat` de novo. O histórico é mantido.

**Para publicar uma nova versão:**

1. Faça as alterações (normalmente em `app/Nos.html`).
2. Aumente o número no arquivo `VERSION` (ex.: `1.0.0` → `1.1.0`).
3. Envie para a branch `main`:

```bash
git commit -am "Descrição da mudança"
git push
```

O GitHub Actions monta o `Nos.zip` e publica a Release `v1.1.0` sozinho, em cerca de 1 minuto. Se você enviar sem mudar `VERSION`, o zip da versão atual é apenas atualizado.

## Testar localmente

Abra `app/Nos.html` em duas janelas anônimas diferentes (ou em dois navegadores), use o mesmo código nas duas e converse consigo mesmo.
