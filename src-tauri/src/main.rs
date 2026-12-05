// Nós 2.0: janela nativa (Tauri + WebView2) para a interface em ui/index.html.
// - ícone na bandeja: fechar a janela só esconde, o app continua recebendo mensagens
// - instância única: abrir de novo traz a janela existente para a frente
// - notificações nativas, salvar/abrir arquivos, links no navegador padrão
// - atualizador (atualizar.ps1) e transferência do histórico da versão 1.x (que usava o Edge)
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use std::fs;
use std::io::{Read, Seek, SeekFrom};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, Ordering};

use tauri::ipc::{InvokeBody, Request, Response};
use tauri::menu::{MenuBuilder, MenuItem};
use tauri::tray::{MouseButton, MouseButtonState, TrayIconBuilder, TrayIconEvent};
use tauri::{AppHandle, Manager, WindowEvent};
use tauri_plugin_dialog::DialogExt;
use tauri_plugin_notification::NotificationExt;
use tauri_plugin_opener::OpenerExt;

static AVISO_BANDEJA: AtomicBool = AtomicBool::new(false);

fn mostrar_janela(app: &AppHandle) {
    if let Some(w) = app.get_webview_window("main") {
        let _ = w.unminimize();
        let _ = w.show();
        let _ = w.set_focus();
    }
}

fn pasta_do_app() -> Result<PathBuf, String> {
    let exe = std::env::current_exe().map_err(|e| e.to_string())?;
    exe.parent().map(Path::to_path_buf).ok_or_else(|| "pasta do app não encontrada".into())
}

/// Decodifica %XX (o nome do arquivo vem codificado num cabeçalho HTTP, que só aceita ASCII).
fn decodificar(s: &str) -> String {
    let b = s.as_bytes();
    let mut out = Vec::with_capacity(b.len());
    let mut i = 0;
    while i < b.len() {
        if b[i] == b'%' && i + 2 < b.len() {
            if let Ok(v) = u8::from_str_radix(&s[i + 1..i + 3], 16) {
                out.push(v);
                i += 3;
                continue;
            }
        }
        out.push(b[i]);
        i += 1;
    }
    String::from_utf8_lossy(&out).into_owned()
}

/// Remove caracteres que o Windows não aceita em nomes de arquivo.
fn nome_seguro(nome: &str) -> String {
    let limpo: String = nome
        .chars()
        .map(|c| if "<>:\"/\\|?*".contains(c) || c.is_control() { '_' } else { c })
        .collect();
    let limpo = limpo.trim().trim_matches('.').to_string();
    if limpo.is_empty() { "arquivo".into() } else { limpo }
}

fn arquivo_do_pedido<'a>(request: &'a Request<'_>) -> Result<(String, &'a Vec<u8>), String> {
    let nome = request
        .headers()
        .get("x-name")
        .and_then(|v| v.to_str().ok())
        .map(decodificar)
        .unwrap_or_else(|| "arquivo".into());
    match request.body() {
        InvokeBody::Raw(dados) => Ok((nome_seguro(&nome), dados)),
        _ => Err("conteúdo inválido".into()),
    }
}

// ---------------------------------------------------------------- comandos

/// Registra erros da interface em %TEMP%\\nos-erros.log (para diagnóstico).
#[tauri::command]
fn debug_log(msg: String) {
    use std::io::Write;
    if let Ok(mut f) = fs::OpenOptions::new().create(true).append(true).open(std::env::temp_dir().join("nos-erros.log")) {
        let _ = writeln!(f, "{}", msg);
    }
}

#[tauri::command]
fn notify(app: AppHandle, title: String, body: String) -> Result<(), String> {
    app.notification().builder().title(title).body(body).show().map_err(|e| e.to_string())
}

#[tauri::command]
fn set_unread(app: AppHandle, count: u32) {
    if let Some(tray) = app.tray_by_id("main") {
        let dica = match count {
            0 => "Nós".to_string(),
            1 => "Nós - 1 mensagem não lida".to_string(),
            n => format!("Nós - {} mensagens não lidas", n),
        };
        let _ = tray.set_tooltip(Some(dica));
    }
}

#[tauri::command]
fn open_url(app: AppHandle, url: String) -> Result<(), String> {
    if !(url.starts_with("https://") || url.starts_with("http://")) {
        return Err("endereço inválido".into());
    }
    app.opener().open_url(url, None::<&str>).map_err(|e| e.to_string())
}

/// Pergunta onde salvar e grava o arquivo. Retorna false se a pessoa cancelar.
#[tauri::command]
async fn save_file(app: AppHandle, request: Request<'_>) -> Result<bool, String> {
    let (nome, dados) = arquivo_do_pedido(&request)?;
    let destino = app.dialog().file().set_file_name(&nome).blocking_save_file();
    match destino {
        Some(caminho) => {
            let caminho = caminho.into_path().map_err(|e| e.to_string())?;
            fs::write(caminho, dados).map_err(|e| e.to_string())?;
            Ok(true)
        }
        None => Ok(false),
    }
}

/// Grava numa pasta temporária e abre com o programa padrão do Windows.
#[tauri::command]
async fn open_file(app: AppHandle, request: Request<'_>) -> Result<(), String> {
    let (nome, dados) = arquivo_do_pedido(&request)?;
    let pasta = std::env::temp_dir().join("Nos");
    fs::create_dir_all(&pasta).map_err(|e| e.to_string())?;
    let caminho = pasta.join(nome);
    fs::write(&caminho, dados).map_err(|e| e.to_string())?;
    app.opener()
        .open_path(caminho.to_string_lossy().to_string(), None::<&str>)
        .map_err(|e| e.to_string())
}

#[derive(serde::Serialize)]
struct Backup {
    path: String,
    size: u64,
    modified: u64,
}

/// Procura o backup .nosbackup mais recente em Downloads, Área de Trabalho e Documentos.
#[tauri::command]
fn find_backup() -> Option<Backup> {
    let casa = PathBuf::from(std::env::var_os("USERPROFILE")?);
    let mut melhor: Option<Backup> = None;
    for pasta in ["Downloads", "Desktop", "Documents"] {
        let Ok(itens) = fs::read_dir(casa.join(pasta)) else { continue };
        for item in itens.flatten() {
            let nome = item.file_name().to_string_lossy().to_lowercase();
            if !(nome.starts_with("nos-backup") && nome.ends_with(".nosbackup")) {
                continue;
            }
            let Ok(meta) = item.metadata() else { continue };
            let modified = meta
                .modified()
                .ok()
                .and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok())
                .map(|d| d.as_millis() as u64)
                .unwrap_or(0);
            if melhor.as_ref().map_or(true, |m| modified > m.modified) {
                melhor = Some(Backup { path: item.path().to_string_lossy().into_owned(), size: meta.len(), modified });
            }
        }
    }
    melhor
}

/// Lê um pedaço de um arquivo .nosbackup (usado na restauração automática).
#[tauri::command]
fn read_chunk(path: String, offset: u64, len: u32) -> Result<Response, String> {
    if !path.to_lowercase().ends_with(".nosbackup") {
        return Err("só arquivos .nosbackup podem ser lidos".into());
    }
    let mut f = fs::File::open(&path).map_err(|e| e.to_string())?;
    f.seek(SeekFrom::Start(offset)).map_err(|e| e.to_string())?;
    let mut buf = Vec::with_capacity(len as usize);
    f.take(len as u64).read_to_end(&mut buf).map_err(|e| e.to_string())?;
    Ok(Response::new(buf))
}

/// Inicia o atualizador (baixa o Nos.msi da última versão, fecha o app, instala e reabre).
#[tauri::command]
fn run_update() -> Result<(), String> {
    let script = pasta_do_app()?.join("atualizar.ps1");
    if !script.exists() {
        return Err("atualizar.ps1 não encontrado".into());
    }
    let mut cmd = std::process::Command::new("powershell.exe");
    cmd.args(["-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-File"]).arg(script);
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        cmd.creation_flags(0x0800_0000); // CREATE_NO_WINDOW
    }
    cmd.spawn().map(|_| ()).map_err(|e| e.to_string())
}

fn pasta_perfil_antigo() -> Option<PathBuf> {
    let p = PathBuf::from(std::env::var_os("LOCALAPPDATA")?).join("Nos").join("perfil");
    p.is_dir().then_some(p)
}

/// Existe histórico da versão 1.x (perfil do Edge) neste computador?
#[tauri::command]
fn legacy_available() -> bool {
    pasta_perfil_antigo().is_some()
}

fn navegador() -> Option<PathBuf> {
    let mut c = Vec::new();
    for var in ["ProgramFiles(x86)", "ProgramFiles", "LOCALAPPDATA"] {
        if let Some(base) = std::env::var_os(var) {
            c.push(PathBuf::from(&base).join(r"Microsoft\Edge\Application\msedge.exe"));
        }
    }
    for var in ["ProgramFiles", "ProgramFiles(x86)", "LOCALAPPDATA"] {
        if let Some(base) = std::env::var_os(var) {
            c.push(PathBuf::from(&base).join(r"Google\Chrome\Application\chrome.exe"));
        }
    }
    c.into_iter().find(|p| p.exists())
}

/// Abre a versão 1.x (no Edge, com o perfil antigo) em modo #exportar:
/// depois do login ela gera um backup em Downloads, que o app 2.0 encontra e restaura.
#[tauri::command]
fn open_legacy_export() -> Result<(), String> {
    let perfil = pasta_perfil_antigo().ok_or("histórico da versão anterior não encontrado")?;
    let html = pasta_do_app()?.join("Nos.html");
    if !html.exists() {
        return Err("Nos.html não encontrado".into());
    }
    let nav = navegador().ok_or("Microsoft Edge não encontrado")?;
    let url = format!("file:///{}#exportar", html.to_string_lossy().replace('\\', "/").replace(' ', "%20"));
    std::process::Command::new(nav)
        .arg(format!("--app={}", url))
        .arg(format!("--user-data-dir={}", perfil.to_string_lossy()))
        .args(["--no-first-run", "--no-default-browser-check", "--window-size=760,560"])
        .spawn()
        .map(|_| ())
        .map_err(|e| e.to_string())
}

// ---------------------------------------------------------------- app

fn main() {
    let iniciar_escondido = std::env::args().any(|a| a == "--minimizado");

    tauri::Builder::default()
        .plugin(tauri_plugin_single_instance::init(|app, _args, _cwd| mostrar_janela(app)))
        .plugin(tauri_plugin_notification::init())
        .plugin(tauri_plugin_opener::init())
        .plugin(tauri_plugin_dialog::init())
        .invoke_handler(tauri::generate_handler![
            debug_log,
            notify,
            set_unread,
            open_url,
            save_file,
            open_file,
            find_backup,
            read_chunk,
            run_update,
            legacy_available,
            open_legacy_export
        ])
        .setup(move |app| {
            let abrir = MenuItem::with_id(app, "abrir", "Abrir o Nós", true, None::<&str>)?;
            let sair = MenuItem::with_id(app, "sair", "Sair", true, None::<&str>)?;
            let menu = MenuBuilder::new(app).item(&abrir).separator().item(&sair).build()?;

            TrayIconBuilder::with_id("main")
                .icon(app.default_window_icon().unwrap().clone())
                .tooltip("Nós")
                .menu(&menu)
                .show_menu_on_left_click(false)
                .on_menu_event(|app, evento| match evento.id().as_ref() {
                    "abrir" => mostrar_janela(app),
                    "sair" => app.exit(0),
                    _ => {}
                })
                .on_tray_icon_event(|tray, evento| {
                    if let TrayIconEvent::Click { button: MouseButton::Left, button_state: MouseButtonState::Up, .. } = evento {
                        mostrar_janela(tray.app_handle());
                    }
                })
                .build(app)?;

            if !iniciar_escondido {
                mostrar_janela(app.handle());
            }
            Ok(())
        })
        .on_window_event(|janela, evento| {
            if let WindowEvent::CloseRequested { api, .. } = evento {
                // fechar = esconder na bandeja (para continuar recebendo mensagens)
                api.prevent_close();
                let _ = janela.hide();
                if !AVISO_BANDEJA.swap(true, Ordering::SeqCst) {
                    let _ = janela
                        .app_handle()
                        .notification()
                        .builder()
                        .title("O Nós continua aberto")
                        .body("Ele fica na bandeja, perto do relógio, para receber mensagens. Para fechar de vez: botão direito no ícone > Sair.")
                        .show();
                }
            }
        })
        .run(tauri::generate_context!())
        .expect("erro ao iniciar o Nós");
}
