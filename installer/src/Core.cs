// What the installer does, without any windows: finding things, comparing,
// downloading and putting files in place. Ui.cs draws it, tests/Tests.cs tries it.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Web.Script.Serialization;

namespace Qdc
{
    /// <summary>A problem that is explained to the player in its message.</summary>
    public class InstallError : Exception
    {
        public InstallError(string message, Exception why = null) : base(message, why) { }
    }

    /// <summary>The computer or GitHub asked us to slow down: try the other way.</summary>
    class RefusedError : InstallError
    {
        public RefusedError(string message) : base(message) { }
    }

    class MissingError : InstallError
    {
        public MissingError(string message, Exception why) : base(message, why) { }
    }

    public class GameFile
    {
        public string Path;     // with forward slashes, from the QDC folder
        public string Sha;      // as git counts it
        public long Size;
    }

    public class Round
    {
        public string Name = "";        // "Round 34"
        public string Notes = "";
        public string Commit;           // null when it came out of a zip file
        public string ZipFile;          // null when it comes from GitHub
        public string ZipRoot = "";     // the folder inside the zip
        public List<GameFile> Files;

        public int Number { get { return Core.NumberIn(Name); } }
    }

    public class Outcome
    {
        public int Changed, Removed;
        public string Backup;           // null when there was nothing to keep
        public bool KeptEdits;          // files the player had changed are in the backup
        public string RoundName;
    }

    public class Progress
    {
        public Action<string, double> Report = (text, part) => { };
        public Action<string> Log = line => { };
        public CancellationToken Cancel = CancellationToken.None;
    }

    public static class Core
    {
        public const string Repo = "Hunt3b/QDC";
        // The tests point these at a server of their own.
        public static string Api = "https://api.github.com/repos/" + Repo;
        public static string Raw = "https://raw.githubusercontent.com/" + Repo;
        public static string Zip = "https://codeload.github.com/" + Repo + "/zip";
        public static string EnginePage = "https://www.fteqw.org/";
        // Used when the page can't be read or has changed its looks.
        public static string EngineFallback = "https://fastdl.idtech.space/bin/fteqw-win-x86_64-2026-07-13.zip";
        public static bool EngineAnyHost = false;

        public const string Marker = ".qdc-install.json";   // what we installed, and which files
        const string Work = ".qdc-work";                     // half finished downloads
        const string UnderWay = ".qdc-unfinished";           // there while files are being swapped
        static readonly StringComparer Any = StringComparer.OrdinalIgnoreCase;

        // ------------------------------------------------------------ small helpers

        public static int NumberIn(string name)
        {
            var m = Regex.Match(name ?? "", @"round[\s-]*(\d+)", RegexOptions.IgnoreCase);
            return m.Success ? int.Parse(m.Groups[1].Value) : 0;
        }

        static string Local(string dir, string path)
        {
            return Path.Combine(dir, path.Replace('/', Path.DirectorySeparatorChar));
        }

        /// <summary>False for anything that could land outside the QDC folder.</summary>
        public static bool IsSafePath(string path)
        {
            if (string.IsNullOrEmpty(path) || path.IndexOfAny(new[] { '\\', ':', '*', '?', '"', '<', '>', '|' }) >= 0
                || path.Any(c => c < 32)) return false;
            return path.Split('/').All(p => p.Length > 0 && p.TrimEnd('.', ' ').Length == p.Length);
        }

        /// <summary>The player's own files. Whatever GitHub holds, these are never written or removed.</summary>
        public static bool IsPlayers(string path)
        {
            string p = path.ToLowerInvariant();
            return p.StartsWith("id1/") || p.StartsWith("rerelease/") || p.StartsWith("backups/")
                || p.StartsWith("qdc/data/qdc_") || p.StartsWith("qdc/screenshots/") || p.StartsWith(".qdc-")
                || p == "qdc/config.cfg" || p == "qdc/fte.cfg" || p == "qdc/autoexec.cfg"
                || (p.IndexOf('/') < 0 && (p.EndsWith(".exe") || p.EndsWith(".dll")));
        }

        static HashAlgorithm StartHash(long size)
        {
            var sha = SHA1.Create();
            byte[] head = Encoding.ASCII.GetBytes("blob " + size + "\0");
            sha.TransformBlock(head, 0, head.Length, null, 0);
            return sha;
        }

        static string EndHash(HashAlgorithm sha)
        {
            sha.TransformFinalBlock(new byte[0], 0, 0);
            return BitConverter.ToString(sha.Hash).Replace("-", "").ToLowerInvariant();
        }

        /// <summary>Copies (to may be null) and returns the hash git would give the contents.</summary>
        static string CopyAndHash(Stream from, Stream to, long size, Action<int> moved, CancellationToken cancel)
        {
            using (var sha = StartHash(size))
            {
                var buf = new byte[81920];
                int n;
                while ((n = from.Read(buf, 0, buf.Length)) > 0)
                {
                    cancel.ThrowIfCancellationRequested();
                    sha.TransformBlock(buf, 0, n, null, 0);
                    if (to != null) to.Write(buf, 0, n);
                    if (moved != null) moved(n);
                }
                return EndHash(sha);
            }
        }

        public static string HashFile(string file)
        {
            using (var f = new FileStream(file, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
                return CopyAndHash(f, null, f.Length, null, CancellationToken.None);
        }

        static bool Same(string file, GameFile want)
        {
            var info = new FileInfo(file);
            return info.Exists && info.Length == want.Size && HashFile(file) == want.Sha;
        }

        static void DeleteFolder(string dir)
        {
            try { if (Directory.Exists(dir)) Directory.Delete(dir, true); }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }

        // ------------------------------------------------------------ what is on this computer

        public static bool IsQdc(string dir)
        {
            return !string.IsNullOrEmpty(dir) && File.Exists(Path.Combine(dir, "Play QDC.bat"))
                && Directory.Exists(Path.Combine(dir, "qdc"));
        }

        /// <summary>The QDC folder somebody means: this one, or the one just inside it.
        /// Null when there is none.</summary>
        public static string FindQdcIn(string dir)
        {
            if (string.IsNullOrWhiteSpace(dir)) return null;
            try
            {
                dir = Path.GetFullPath(dir.Trim().Trim('"'));
                if (IsQdc(dir)) return dir;
                string inside = Path.Combine(dir, "QDC");
                if (IsQdc(inside)) return inside;
                string parent = Path.GetDirectoryName(dir);       // they chose qdc\qdc
                if (parent != null && IsQdc(parent) && Any.Equals(Path.GetFileName(dir), "qdc")) return parent;
            }
            catch (Exception e) { if (!IsFileTrouble(e)) throw; }
            return null;
        }

        static bool IsFileTrouble(Exception e)
        {
            return e is IOException || e is UnauthorizedAccessException || e is ArgumentException
                || e is NotSupportedException || e is System.Security.SecurityException;
        }

        static string MemoryFile
        {
            get
            {
                return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
                    "QDC", "installer.txt");
            }
        }

        public static void Remember(string dir)
        {
            try
            {
                Directory.CreateDirectory(Path.GetDirectoryName(MemoryFile));
                File.WriteAllText(MemoryFile, dir);
            }
            catch (Exception e) { if (!IsFileTrouble(e)) throw; }
        }

        public static string FindInstall(string toolDir)
        {
            var places = new List<string>();
            try { if (File.Exists(MemoryFile)) places.Add(File.ReadAllText(MemoryFile).Trim()); }
            catch (Exception e) { if (!IsFileTrouble(e)) throw; }
            if (IsQdc(toolDir)) places.Insert(0, toolDir);
            places.Add(toolDir);
            places.Add(@"C:\QDC");
            return places.Select(FindQdcIn).FirstOrDefault(d => d != null);
        }

        public static string InstalledRound(string dir)
        {
            var marker = ReadMarker(dir);
            // The README is part of the game, so it is right after a manual update too.
            string readme = Path.Combine(dir, "README.md");
            if (File.Exists(readme))
            {
                string name = RoundInReadme(File.ReadLines(readme).Take(5));
                if (name != null) return name;
            }
            return marker != null ? marker.Name : "unknown round";
        }

        static string RoundInReadme(IEnumerable<string> lines)
        {
            int n = NumberIn(string.Join(" ", lines));
            return n > 0 ? "Round " + n : null;
        }

        /// <summary>The folder with PAK0.PAK that somebody means, or null.</summary>
        public static string FindId1In(string dir)
        {
            if (string.IsNullOrWhiteSpace(dir)) return null;
            try
            {
                dir = Path.GetFullPath(dir.Trim().Trim('"'));
                foreach (string d in new[] { dir, Path.Combine(dir, "id1"), Path.Combine(dir, "Id1") })
                    if (IsPak(Pak(d, "pak0.pak"))) return d;
            }
            catch (Exception e) { if (!IsFileTrouble(e)) throw; }
            return null;
        }

        /// <summary>A file by name in any mix of capitals, or null.</summary>
        public static string Pak(string dir, string name)
        {
            if (!Directory.Exists(dir)) return null;
            return Directory.GetFiles(dir).FirstOrDefault(f => Any.Equals(Path.GetFileName(f), name));
        }

        static bool IsPak(string file)
        {
            if (file == null) return false;
            using (var f = new FileStream(file, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
                return f.ReadByte() == 'P' && f.ReadByte() == 'A' && f.ReadByte() == 'C' && f.ReadByte() == 'K';
        }

        /// <summary>Looks where Steam and GOG put Quake.</summary>
        public static string FindQuake()
        {
            var games = new List<string>();
            var steam = new List<string>();
            foreach (string key in new[] { @"HKEY_CURRENT_USER\Software\Valve\Steam",
                                           @"HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Valve\Steam" })
                foreach (string value in new[] { "SteamPath", "InstallPath" })
                {
                    string found = Registry(key, value);
                    if (found != null) steam.Add(found);
                }
            steam.Add(@"C:\Program Files (x86)\Steam");
            foreach (string s in steam.ToList())
            {
                string list = Path.Combine(s, "steamapps", "libraryfolders.vdf");
                try { if (File.Exists(list)) steam.AddRange(SteamLibraries(File.ReadAllText(list))); }
                catch (Exception e) { if (!IsFileTrouble(e)) throw; }
            }
            games.AddRange(steam.Select(s => Path.Combine(s, "steamapps", "common", "Quake")));
            string gog = Registry(@"HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\GOG.com\Games\1435828198", "path");
            if (gog != null) games.Add(gog);
            games.AddRange(new[] { @"C:\GOG Games\Quake", @"C:\Program Files (x86)\GOG Galaxy\Games\Quake", @"C:\Quake" });
            return games.Select(FindId1In).FirstOrDefault(d => d != null)
                ?? games.Select(g => FindId1In(Path.Combine(g, "rerelease"))).FirstOrDefault(d => d != null);
        }

        public static IEnumerable<string> SteamLibraries(string vdf)
        {
            return Regex.Matches(vdf, "\"path\"\\s+\"([^\"]+)\"").Cast<Match>()
                .Select(m => m.Groups[1].Value.Replace(@"\\", @"\"));
        }

        static string Registry(string key, string value)
        {
            try { return Microsoft.Win32.Registry.GetValue(key, value, null) as string; }
            catch (Exception e) { if (!IsFileTrouble(e)) throw; return null; }
        }

        public static string FindEngine(string dir)
        {
            if (!Directory.Exists(dir)) return null;
            return Directory.GetFiles(dir, "*.exe").FirstOrDefault(f => IsEngineName(Path.GetFileName(f)));
        }

        // The same rule as tools\find_fte.bat, which starts the game.
        static bool IsEngineName(string name)
        {
            name = name.ToLowerInvariant();
            return name.StartsWith("fte") && name.EndsWith(".exe") && !name.Contains("qcc") && !name.Contains("sv");
        }

        // ------------------------------------------------------------ the web

        static HttpWebRequest Ask(string url)
        {
            var r = (HttpWebRequest)WebRequest.Create(url);
            r.UserAgent = "QDC-Installer";
            r.Timeout = r.ReadWriteTimeout = 30000;
            r.AutomaticDecompression = DecompressionMethods.GZip | DecompressionMethods.Deflate;
            return r;
        }

        /// <summary>Gives the answer to use, trying again when the line is bad.</summary>
        static T Fetch<T>(string url, CancellationToken cancel, Func<HttpWebResponse, T> use)
        {
            for (int attempt = 1; ; attempt++)
            {
                cancel.ThrowIfCancellationRequested();
                try
                {
                    var ask = Ask(url);
                    using (cancel.Register(ask.Abort))
                    using (var answer = (HttpWebResponse)ask.GetResponse())
                        return use(answer);
                }
                catch (WebException e)
                {
                    cancel.ThrowIfCancellationRequested();
                    var answer = e.Response as HttpWebResponse;
                    int code = answer == null ? 0 : (int)answer.StatusCode;
                    if (answer != null) answer.Close();
                    if (code == 403 || code == 429)
                        throw new RefusedError("GitHub says there were too many downloads from your connection. Wait an hour, then try again.");
                    if (code == 404) throw new MissingError("Not found on the internet: " + url, e);
                    if (code >= 400 && code < 500)
                        throw new InstallError("Not found on the internet (" + code + "): " + url, e);
                    if (attempt == 3)
                        throw new InstallError("The download stopped and three tries didn't help. Check your internet connection, then try again.\r\n" + e.Message, e);
                }
                catch (IOException e)
                {
                    cancel.ThrowIfCancellationRequested();
                    if (IsDiskFull(e)) throw;
                    if (attempt == 3)
                        throw new InstallError("The download kept breaking off. Check your internet connection, then try again.", e);
                }
                if (cancel.WaitHandle.WaitOne(attempt * 1500)) cancel.ThrowIfCancellationRequested();
            }
        }

        static bool IsDiskFull(Exception e)
        {
            int code = System.Runtime.InteropServices.Marshal.GetHRForException(e) & 0xffff;
            return code == 112 || code == 39;
        }

        static string FetchText(string url, CancellationToken cancel)
        {
            return Fetch(url, cancel, a =>
            {
                using (var r = new StreamReader(a.GetResponseStream(), Encoding.UTF8)) return r.ReadToEnd();
            });
        }

        static Dictionary<string, object> FetchJson(string url, CancellationToken cancel)
        {
            return Json.Deserialize<Dictionary<string, object>>(FetchText(url, cancel));
        }

        static JavaScriptSerializer Json { get { return new JavaScriptSerializer { MaxJsonLength = int.MaxValue }; } }

        // ------------------------------------------------------------ which round, and its files

        /// <summary>The newest finished round. Its list of files is only read by LoadFiles.</summary>
        public static Round LatestRound(CancellationToken cancel)
        {
            // Every finished round is a branch called round-34 and so on. Nothing else is offered.
            System.Collections.ArrayList refs;
            try { refs = Json.Deserialize<System.Collections.ArrayList>(FetchText(Api + "/git/matching-refs/heads/round-", cancel)); }
            catch (MissingError e) { throw new InstallError(Closed, e); }
            string commit = null;
            int newest = 0;
            foreach (Dictionary<string, object> r in refs)
            {
                var m = Regex.Match((string)r["ref"], @"^refs/heads/round-(\d{1,6})$");
                if (!m.Success || int.Parse(m.Groups[1].Value) <= newest) continue;
                newest = int.Parse(m.Groups[1].Value);
                commit = (string)((Dictionary<string, object>)r["object"])["sha"];
            }
            if (commit == null) throw new InstallError(Closed);
            var round = new Round { Name = "Round " + newest, Commit = commit };
            try { round.Notes = NotesIn(FetchText(Raw + "/" + commit + "/README.md", cancel), newest); }
            catch (InstallError) { }        // it can be installed without knowing what is new
            return round;
        }

        const string Closed = "QDC's page on GitHub is private or has no finished round yet, so nothing can be downloaded. You can still use a zip of a round.";

        /// <summary>The part of the README under "New in round 34:".</summary>
        public static string NotesIn(string readme, int round)
        {
            var m = Regex.Match(readme.Replace("\r", ""), @"^\*\*New in round " + round + @":?\*\*:?(.*?)(?=^\*\*From round|^#|\z)",
                RegexOptions.Multiline | RegexOptions.Singleline | RegexOptions.IgnoreCase);
            return m.Success ? m.Groups[1].Value.Trim() : "";
        }

        static List<GameFile> FilesOf(string commit, CancellationToken cancel)
        {
            var tree = FetchJson(Api + "/git/trees/" + commit + "?recursive=1", cancel);
            if (tree.ContainsKey("truncated") && (bool)tree["truncated"])
                throw new InstallError("GitHub sent only part of the list of files. Try again later.");
            var files = new List<GameFile>();
            foreach (Dictionary<string, object> f in (System.Collections.ArrayList)tree["tree"])
                if ((string)f["type"] == "blob")
                    files.Add(new GameFile { Path = (string)f["path"], Sha = (string)f["sha"], Size = Convert.ToInt64(f["size"]) });
            return files;
        }

        /// <summary>Opens the zip of a round that the player already has.</summary>
        public static Round RoundInZip(string file, Progress p)
        {
            try
            {
                using (var zip = ZipFile.OpenRead(file))
                {
                    var play = zip.Entries.FirstOrDefault(e => e.Name == "Play QDC.bat");
                    if (play == null || !zip.Entries.Any(e => e.FullName.EndsWith("qdc/progs.dat")))
                        throw new InstallError("That zip doesn't hold a round of QDC.");
                    var round = new Round
                    {
                        ZipFile = file,
                        ZipRoot = play.FullName.Substring(0, play.FullName.Length - play.Name.Length),
                        Files = new List<GameFile>()
                    };
                    var entries = zip.Entries.Where(e => e.Name.Length > 0 && e.FullName.StartsWith(round.ZipRoot)).ToList();
                    long all = Math.Max(1, entries.Sum(e => e.Length)), done = 0;
                    foreach (var e in entries)
                    {
                        using (var s = e.Open())
                            round.Files.Add(new GameFile
                            {
                                Path = e.FullName.Substring(round.ZipRoot.Length),
                                Size = e.Length,
                                Sha = CopyAndHash(s, null, e.Length, n =>
                                {
                                    done += n;
                                    p.Report("Reading the zip", (double)done / all);
                                }, p.Cancel)
                            });
                    }
                    var readme = zip.GetEntry(round.ZipRoot + "README.md");
                    if (readme != null)
                        using (var r = new StreamReader(readme.Open()))
                            round.Name = RoundInReadme(new[] { r.ReadLine() ?? "" }) ?? "";
                    if (round.Name == "") round.Name = "Unknown round";
                    return round;
                }
            }
            catch (InvalidDataException e)
            {
                throw new InstallError("That zip is damaged or not finished downloading.", e);
            }
        }

        // ------------------------------------------------------------ what we installed last time

        public class Installed
        {
            public string Name;
            public Dictionary<string, string> Files;
        }

        static Installed ReadMarker(string dir)
        {
            string file = Path.Combine(dir, Marker);
            if (!File.Exists(file)) return null;
            try
            {
                var m = Json.Deserialize<Installed>(File.ReadAllText(file));
                return m == null || m.Files == null ? null : m;
            }
            catch (ArgumentException) { return null; }
            catch (InvalidOperationException) { return null; }
        }

        /// <summary>The files of the round that is there now, or null when nobody knows.</summary>
        static Dictionary<string, string> OldFiles(string dir, bool online, Progress p)
        {
            string name = InstalledRound(dir);
            var marker = ReadMarker(dir);
            if (marker != null && marker.Name == name) return marker.Files;
            if (!online || NumberIn(name) == 0) return null;
            try     // updated by hand: GitHub may still have that round
            {
                var files = FilesOf("round-" + NumberIn(name), p.Cancel);
                return files.ToDictionary(f => f.Path, f => f.Sha);
            }
            catch (InstallError) { return null; }
        }

        // ------------------------------------------------------------ installing and upgrading

        /// <summary>Makes sure that dir can be written to and that nobody is playing.</summary>
        public static void CheckFolder(string dir)
        {
            try
            {
                Directory.CreateDirectory(dir);
                string probe = Path.Combine(dir, ".qdc-probe");
                File.WriteAllText(probe, "");
                File.Delete(probe);
            }
            catch (Exception e)
            {
                if (!IsFileTrouble(e)) throw;
                throw new InstallError("Windows doesn't let me write to " + dir + ". Choose a folder of your own, such as C:\\QDC.", e);
            }
            string engine = FindEngine(dir);
            if (engine == null) return;
            try { using (new FileStream(engine, FileMode.Open, FileAccess.Read, FileShare.None)) { } }
            catch (IOException e) { throw new InstallError("QDC is running. Close the game first, then try again.", e); }
            catch (UnauthorizedAccessException) { }
        }

        static void CheckSpace(string dir, long need)
        {
            try
            {
                long free = new DriveInfo(Path.GetPathRoot(Path.GetFullPath(dir))).AvailableFreeSpace;
                if (free < need + (50L << 20))
                    throw new InstallError(string.Format("There isn't enough room on {0} It needs {1:N0} MB and has {2:N0} MB.",
                        Path.GetPathRoot(Path.GetFullPath(dir)), (need >> 20) + 50, free >> 20));
            }
            catch (ArgumentException) { }       // a network folder: we find out by trying
        }

        /// <summary>Brings dir to the given round. Nothing in dir changes until every
        /// file has arrived and is right, and it is all put back if that then fails.</summary>
        public static Outcome Apply(string dir, Round round, Progress p)
        {
            CheckFolder(dir);
            string work = Path.Combine(dir, Work);
            string fresh = Path.Combine(work, "new"), old = Path.Combine(work, "old");
            string unfinished = Path.Combine(dir, UnderWay);
            bool wasQdc = IsQdc(dir);
            if (File.Exists(unfinished))
            {
                p.Log("The last upgrade was cut short. Finishing it.");
                RollBack(dir, old);     // the computer went off in the middle
                File.Delete(unfinished);
            }
            DeleteFolder(work);
            var made = Directory.CreateDirectory(work);
            made.Attributes |= FileAttributes.Hidden;
            try
            {
                p.Report("Comparing your files with " + round.Name, 0);
                if (round.Files == null) round.Files = FilesOf(round.Commit, p.Cancel);
                foreach (var f in round.Files)
                    if (!IsSafePath(f.Path)) throw new InstallError("This round holds a file with an unsafe name: " + f.Path);
                var files = round.Files.Where(f => !IsPlayers(f.Path)).ToList();
                var before = wasQdc ? OldFiles(dir, round.Commit != null, p) : null;
                var need = new List<GameFile>();
                for (int i = 0; i < files.Count; i++)
                {
                    p.Cancel.ThrowIfCancellationRequested();
                    if (!Same(Local(dir, files[i].Path), files[i])) need.Add(files[i]);
                    p.Report("Comparing your files with " + round.Name, (i + 1.0) / files.Count);
                }
                p.Log(string.Format("{0}: {1} of {2} files to fetch, {3:N1} MB.", round.Name, need.Count, files.Count,
                    need.Sum(f => f.Size) / 1048576.0));
                Collect(round, files, need, work, fresh, p);

                p.Cancel.ThrowIfCancellationRequested();
                CheckFolder(dir);       // somebody may have started the game meanwhile
                var outcome = new Outcome { RoundName = round.Name };
                if (wasQdc)
                {
                    p.Report("Putting your saved game in a safe place", 1);
                    BackUp(dir, need, before, outcome);
                }
                Swap(dir, files, need, before, fresh, old, unfinished, outcome, p);
                WriteMarker(dir, round, files);
                return outcome;
            }
            catch (UnauthorizedAccessException e) { throw new InstallError("Windows refused to change a file. " + e.Message, e); }
            catch (IOException e)
            {
                if (IsDiskFull(e)) throw new InstallError("The disk is full. Nothing was changed.", e);
                throw new InstallError("A file couldn't be read or written. " + e.Message, e);
            }
            finally
            {
                if (!File.Exists(unfinished)) DeleteFolder(work);
            }
        }

        static void WriteMarker(string dir, Round round, List<GameFile> files)
        {
            var m = new Installed { Name = round.Name, Files = files.ToDictionary(f => f.Path, f => f.Sha) };
            string file = Path.Combine(dir, Marker);
            if (File.Exists(file)) File.Delete(file);       // a hidden file can't be written over
            File.WriteAllText(file, Json.Serialize(m));
            File.SetAttributes(file, FileAttributes.Hidden);
        }

        static void Collect(Round round, List<GameFile> all, List<GameFile> need, string work, string fresh, Progress p)
        {
            if (need.Count == 0) return;
            long size = need.Sum(f => f.Size), whole = all.Sum(f => f.Size);
            CheckSpace(work, size);
            if (round.ZipFile != null) { Unpack(round.ZipFile, round.ZipRoot, need, fresh, p, "Unpacking " + round.Name); return; }

            // A few files one by one, or everything in one go when most of it is new.
            if (need.Count <= 400 && size < whole * 6 / 10)
            {
                try { FetchEach(round, need, fresh, p); return; }
                catch (RefusedError) { p.Log("GitHub refused that many single files. Fetching the whole round instead."); }
            }
            CheckSpace(work, size + whole);
            string zip = Path.Combine(work, "round.zip");
            p.Report("Asking GitHub for " + round.Name, 0);
            Fetch(Zip + "/" + round.Commit, p.Cancel, a =>
            {
                using (var from = a.GetResponseStream())
                using (var to = File.Create(zip))
                {
                    // GitHub doesn't say how large the zip is. It is about 55% of the files.
                    double guess = a.ContentLength > 0 ? a.ContentLength : whole * .55;
                    long got = 0;
                    var buf = new byte[81920];
                    int n;
                    while ((n = from.Read(buf, 0, buf.Length)) > 0)
                    {
                        p.Cancel.ThrowIfCancellationRequested();
                        to.Write(buf, 0, n);
                        got += n;
                        p.Report(string.Format("Downloading {0}: {1:N0} MB so far", round.Name, got / 1048576.0),
                            Math.Min(.99, got / guess));
                    }
                }
                return true;
            });
            try
            {
                using (var z = ZipFile.OpenRead(zip))
                    round.ZipRoot = z.Entries.First(e => e.Name == "Play QDC.bat").FullName.Replace("Play QDC.bat", "");
                Unpack(zip, round.ZipRoot, need, fresh, p, "Unpacking " + round.Name);
            }
            catch (InvalidDataException e) { throw new InstallError("The download arrived damaged. Try again.", e); }
            File.Delete(zip);
        }

        static void Unpack(string file, string root, List<GameFile> need, string fresh, Progress p, string text)
        {
            long all = Math.Max(1, need.Sum(f => f.Size)), done = 0;
            using (var zip = ZipFile.OpenRead(file))
                foreach (var f in need)
                {
                    var e = zip.GetEntry(root + f.Path);
                    if (e == null) throw new InstallError("The zip is missing " + f.Path + ".");
                    string to = Local(fresh, f.Path), sha;
                    Directory.CreateDirectory(Path.GetDirectoryName(to));
                    using (var s = e.Open())
                    using (var o = File.Create(to))
                        sha = CopyAndHash(s, o, f.Size, n => { done += n; p.Report(text, (double)done / all); }, p.Cancel);
                    if (sha != f.Sha) throw new InstallError(f.Path + " arrived damaged. Try again.");
                }
        }

        static void FetchEach(Round round, List<GameFile> need, string fresh, Progress p)
        {
            long all = Math.Max(1, need.Sum(f => f.Size)), done = 0;
            var queue = new Queue<GameFile>(need.OrderByDescending(f => f.Size));
            Exception failed = null;
            using (var stop = CancellationTokenSource.CreateLinkedTokenSource(p.Cancel))
            {
                ThreadStart work = () =>
                {
                    try
                    {
                        while (true)
                        {
                            GameFile f;
                            lock (queue) { if (queue.Count == 0) return; f = queue.Dequeue(); }
                            string to = Local(fresh, f.Path);
                            Directory.CreateDirectory(Path.GetDirectoryName(to));
                            string url = Raw + "/" + round.Commit + "/"
                                + string.Join("/", f.Path.Split('/').Select(Uri.EscapeDataString));
                            string sha = Fetch(url, stop.Token, a =>
                            {
                                long mine = 0;
                                try
                                {
                                    using (var s = a.GetResponseStream())
                                    using (var o = File.Create(to))
                                        return CopyAndHash(s, o, f.Size, n =>
                                        {
                                            mine += n;
                                            long now = Interlocked.Add(ref done, n);
                                            p.Report(string.Format("Downloading what changed: {0:N1} of {1:N1} MB",
                                                now / 1048576.0, all / 1048576.0), Math.Min(1, (double)now / all));
                                        }, stop.Token);
                                }
                                catch { Interlocked.Add(ref done, -mine); throw; }
                            });
                            if (sha != f.Sha) throw new InstallError(f.Path + " arrived damaged. Try again.");
                        }
                    }
                    catch (Exception e)
                    {
                        lock (queue) { if (failed == null) failed = e; }
                        stop.Cancel();
                    }
                };
                var threads = Enumerable.Range(0, 6).Select(i => new Thread(work) { IsBackground = true }).ToList();
                threads.ForEach(t => t.Start());
                threads.ForEach(t => t.Join());
            }
            p.Cancel.ThrowIfCancellationRequested();
            if (failed is InstallError) throw failed is RefusedError ? failed : new InstallError(failed.Message, failed);
            if (failed != null) throw new IOException(failed.Message, failed);
        }

        /// <summary>Copies the saves, the settings, and game files that the player had changed.</summary>
        static void BackUp(string dir, List<GameFile> need, Dictionary<string, string> before, Outcome outcome)
        {
            var keep = new List<string>();
            string data = Path.Combine(dir, "qdc", "data");
            if (Directory.Exists(data)) keep.AddRange(Directory.GetFiles(data, "qdc_*.txt"));
            keep.AddRange(new[] { "config.cfg", "fte.cfg", "autoexec.cfg" }
                .Select(n => Path.Combine(dir, "qdc", n)).Where(File.Exists));
            if (before != null)
                foreach (var f in need)
                {
                    string file = Local(dir, f.Path), sha;
                    if (File.Exists(file) && (!before.TryGetValue(f.Path, out sha) || HashFile(file) != sha))
                    {
                        keep.Add(file);
                        outcome.KeptEdits = true;
                    }
                }
            if (keep.Count == 0) return;
            string to = Path.Combine(dir, "Backups", DateTime.Now.ToString("yyyy-MM-dd HH.mm.ss"));
            foreach (string file in keep)
            {
                string copy = Path.Combine(to, file.Substring(dir.Length).TrimStart('\\', '/'));
                Directory.CreateDirectory(Path.GetDirectoryName(copy));
                File.Copy(file, copy, true);
            }
            outcome.Backup = to;
        }

        static void Swap(string dir, List<GameFile> files, List<GameFile> need, Dictionary<string, string> before,
            string fresh, string old, string unfinished, Outcome outcome, Progress p)
        {
            // Files of the last round that are gone from this one. Changed ones stay.
            var now = new HashSet<string>(files.Select(f => f.Path), Any);
            var gone = before == null ? new List<string>()
                : before.Where(f => !now.Contains(f.Key) && IsSafePath(f.Key) && !IsPlayers(f.Key)
                    && File.Exists(Local(dir, f.Key)) && HashFile(Local(dir, f.Key)) == f.Value).Select(f => f.Key).ToList();
            if (need.Count + gone.Count == 0) return;
            Directory.CreateDirectory(old);
            // Which files are new, so that they can be taken away again.
            File.WriteAllLines(unfinished, need.Where(f => !File.Exists(Local(dir, f.Path))).Select(f => f.Path));
            try
            {
                int i = 0;
                foreach (var f in need)
                {
                    string at = Local(dir, f.Path);
                    if (File.Exists(at)) MoveTo(at, Local(old, f.Path));
                    MoveTo(Local(fresh, f.Path), at);
                    p.Report("Putting " + outcome.RoundName + " in place", (double)++i / need.Count);
                }
                foreach (string path in gone) MoveTo(Local(dir, path), Local(old, path));
            }
            catch (Exception)
            {
                p.Log("Something went wrong. Putting the old files back.");
                RollBack(dir, old);
                File.Delete(unfinished);
                throw;
            }
            File.Delete(unfinished);
            outcome.Changed = need.Count;
            outcome.Removed = gone.Count;
        }

        static void MoveTo(string from, string to)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(to));
            if (File.Exists(from)) File.SetAttributes(from, FileAttributes.Normal);
            File.Move(from, to);
        }

        static void RollBack(string dir, string old)
        {
            string list = Path.Combine(dir, UnderWay);
            foreach (string path in File.ReadAllLines(list))
                if (IsSafePath(path) && !IsPlayers(path) && File.Exists(Local(dir, path))) File.Delete(Local(dir, path));
            if (!Directory.Exists(old)) return;
            foreach (string file in Directory.GetFiles(old, "*", SearchOption.AllDirectories))
            {
                string at = Path.Combine(dir, file.Substring(old.Length).TrimStart('\\', '/'));
                if (File.Exists(at)) File.Delete(at);
                MoveTo(file, at);
            }
        }

        // ------------------------------------------------------------ Quake and the engine

        /// <summary>Copies the pak files. The player's Quake folder is only read.</summary>
        public static void CopyId1(string id1, string dir, Progress p)
        {
            string to = Path.Combine(dir, "id1");
            if (Any.Equals(Path.GetFullPath(id1).TrimEnd('\\', '/'), Path.GetFullPath(to))) return;
            var paks = Directory.GetFiles(id1).Where(f => Regex.IsMatch(f, @"\.(pak|pk3)$", RegexOptions.IgnoreCase)).ToList();
            long all = Math.Max(1, paks.Sum(f => new FileInfo(f).Length)), done = 0;
            CheckSpace(dir, all);
            Directory.CreateDirectory(to);
            foreach (string pak in paks)
            {
                string at = Path.Combine(to, Path.GetFileName(pak)), part = at + ".part";
                try
                {
                    using (var i = new FileStream(pak, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
                    using (var o = File.Create(part))
                        CopyAndHash(i, o, i.Length, n =>
                        {
                            done += n;
                            p.Report("Copying your Quake data", (double)done / all);
                        }, p.Cancel);
                    if (File.Exists(at)) File.Delete(at);
                    File.Move(part, at);
                }
                finally { if (File.Exists(part)) File.Delete(part); }
            }
            p.Log("Copied " + paks.Count + " Quake files from " + id1);
        }

        public static string EngineIn(string page)
        {
            var m = Regex.Match(page, "https?://[^\"'\\s<>]*/fteqw-win-x86_64-[0-9A-Za-z.-]+\\.zip");
            if (!m.Success) return null;
            Uri u;
            if (!Uri.TryCreate(m.Value, UriKind.Absolute, out u)) return null;
            if (EngineAnyHost) return m.Value;
            bool ours = u.Scheme == "https" && new[] { "fteqw.org", "idtech.space" }
                .Any(h => u.Host == h || u.Host.EndsWith("." + h));
            return ours ? m.Value : null;
        }

        /// <summary>Gets the engine from the people who make it, and takes the .exe out of the zip.</summary>
        public static void GetEngine(string dir, Progress p)
        {
            p.Report("Fetching the FTEQW engine", 0);
            string url = null;
            try { url = EngineIn(FetchText(EnginePage, p.Cancel)); }
            catch (InstallError) { }
            url = url ?? EngineFallback;
            string zip = Path.Combine(dir, ".qdc-engine.zip"), part = Path.Combine(dir, ".qdc-engine.part");
            try
            {
                Fetch(url, p.Cancel, a =>
                {
                    long got = 0;
                    using (var s = a.GetResponseStream())
                    using (var o = File.Create(zip))
                        CopyAndHash(s, o, 0, n =>
                        {
                            got += n;
                            p.Report("Fetching the FTEQW engine", a.ContentLength > 0 ? (double)got / a.ContentLength : .5);
                        }, p.Cancel);
                    return true;
                });
                using (var z = ZipFile.OpenRead(zip))
                {
                    var exe = z.Entries.Where(e => IsEngineName(e.Name)).OrderByDescending(e => e.Length).FirstOrDefault();
                    if (exe == null) throw new InstallError("The engine's zip holds no engine. Get it from https://www.fteqw.org yourself and put the .exe in " + dir + ".");
                    using (var s = exe.Open())
                    using (var o = File.Create(part)) s.CopyTo(o);
                    using (var f = File.OpenRead(part))
                        if (f.ReadByte() != 'M' || f.ReadByte() != 'Z') throw new InstallError("The engine arrived damaged. Try again.");
                    // One engine only: the .bat files start the first they find.
                    string now = FindEngine(dir), at = now ?? Path.Combine(dir, exe.Name);
                    if (now != null) File.Delete(now);
                    File.Move(part, at);
                    p.Log("Engine: " + Path.GetFileName(at) + " from " + url);
                }
            }
            catch (InvalidDataException e) { throw new InstallError("The engine arrived damaged. Try again.", e); }
            catch (IOException e) { throw new InstallError("The engine couldn't be put in place. " + e.Message, e); }
            finally
            {
                if (File.Exists(zip)) File.Delete(zip);
                if (File.Exists(part)) File.Delete(part);
            }
        }
    }
}
