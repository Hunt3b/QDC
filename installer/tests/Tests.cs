// Tries Core.cs against tests/server.py. Run with tests/run.sh.
using System;
using System.IO;
using System.Linq;
using System.Threading;
using Qdc;

static class Tests
{
    static string root, control;
    static int bad;

    static void Is(bool ok, string what)
    {
        Console.WriteLine((ok ? "ok    " : "WRONG ") + what);
        if (!ok) bad++;
    }

    static string Read(string dir, string path) { return File.ReadAllText(Path.Combine(dir, path)); }
    static bool Has(string dir, string path) { return File.Exists(Path.Combine(dir, path)); }

    static void Write(string dir, string path, string text)
    {
        path = Path.Combine(dir, path);
        Directory.CreateDirectory(Path.GetDirectoryName(path));
        File.WriteAllText(path, text);
    }

    static void Mode(string m) { File.WriteAllText(control, m); File.WriteAllText(control + ".log", ""); }

    static Exception Fails(Action a)
    {
        try { a(); return null; } catch (Exception e) { return e; }
    }

    static Round At(string tag, string name)
    {
        return new Round { Name = name, Commit = tag };
    }

    /// <summary>A round 1 folder that has been played.</summary>
    static string Played(string name, bool byHand = false)
    {
        string dir = Path.Combine(root, name);
        Mode("");
        Core.Apply(dir, At("round-1", "Round 1"), new Progress());
        if (byHand) File.Delete(Path.Combine(dir, Core.Marker));
        Write(dir, "qdc/data/qdc_save.txt", "level 12 hero");
        Write(dir, "qdc/data/qdc_settings.txt", "font 3");
        Write(dir, "qdc/data/qdc_ranger.iqm", "made at home");
        Write(dir, "qdc/config.cfg", "bind w");
        Write(dir, "qdc/autoexec.cfg", "mine");
        Write(dir, "qdc/screenshots/a.png", "pic");
        Write(dir, "id1/PAK0.PAK", "PACK0");
        Write(dir, "fteqw64.exe", "MZ old");
        return dir;
    }

    static bool Kept(string dir)
    {
        return Read(dir, "qdc/data/qdc_save.txt") == "level 12 hero" && Read(dir, "qdc/data/qdc_settings.txt") == "font 3"
            && Read(dir, "qdc/data/qdc_ranger.iqm") == "made at home" && Read(dir, "qdc/config.cfg") == "bind w"
            && Read(dir, "qdc/autoexec.cfg") == "mine" && Has(dir, "qdc/screenshots/a.png")
            && Read(dir, "id1/PAK0.PAK") == "PACK0" && Read(dir, "fteqw64.exe") == "MZ old";
    }

    static bool IsRound(string dir, int n)
    {
        return Read(dir, "qdc/progs.dat").StartsWith("code " + n) && Core.InstalledRound(dir) == "Round " + n
            && !Directory.Exists(Path.Combine(dir, ".qdc-work")) && !Has(dir, ".qdc-unfinished");
    }

    static int Main(string[] args)
    {
        root = args[0];
        control = Path.Combine(root, "control");
        string at = args[1];
        Core.Api = at + "/api"; Core.Raw = at + "/raw"; Core.Zip = at + "/zip"; Core.EnginePage = at + "/engine.html";
        Core.EngineAnyHost = true;
        var p = new Progress();

        Mode("");
        var latest = Core.LatestRound(CancellationToken.None);
        Is(latest.Name == "Round 2" && latest.Notes == "- new things in 2", "finds the newest round and its text");
        string dir = Path.Combine(root, "fresh");
        var o = Core.Apply(dir, latest, p);
        Is(IsRound(dir, 2) && o.Backup == null && Has(dir, "qdc/a b#1.txt"), "installs from nothing");
        Is(File.ReadAllText(control + ".log").Contains("/zip/") && !File.ReadAllText(control + ".log").Contains("progs.dat"), "a new install comes as one zip");
        Core.GetEngine(dir, p);
        Is(Core.FindEngine(dir).EndsWith("fteqw64.exe") && !Has(dir, "fteqwsv64.exe"), "fetches the engine and not the server");
        Mode("");
        o = Core.Apply(dir, Core.LatestRound(CancellationToken.None), p);
        Is(o.Changed == 0 && !File.ReadAllText(control + ".log").Contains("progs.dat"), "nothing to do when it is up to date");
        File.Delete(Path.Combine(dir, "qdc/progs.dat"));
        o = Core.Apply(dir, Core.LatestRound(CancellationToken.None), p);
        Is(o.Changed == 1 && IsRound(dir, 2), "repairs a missing file");

        dir = Played("upgrade");
        Mode("");
        o = Core.Apply(dir, Core.LatestRound(CancellationToken.None), p);
        Is(IsRound(dir, 2) && Kept(dir), "upgrades and keeps what is the player's");
        Is(!Has(dir, "qdc/gone.txt") && o.Removed == 1, "clears away a file that the new round dropped");
        Is(Has(o.Backup, "qdc/data/qdc_save.txt") && Has(o.Backup, "qdc/config.cfg") && !o.KeptEdits, "keeps a copy of the save");
        Is(!File.ReadAllText(control + ".log").Contains("/zip/"), "fetches only what changed");
        Is(Read(dir, "qdc/data/maps/m.txt") == "map 2\n", "upgrades the game's own files in qdc/data/maps");

        dir = Played("byhand", true);
        Write(dir, "qdc/progs.dat", "my own code");
        Write(dir, "qdc/mine.txt", "added by me");
        o = Core.Apply(dir, Core.LatestRound(CancellationToken.None), p);
        Is(IsRound(dir, 2) && Kept(dir) && !Has(dir, "qdc/gone.txt"), "upgrades a folder that was set up by hand");
        Is(o.KeptEdits && Read(o.Backup, "qdc/progs.dat") == "my own code" && Has(dir, "qdc/mine.txt"), "keeps files the player changed or added");

        dir = Played("flaky");
        Mode("flaky");
        Core.Apply(dir, Core.LatestRound(CancellationToken.None), p);
        Is(IsRound(dir, 2) && Kept(dir), "gets through a line that breaks off");

        dir = Played("damage");
        Mode("damage");
        var e = Fails(() => Core.Apply(dir, Core.LatestRound(CancellationToken.None), p));
        Is(e is InstallError && IsRound(dir, 1) && Kept(dir) && Has(dir, "qdc/gone.txt"), "a damaged download changes nothing: " + (e == null ? "" : e.Message));

        dir = Played("refuse");
        Mode("refuse");
        Core.Apply(dir, Core.LatestRound(CancellationToken.None), p);
        Is(IsRound(dir, 2) && Kept(dir), "takes the zip when single files are refused");

        dir = Played("cancel");
        var c = new CancellationTokenSource();
        e = Fails(() => Core.Apply(dir, Core.LatestRound(CancellationToken.None),
            new Progress { Cancel = c.Token, Report = (t, d) => { if (t.StartsWith("Downloading")) c.Cancel(); } }));
        Is(e is OperationCanceledException && IsRound(dir, 1) && Kept(dir), "cancelling changes nothing");

        dir = Played("fails");
        e = Fails(() => Core.Apply(dir, Core.LatestRound(CancellationToken.None),
            new Progress { Report = (t, d) => { if (t.StartsWith("Putting Round") && d > .5) throw new IOException("a locked file"); } }));
        Is(e is InstallError && IsRound(dir, 1) && Kept(dir) && Has(dir, "qdc/gone.txt") && !Has(dir, "qdc/a b#1.txt"), "puts everything back when a file can't be changed");

        // The computer goes off half way: old files moved out, one new file in.
        dir = Played("poweroff");
        Write(dir, ".qdc-unfinished", "qdc/a b#1.txt\n");
        Write(dir, "qdc/a b#1.txt", "half");
        Write(dir, ".qdc-work/old/qdc/progs.dat", Read(dir, "qdc/progs.dat"));
        File.Delete(Path.Combine(dir, "qdc/progs.dat"));
        Core.Apply(dir, Core.LatestRound(CancellationToken.None), p);
        Is(IsRound(dir, 2) && Kept(dir), "finishes an upgrade that was cut short");

        dir = Played("zip");
        Mode("private");
        e = Fails(() => Core.LatestRound(CancellationToken.None));
        Is(e is InstallError && e.Message.Contains("private"), "says so when GitHub is closed");
        var z = Core.RoundInZip(Path.Combine(root, "round-2.zip"), p);
        o = Core.Apply(dir, z, p);
        Is(z.Name == "Round 2" && IsRound(dir, 2) && Kept(dir) && !Has(dir, "qdc/gone.txt"), "upgrades from a zip without the internet");
        Is(Fails(() => Core.RoundInZip(Path.Combine(root, "other.zip"), p)) is InstallError, "refuses a zip of something else");

        Is(new[] { "../x", "a/../b", "/x", "C:/x", "a\\b", "a//b", "a/b ", "a./b", "" }.All(s => !Core.IsSafePath(s))
            && Core.IsSafePath("qdc/data/maps/a b.txt"), "tells safe names from unsafe ones");
        var evil = new Round { Name = "Round 3", Commit = "round-2", Files = new System.Collections.Generic.List<GameFile> { new GameFile { Path = "../evil.txt", Sha = "x", Size = 1 } } };
        Is(Fails(() => Core.Apply(dir, evil, p)) is InstallError, "refuses files that leave the folder");
        Is(Core.EngineIn("<a href='https://fastdl.idtech.space/bin/fteqw-win-x86_64-2027-01-02.zip'>") != null, "reads the engine page");
        Core.EngineAnyHost = false;
        Is(Core.EngineIn("<a href='https://evil.example/fteqw-win-x86_64-1.zip'>") == null
            && Core.EngineIn("<a href='http://fteqw.org/fteqw-win-x86_64-1.zip'>") == null
            && Core.EngineIn("<a href='https://notfteqw.org/fteqw-win-x86_64-1.zip'>") == null, "takes the engine from its makers only");
        Is(Core.SteamLibraries("\"path\"\t\t\"D:\\\\Games\\\\Steam\"").Single() == @"D:\Games\Steam", "reads Steam's list of folders");
        Is(Core.FindQdcIn(Path.Combine(root, "zip", "qdc")) == Path.Combine(root, "zip") && Core.FindQdcIn(root) == null, "finds the QDC folder that is meant");
        Is(Core.FindId1In(dir) == Path.Combine(dir, "id1") && Core.FindId1In(root) == null, "finds id1 from the folder above it");
        string q = Path.Combine(root, "quake");
        Write(q, "id1/pak0.pak", "PACK new"); Write(q, "id1/config.cfg", "old binds");
        string n2 = Path.Combine(root, "n2");
        Core.CopyId1(Core.FindId1In(q), n2, p);
        Is(Read(n2, "id1/pak0.pak") == "PACK new" && !Has(n2, "id1/config.cfg"), "copies pak files and nothing else");

        Console.WriteLine(bad == 0 ? "ALL GOOD" : bad + " WRONG");
        return bad == 0 ? 0 : 1;
    }
}
