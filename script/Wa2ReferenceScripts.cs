// SPDX-License-Identifier: Apache-2.0
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

// Build the catalog from the exact script tables mounted for this edition.
// No exported transcript, prebuilt index or writable game directory is needed.
internal static class Wa2ReferenceScripts
{
    public static Wa2ReferenceCatalog Create(string titles, Encoding encoding, Func<string, byte[]> readScript)
    {
        var catalog = new Wa2ReferenceCatalog();
        var seen = new HashSet<string>();
        foreach (string row in titles.Split('\n'))
        {
            int comma = row.IndexOf(',');
            if (comma < 1) continue;
            string id = row[..comma].Trim();
            int route = Wa2ReferenceCatalog.RouteFor(id);
            if (route < 1 || !seen.Add(id)) continue;

            byte[] script = readScript(id + ".bnr");
            if (script == null) continue;
            byte[] table = readScript(id + ".txt");
            string[] tokens = table == null ? Array.Empty<string>() : Wa2ReferenceText.Decode(table, encoding).Split(',');
            var points = ReadMessages(script, tokens);
            if (points.Count == 0) continue;
            catalog.HasTranscript |= points.Exists(p => p.Text.Length != 0);
            catalog.Scenes.Add(new(id, row[(comma + 1)..].Trim(), route, points));
            catalog.Count += points.Count;
        }
        if (catalog.Count == 0) throw new InvalidDataException("未找到可回看的本篇剧情，请检查游戏目录。");
        InheritSceneImages(catalog);
        return catalog;
    }

    // Interlude scripts often keep the previous chapter's picture. Carry the
    // last resolved path forward within the same archive route.
    private static void InheritSceneImages(Wa2ReferenceCatalog catalog)
    {
        var carry = new Dictionary<int, string>();
        foreach (var scene in catalog.Scenes)
        {
            carry.TryGetValue(scene.Route, out string image);
            image ??= "";
            for (int i = 0; i < scene.Lines.Count; i++)
            {
                var line = scene.Lines[i];
                if (line.ImagePath.Length == 0 && image.Length > 0)
                    scene.Lines[i] = line with { ImagePath = image };
                else if (line.ImagePath.Length > 0)
                    image = line.ImagePath;
            }
            if (image.Length > 0) carry[scene.Route] = image;
        }
    }

    // Keep existing scene:line addresses. Visible choices consume line numbers
    // too, but are never selectable messages. VM locations come only from BNR.
    private static int[] LineNumbers(string[] tokens, out int count)
    {
        var numbers = new int[tokens.Length];
        count = 0;
        int pending = -1;
        for (int i = 0; i < tokens.Length; i++)
        {
            string text = tokens[i].Trim();
            if (!IsText(text)) continue;
            bool quote = text.StartsWith('「') || text.StartsWith('“') && text.EndsWith('”') ||
                text.StartsWith('『') && text.EndsWith('』') && !text.Contains('\n') && !text.Contains("\\n");
            if (pending >= 0 && !quote) numbers[pending] = ++count;
            pending = -1;
            if (text == "？？？" || text.Length <= 10 && text[0] is not ('「' or '『' or '“' or '（') &&
                !text.Contains("\\n") && text.AsSpan().IndexOfAny("\n。，、！？!?…—") < 0 &&
                text.AsSpan().IndexOfAnyInRange('\u4e00', '\u9fff') >= 0)
                pending = i;
            else numbers[i] = ++count;
        }
        if (pending >= 0) numbers[pending] = ++count;
        return numbers;
    }

    private static readonly string[] Prefixes = { "mv", "@", "F", "Csys_", "D<", "pf", "weather", "sakura", "page_", "sys_", "B0", "T0" };
    private static readonly string[] Extensions = { ".tga", ".amp", ".ani", ".wav", ".ogg", ".avi", ".psh", ".bmp", ".dat", ".fnc", ".pk" };

    private static bool IsText(string token)
    {
        if (token.AsSpan().IndexOfAnyInRange('\u4e00', '\u9fff') < 0 && token.AsSpan().IndexOfAny("「」『』“”（）…—？") < 0)
            return false;
        foreach (var prefix in Prefixes)
            if (token.StartsWith(prefix, StringComparison.Ordinal)) return false;
        foreach (var ext in Extensions)
            if (token.EndsWith(ext, StringComparison.OrdinalIgnoreCase)) return false;
        return true;
    }

    private static List<Wa2ReferencePoint> ReadMessages(ReadOnlySpan<byte> script, string[] tokens)
    {
        var points = new List<Wa2ReferencePoint>();
        var words = MemoryMarshal.Cast<byte, int>(script);
        if (script.Length % 4 != 0 || words.Length < 3 || words[0] != 0x5243534c ||
            words[2] < 0 || words[1] != 12L + 8L * words[2] || words[1] > script.Length) return points;

        int[] numbers = LineNumbers(tokens, out int last);
        int date = 0, speaker = -1, literal = -1, timeMode = 0;
        string image = "";
        var args = new List<int?>();
        // Each else/else-if arm starts with the picture and time from before
        // the if, even though the catalog visits every arm in file order.
        var alternatives = new Dictionary<int, (int Time, string Image)>();
        string Text(int n) => (uint)n < (uint)tokens.Length ? Wa2ReferenceText.Clean(tokens[n]) : "";

        // Walk instruction boundaries, never inspect the contents of a jump
        // table as code. A dialogue uses the TXT token, not the message ID.
        for (int i = words[1] / 4; i + 1 < words.Length;)
        {
            int start = i;
            int cmd = words[i++], op = words[i++];
            if (cmd == 0)
            {
                if (op == 2 && i + 1 < words.Length)
                    alternatives[words[i]] = (timeMode, image);
                else if ((op is 3 or 4) && alternatives.Remove(start * 4, out var entry))
                {
                    (timeMode, image) = entry;
                    if (op == 3 && i < words.Length) alternatives[words[i]] = entry;
                }
                if (op == 7)
                {
                    if (i >= words.Length || words[i] is < 0 or > 64) return points;
                    i += 2 + 2 * words[i];
                }
                else i += op switch { 2 => 2, 3 or 6 or 12 => 1, 5 => 4, _ => 0 };
                args.Clear();
            }
            else if (cmd == 5)
            {
                if (i >= words.Length) return points;
                args.Add(op == 3 ? words[i] : null);
                i++;
            }
            else if (cmd == 4)
            {
                if (op == 0xaa && args.Count > 0 && args[0] is int mode && mode is >= 0 and <= 9)
                    timeMode = mode;
                else if (ImagePath(op, args, timeMode) is string path)
                    image = path;
                else if (op is 0x90 or 0xdf) speaker = literal;
                else if (op == 0xcb && words[..i] is [.., 5, 3, var year, 5, 3, var month,
                         5, 3, var day, 5, 3, _, 5, 3, _, 4, _])
                {
                    date = year is >= 1000 and <= 9999 && month is >= 1 and <= 12 && day is >= 1 and <= 31
                        ? year * 10000 + month * 100 + day : 0;
                }
                else if (op is 0x82 or 0x83 or 0x85 && words[..i] is
                    [.., 3, var token, 5, 3, var message, 5, 3, _, 4, _] && (uint)message < 4096)
                {
                    int number = (uint)token < (uint)numbers.Length ? numbers[token] : 0;
                    // Give previously unnumbered messages their own address
                    // after the regular rows, without renumbering later lines.
                    string text = Text(token);
                    if (number == 0 && text.Length != 0) number = ++last;
                    points.Add(new(number, message, i * 4, date, Text(speaker), text, image));
                    speaker = -1;
                }
                args.Clear();
            }
            else if (cmd is 1 or 2 or 3) args.Add(null);
            else if (cmd == 6)
            {
                // Wa2Script.ParseCalc replaces operands with one value.
                // In particular a computed transition must occupy just slot 0.
                if (op == 0x1e) args.Clear();
                else if ((op is >= 0 and <= 0x16 or 0x1b) && args.Count >= 2)
                {
                    int? right = args[^1];
                    args.RemoveAt(args.Count - 1);
                    args[^1] = op switch {
                        0x10 => args[^1] + right,
                        0x11 => args[^1] - right,
                        _ => null
                    };
                }
                else if ((op is >= 0x17 and <= 0x1a) && args.Count > 0)
                    args[^1] = op == 0x17 ? -args[^1] : null;
            }
            else return points;
            if (i <= start) return points;
            literal = cmd == 3 ? op : -1;
        }
        return points;
    }

    // Match Wa2Func B/V/B2/V2: args[1] and args[2] form the picture ID.
    // Zero is a real black frame. Only negative IDs keep the last picture.
    private static string ImagePath(int op, List<int?> args, int timeMode)
    {
        bool background = op is 0x92 or 0x93 or 0xe1 or 0xe2;
        bool cg = op is 0x94 or 0xe3;
        if (!background && !cg || args.Count < 3 || args[1] is not int major || args[2] is not int minor)
            return null;
        int id = major * 10 + minor;
        if (id < 0) return null;
        return cg ? $"v{id:D6}.tga" : $"b{id / 10:D4}{id % 10}{timeMode}.tga";
    }
}
