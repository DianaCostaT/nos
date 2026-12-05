// Nos.exe: abre o app "Nós" numa janela própria do Microsoft Edge (ou Chrome).
// Compilado no GitHub Actions com o csc do .NET Framework (C# 5: sem interpolação de strings).
using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("Nós")]
[assembly: AssemblyProduct("Nós")]
[assembly: AssemblyDescription("Mensagens diretas ponto a ponto")]
[assembly: AssemblyCompany("DianaCostaT")]
[assembly: AssemblyVersion("1.0.0.0")]

static class Program
{
    [STAThread]
    static void Main(string[] args)
    {
        string dir = AppDomain.CurrentDomain.BaseDirectory;
        string html = Path.Combine(dir, "Nos.html");
        string profile = Path.Combine(dir, "perfil");

        if (!File.Exists(html))
        {
            MessageBox.Show("Arquivo do aplicativo não encontrado:\n" + html + "\n\nReinstale o Nós.", "Nós",
                MessageBoxButtons.OK, MessageBoxIcon.Error);
            return;
        }

        string browser = FindBrowser();
        if (browser == null)
        {
            MessageBox.Show("O Nós precisa do Microsoft Edge ou do Google Chrome instalado.", "Nós",
                MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return;
        }

        string url = new Uri(html).AbsoluteUri;
        string arguments = "--app=\"" + url + "\" --user-data-dir=\"" + profile + "\"" +
                           " --no-first-run --no-default-browser-check --window-size=980,720";

        bool minimized = false;
        foreach (string a in args) if (a == "--minimizado") minimized = true;

        ProcessStartInfo psi = new ProcessStartInfo(browser, arguments);
        psi.UseShellExecute = false;
        psi.WorkingDirectory = dir;
        if (minimized) psi.WindowStyle = ProcessWindowStyle.Minimized;
        Process.Start(psi);
    }

    static string FindBrowser()
    {
        string[] exes = { "msedge.exe", "chrome.exe" };
        RegistryKey[] hives = { Registry.CurrentUser, Registry.LocalMachine };
        foreach (string exe in exes)
        {
            foreach (RegistryKey hive in hives)
            {
                using (RegistryKey k = hive.OpenSubKey(@"SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\" + exe))
                {
                    if (k == null) continue;
                    string v = k.GetValue("") as string;
                    if (!string.IsNullOrEmpty(v))
                    {
                        v = v.Trim('"');
                        if (File.Exists(v)) return v;
                    }
                }
            }
        }
        string pf86 = Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86);
        string pf = Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles);
        string local = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
        string[] candidates = {
            Path.Combine(pf86, @"Microsoft\Edge\Application\msedge.exe"),
            Path.Combine(pf, @"Microsoft\Edge\Application\msedge.exe"),
            Path.Combine(local, @"Microsoft\Edge\Application\msedge.exe"),
            Path.Combine(pf, @"Google\Chrome\Application\chrome.exe"),
            Path.Combine(pf86, @"Google\Chrome\Application\chrome.exe"),
            Path.Combine(local, @"Google\Chrome\Application\chrome.exe")
        };
        foreach (string c in candidates) if (File.Exists(c)) return c;
        return null;
    }
}
