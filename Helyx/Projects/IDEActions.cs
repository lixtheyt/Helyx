using Color = Spectre.Console.Color;
using Helyx.Shared;
using Helyx.Data;
using Spectre.Console;
using System.Diagnostics;
using static Helyx.Data.ConfigurationHandler;

namespace Helyx.Projects
{
    internal static class IDEActions
    {
        internal static readonly Dictionary<IDE, string> ExecutableCommands = new()
        {
            [IDE.VSCode] = OperatingSystem.IsWindows() ? "code.cmd" : "code",
            [IDE.VS] = "devenv",
            [IDE.Eclipse] = "eclipse",
            [IDE.Vim] = "vim",
            [IDE.Neovim] = "nvim",
            [IDE.Emacs] = "emacs",
            [IDE.SublimeText] = "subl",
            [IDE.PyCharm] = "pycharm",
            [IDE.CLion] = "clion",
            [IDE.IDEA] = "idea",
            [IDE.WebStorm] = "webstorm",
            [IDE.Rider] = "rider",
            [IDE.PhpStorm] = "phpstorm",
            [IDE.VSCodium] = OperatingSystem.IsWindows() ? "codium.cmd" : "codium"
        };

        private static readonly Dictionary<IDE, string[]> InstallPaths = new()
        {
            [IDE.VSCodium] = OperatingSystem.IsWindows()
                ?
                [
                    Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", "VSCodium", "VSCodium.exe"),
                    Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "VSCodium", "VSCodium.exe"),
                    Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), "scoop", "apps", "vscodium", "current", "VSCodium.exe")
                ]
                : OperatingSystem.IsMacOS()
                    ?
                    [
                        "/Applications/VSCodium.app",
                        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), "Applications", "VSCodium.app")
                    ]
                    :
                    [
                        "/snap/bin/codium",
                        "/var/lib/flatpak/exports/bin/com.vscodium.codium",
                        Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".local", "share", "flatpak", "exports", "bin", "com.vscodium.codium")
                    ]
        };

        internal static string? FindExecutable(IDE ide)
        {
            if (ExecutableCommands.TryGetValue(ide, out var command) && Shell.IsOnPath(command))
                return command;

            return InstallPaths.TryGetValue(ide, out var paths)
                ? paths.FirstOrDefault(x => File.Exists(x) || Directory.Exists(x))
                : null;
        }

        internal static void Display(Guid guid)
        {
            while (true)
            {
                AnsiConsole.Clear();
                ProjectsMenu.PrintHeader(guid);

                var choice = AnsiConsole.Prompt(
                    new SelectionPrompt<Action>()
                        .Title(Strings.IDE_Actions_Select)
                        .AddChoices(Enum.GetValues<Action>())
                        .UseConverter(x => x switch
                        {
                            Action.OpenInDefaultIDE => Strings.IDE_OpenInDefault,
                            Action.OpenInIDE => Strings.IDE_OpenIn,
                            Action.Back => $"[{Color.Red3_1}]{Strings.Common_Back}[/]",
                            _ => x.ToString()
                        }));

                switch (choice)
                {
                    case Action.OpenInDefaultIDE:
                        OpenInDefaultIDE(guid);
                        break;
                    case Action.OpenInIDE:
                        OpenInIDE(guid);
                        break;
                    case Action.Back:
                        return;
                    default:
                        throw new ArgumentOutOfRangeException();
                }
            }
        }

        private static void LaunchIDE(IDE ide, Guid guid)
        {
            var project = GetProject(guid);

            if (!Directory.Exists(project.Path))
            {
                UI.Error(Strings.Common_ProjectFolderMissing + $"\n[{Color.Grey}]{Markup.Escape(project.Path)}[/]", Strings.IDE_OpenIn);
                Console.ReadKey();
                return;
            }

            var config = GetConfig();

            string? fileName = null;

            if (config.IDEExecutables.TryGetValue(ide, out var executable) &&
                executable.FoundType == ConfigurationFile.IDEExecutablesClass.TypesOfFound.SetByUser)
            {
                fileName = executable.Path;
            }
            else
            {
                fileName = FindExecutable(ide) ?? ExecutableCommands.GetValueOrDefault(ide);
            }

            if (string.IsNullOrWhiteSpace(fileName))
            {
                UI.Error(string.Format(Strings.IDE_NoExecutable, ide) + "\n" + Strings.IDE_SetOneHint, Strings.IDE_OpenIn);
                Console.ReadKey();
                return;
            }

            try
            {
                var inTerminal = !OperatingSystem.IsWindows() && ide is IDE.Vim or IDE.Neovim;

                var info = new ProcessStartInfo
                {
                    FileName = fileName,
                    Arguments = $"\"{project.Path}\"",
                    RedirectStandardOutput = !OperatingSystem.IsWindows() && !inTerminal,
                    RedirectStandardError = !OperatingSystem.IsWindows() && !inTerminal,
                    UseShellExecute = OperatingSystem.IsWindows()
                };

                if (OperatingSystem.IsMacOS() && fileName.EndsWith(".app"))
                {
                    info.FileName = "open";
                    info.Arguments = $"-a \"{fileName}\" \"{project.Path}\"";
                }

                var process = Process.Start(info);

                if (inTerminal)
                    process?.WaitForExit();
                else if (!OperatingSystem.IsWindows())
                {
                    process?.BeginOutputReadLine();
                    process?.BeginErrorReadLine();
                }
            }
            catch (Exception ex)
            {
                UI.Error(string.Format(Strings.IDE_StartFailed, ide) + $"\n\n{Markup.Escape(ex.Message)}", Strings.IDE_OpenIn);
                Console.ReadKey();
            }
        }

        private static void OpenInDefaultIDE(Guid guid)
        {
            AnsiConsole.Clear();

            var ide = GetConfig().DefaultIDE;

            LaunchIDE(ide, guid);
        }

        private static void OpenInIDE(Guid guid)
        {
            var project = GetProject(guid);

            AnsiConsole.Clear();

            var ranked = IDESignatures.Identify(project.Path);

            IDE? nativeIde = ranked[0].Score > 0 ? ranked[0].Ide : null;

            AnsiConsole.Write(new Rule($"[bold {Color.Blue}]{string.Format(Strings.IDE_OpenTitle, Markup.Escape(project.HelyxName))}[/]").LeftJustified());
            AnsiConsole.WriteLine();

            var choice = AnsiConsole.Prompt(
                new SelectionPrompt<IDE?>()
                    .PageSize(20)
                    .Title(Strings.IDE_Select)
                    .AddChoices(ranked.Select(x => (IDE?)x.Ide).Append(null))
                    .UseConverter(x => x switch
                    {
                        null => $"[{Color.Red3_1}]{Strings.Common_Back}[/]",
                        _ when x == nativeIde => $"{x}[{Color.Orange1}] {Strings.IDE_Recommended}[/]",
                        _ => x.ToString()
                    }));

            if (choice == null)
                return;

            var selectedIDE = (IDE)choice;

            LaunchIDE(selectedIDE, guid);

            Console.Clear();
        }

        private enum Action
        {
            OpenInDefaultIDE,
            OpenInIDE,
            Back
        }
    }
}
