# Novidades

O app lê este arquivo para mostrar "o que mudou" antes de atualizar.
Formato: uma seção `## X.Y.Z` por versão, com itens começando por `-`.

## 2.1.1
- Corrige o Nós atrapalhando o som de outros programas: os avisos sonoros abriam uma conexão de áudio de baixa latência a cada mensagem e nunca a fechavam. Agora há uma só, em modo de reprodução comum, fechada logo depois de tocar
- Ao fim das chamadas, câmera, microfone e elementos de vídeo são liberados por completo

## 2.1.0
- Foto de perfil: escolha uma imagem, ajuste o enquadramento (arrastar e zoom) e ela aparece para o contato
- A foto aparece na tela de contatos, no topo da conversa e nas chamadas; dá para trocar clicando no seu avatar

## 2.0.0
- App nativo (Tauri + WebView2): não depende mais do Edge
- Ícone na bandeja: fechar a janela só esconde, e o Nós continua recebendo mensagens
- Notificações nativas do Windows e contagem de não lidas no ícone da bandeja
- Abrir o Nós de novo traz a janela que já está aberta (instância única)
- Salvar arquivos com "Salvar como" e abrir com o programa padrão
- Backup e restauração do histórico (.nosbackup, criptografado com a senha)
- Botão "Transferir histórico da versão anterior" na primeira abertura

## 1.4.0
- Sala de jogos: jogo da velha, Lig 4 e batalha naval, com convite, revanche e placar
- Responder uma mensagem específica (com citação clicável)
- Reações nas mensagens
- Editar e apagar mensagens (apagar para os dois quando a mensagem é sua)
- Chamadas de voz e vídeo diretas, com mudo, câmera e compartilhamento de tela
- Registro das chamadas na conversa

## 1.3.0
- Instalador MSI convencional: aparece em Aplicativos instalados, com atalhos, ícone e desinstalação pelo Windows
- Login com usuário e senha; o código de pareamento fica criptografado com a senha (PBKDF2 + AES-GCM)
- Tela inicial de contatos com status online, "visto por último", prévia da última mensagem e não lidas
- "Esqueci minha senha", alterar senha e trocar código de pareamento nas configurações
- Atualizações agora baixam e instalam o Nos.msi da última Release
- Textos mais neutros

## 1.2.0
- Atualização automática: o app avisa quando há versão nova no GitHub e se atualiza sozinho quando você autoriza
- Configurações: versão instalada, "Procurar atualização agora" e opção de procurar sozinho
- Se a atualização falhar, a versão anterior continua funcionando (backup em Nos.anterior.html)

## 1.1.0
- Seletor de emojis por categoria, com recentes; emojis enviados sozinhos aparecem grandes
- 6 temas de cores
- GIFs e figurinhas do GIPHY

## 1.0.0
- Primeira versão: mensagens, links, fotos, vídeos e arquivos P2P entre dois computadores
