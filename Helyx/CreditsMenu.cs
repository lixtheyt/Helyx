using Color = Spectre.Console.Color;
using HorizontalAlignment = Spectre.Console.HorizontalAlignment;
using Helyx.Shared;
using Spectre.Console;
using Spectre.Console.Rendering;
using System.Reflection;

namespace Helyx
{
    internal static class CreditsMenu
    {
        private const string Name = "Lix             (^_^)";
        private const string Url = "https://github.com/LixTheYT";
        private const string Cursor = "█";

        internal static void DisplayCredits()
        {
            var assembly = Assembly.GetExecutingAssembly();

            using var stream = assembly.GetManifestResourceStream("Helyx.Figlet_Fonts.3d.flf");

            var font = FigletFont.Load(stream!);
            var name = RenderLines(new FigletText(font, Name));
            var nameWidth = name.Max(x => x.Length);

            var title = 0;
            var figlet = 0;
            var link = 0;
            var line = 0;
            var cursor = true;
            var skip = false;

            string Pad(string text, int typed, int length) => text + new string(' ', length - typed);

            IRenderable Build()
            {
                var titleText = Markup.Escape(Strings.Credits_Title[..title]);
                var titleCursor = line == 0 && cursor ? Cursor : " ";

                var typedWidth = figlet == 0 ? 0 : RenderLines(new FigletText(font, Name[..figlet])).Max(x => x.Length);
                var figletLines = name.Select((x, i) =>
                {
                    var typed = x.Length < typedWidth ? x : x[..typedWidth];
                    var lineCursor = line == 1 && cursor && i == name.Length - 1 ? Cursor : " ";

                    return Pad(Markup.Escape(typed) + lineCursor, typed.Length, nameWidth);
                });

                var linkText = link == 0 ? "" : UI.Link(Url, Markup.Escape(Url[..link]));
                var linkCursor = line >= 2 && cursor ? Cursor : " ";

                var rows = new List<IRenderable>
                {
                    new Markup(Pad($"[bold {Color.LightSlateBlue}]{titleText}[/]{titleCursor}", title, Strings.Credits_Title.Length)).Centered(),
                    new Text(string.Empty),
                    new Text(string.Empty),
                    new Markup(string.Join("\n", figletLines)).Centered(),
                    new Text(string.Empty),
                    new Text(string.Empty),
                    new Markup(Pad($"{linkText}{linkCursor}", link, Url.Length)).Centered(),
                    new Markup(line == 3 ? $"[italic {Color.Grey}]{Strings.Common_CtrlClick}[/]" : " ").Centered(),
                };

                return new Align(new Rows(rows), HorizontalAlignment.Center, VerticalAlignment.Middle)
                {
                    Height = Console.WindowHeight - 1,
                };
            }

            AnsiConsole.Clear();
            AnsiConsole.Live(Build())
                .Start(ctx =>
                {
                    void Wait(int milliseconds)
                    {
                        if (!skip && Console.KeyAvailable)
                        {
                            Console.ReadKey(true);
                            skip = true;
                        }

                        if (!skip)
                            Thread.Sleep(milliseconds);
                    }

                    void Type(ref int typed, int length, Func<int, int> delay)
                    {
                        while (typed < length)
                        {
                            typed++;
                            ctx.UpdateTarget(Build());
                            Wait(delay(typed));
                        }
                    }

                    void Blink(int times)
                    {
                        for (var i = 0; i < times * 2 && !skip; i++)
                        {
                            cursor = !cursor;
                            ctx.UpdateTarget(Build());
                            Wait(265);
                        }

                        cursor = true;
                    }

                    Blink(2);
                    Type(ref title, Strings.Credits_Title.Length, _ => 45);
                    Blink(1);

                    line = 1;
                    Type(ref figlet, Name.Length, x => Name[x - 1] == ' ' ? 20 : 140);
                    Blink(1);

                    line = 2;
                    Type(ref link, Url.Length, _ => 25);

                    line = 3;
                    ctx.UpdateTarget(Build());

                    while (!Console.KeyAvailable)
                    {
                        cursor = !cursor;
                        ctx.UpdateTarget(Build());
                        Thread.Sleep(530);
                    }
                });

            Console.ReadKey(true);
            AnsiConsole.Clear();
        }

        private static string[] RenderLines(IRenderable renderable)
        {
            var writer = new StringWriter();
            var console = AnsiConsole.Create(new AnsiConsoleSettings
            {
                Ansi = AnsiSupport.No,
                ColorSystem = ColorSystemSupport.NoColors,
                Out = new AnsiConsoleOutput(writer),
            });

            console.Profile.Width = int.MaxValue / 2;
            console.Write(renderable);

            return writer.ToString().TrimEnd('\n', '\r').Split('\n').Select(x => x.TrimEnd('\r').TrimEnd()).ToArray();
        }
    }
}
