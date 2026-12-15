using System.ComponentModel;
using System.Diagnostics;
using TextCopy;

namespace Helyx.Shared
{
    internal class Shell
    {
        internal static bool IsOnPath(string command)
        {
            try
            {
                using var process = Process.Start(new ProcessStartInfo
                {
                    FileName = OperatingSystem.IsWindows() ? "where" : "which",
                    Arguments = command,
                    RedirectStandardOutput = true,
                    RedirectStandardError = true,
                    UseShellExecute = false,
                    CreateNoWindow = true
                });

                if (process == null)
                    return false;

                var output = process.StandardOutput.ReadToEndAsync();
                var error = process.StandardError.ReadToEndAsync();

                Task.WaitAll(output, error);

                process.WaitForExit();

                return process.ExitCode == 0;
            }
            catch (Exception ex) when (ex is Win32Exception or InvalidOperationException)
            {
                return false;
            }
        }

        internal static void Open(string target)
        {
            if (!OperatingSystem.IsLinux())
            {
                Process.Start(new ProcessStartInfo
                {
                    FileName = target,
                    UseShellExecute = true
                });

                return;
            }

            var info = new ProcessStartInfo
            {
                FileName = "xdg-open",
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                UseShellExecute = false
            };

            info.ArgumentList.Add(target);

            var process = Process.Start(info);

            process?.BeginOutputReadLine();
            process?.BeginErrorReadLine();
        }

        internal static async Task<bool> CopyToClipboard(string text)
        {
            if (!OperatingSystem.IsLinux() || IsOnPath("xsel"))
            {
                await ClipboardService.SetTextAsync(text);
                return true;
            }

            string[]? command = Environment.GetEnvironmentVariable("WAYLAND_DISPLAY") != null && IsOnPath("wl-copy")
                ? ["wl-copy"]
                : IsOnPath("xclip")
                    ? ["xclip", "-selection", "clipboard"]
                    : null;

            if (command == null)
                return false;

            var info = new ProcessStartInfo
            {
                FileName = command[0],
                RedirectStandardInput = true,
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                UseShellExecute = false,
                CreateNoWindow = true
            };

            foreach (var argument in command.Skip(1))
                info.ArgumentList.Add(argument);

            var process = Process.Start(info);

            if (process == null)
                return false;

            process.BeginOutputReadLine();
            process.BeginErrorReadLine();

            await process.StandardInput.WriteAsync(text);
            process.StandardInput.Close();

            return process.WaitForExit(2000) && process.ExitCode == 0;
        }
    }
}
