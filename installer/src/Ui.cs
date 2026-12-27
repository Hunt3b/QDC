// The installer's window: stone, iron and blood from the game itself.
// Pictures are made by make_art.py. All sizes are for a 940 by 600 window and
// are multiplied by "scale" for sharper screens.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
using System.Runtime.Versioning;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("QDC Installer")]
[assembly: AssemblyDescription("Installs and upgrades QDC, a fan-made dungeon crawler for Quake")]
[assembly: AssemblyProduct("QDC: Quake Dungeon Crawler")]
[assembly: AssemblyCompany("QDC contributors")]
[assembly: AssemblyCopyright("Copyright (c) 2026 QDC contributors. MIT licence.")]
[assembly: AssemblyVersion("1.2.0.0")]
[assembly: AssemblyFileVersion("1.2.0.0")]
[assembly: AssemblyInformationalVersion("1.2")]
#if MONO
[assembly: TargetFramework(".NETFramework,Version=v4.7.2")]
#endif

namespace Qdc
{
    static class Program
    {
        [DllImport("user32.dll")] static extern bool SetProcessDPIAware();

        [STAThread]
        static void Main(string[] args)
        {
            System.Net.ServicePointManager.SecurityProtocol |= System.Net.SecurityProtocolType.Tls12;
            System.Net.ServicePointManager.DefaultConnectionLimit = 8;
#if TEST
            if (args[0] != "real") { Core.Api = args[0] + "/api"; Core.Raw = args[0] + "/raw"; Core.Zip = args[0] + "/zip";
            Core.EnginePage = args[0] + "/engine.html"; Core.EngineAnyHost = true; }
#endif
            try { SetProcessDPIAware(); } catch (EntryPointNotFoundException) { } catch (DllNotFoundException) { }
            Application.EnableVisualStyles();
            var stage = new Stage();
#if TEST
            if (args.Length > 1) stage.Shown += (s, e) => stage.Tour(args[1], args[2], args[3]);
#endif
            Application.Run(stage);
        }
    }

    // Windows' own way to make a shortcut. The order of the methods matters.
    [ComImport, Guid("00021401-0000-0000-C000-000000000046")]
    class ShellLink { }

    [ComImport, Guid("000214F9-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IShellLinkW
    {
        void GetPath(IntPtr file, int size, IntPtr data, int flags);
        void GetIDList(out IntPtr list);
        void SetIDList(IntPtr list);
        void GetDescription(IntPtr text, int size);
        void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string text);
        void GetWorkingDirectory(IntPtr dir, int size);
        void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string dir);
        void GetArguments(IntPtr args, int size);
        void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string args);
        void GetHotkey(out short key);
        void SetHotkey(short key);
        void GetShowCmd(out int show);
        void SetShowCmd(int show);
        void GetIconLocation(IntPtr file, int size, out int index);
        void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string file, int index);
        void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string path, int zero);
        void Resolve(IntPtr window, int flags);
        void SetPath([MarshalAs(UnmanagedType.LPWStr)] string file);
    }

    static class Look
    {
        public static readonly Color Bone = Color.FromArgb(226, 212, 184), Dim = Color.FromArgb(158, 144, 122),
            Gold = Color.FromArgb(240, 178, 84), Red = Color.FromArgb(240, 96, 78), Green = Color.FromArgb(132, 200, 96),
            Pit = Color.FromArgb(20, 15, 13);
        static readonly PrivateFontCollection fonts = new PrivateFontCollection();
        static readonly Dictionary<string, Image> images = new Dictionary<string, Image>();

        static Look()
        {
            byte[] b = Bytes("font.ttf");
            IntPtr p = Marshal.AllocCoTaskMem(b.Length);    // the fonts need it for as long as we run
            Marshal.Copy(b, 0, p, b.Length);
            fonts.AddMemoryFont(p, b.Length);
        }

        static byte[] Bytes(string name)
        {
            using (var s = Assembly.GetExecutingAssembly().GetManifestResourceStream(name))
            using (var m = new MemoryStream()) { s.CopyTo(m); return m.ToArray(); }
        }

        public static string Words(string name) { return System.Text.Encoding.UTF8.GetString(Bytes(name)); }

        public static Font Font(float pixels)
        {
#if MONO    // Mono can't draw fonts that aren't installed. Windows can.
            var f = new FontFamily("Barlow Semi Condensed SemiBold");
#else
            var f = fonts.Families[0];
#endif
            var style = f.IsStyleAvailable(FontStyle.Regular) ? FontStyle.Regular : FontStyle.Bold;
            return new Font(f, pixels, style, GraphicsUnit.Pixel);
        }

        public static Image Picture(string name)
        {
            Image i;
            if (!images.TryGetValue(name, out i)) images[name] = i = Image.FromStream(new MemoryStream(Bytes(name)));
            return i;
        }

        public static Icon Icon() { return new Icon(new MemoryStream(Bytes("qdc.ico"))); }

        public static void Text(Graphics g, string text, Font font, Color color, RectangleF box, ContentAlignment at)
        {
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            using (var f = new StringFormat())
            using (var ink = new SolidBrush(color))
            using (var dark = new SolidBrush(Color.FromArgb(200, 0, 0, 0)))
            {
                f.Trimming = StringTrimming.EllipsisWord;
                f.Alignment = at == ContentAlignment.MiddleCenter ? StringAlignment.Center : StringAlignment.Near;
                f.LineAlignment = at == ContentAlignment.TopLeft ? StringAlignment.Near : StringAlignment.Center;
                var low = box;
                low.Offset(1, 1.5f);
                g.DrawString(text, font, dark, low, f);
                g.DrawString(text, font, ink, box, f);
            }
        }

        /// <summary>Stretches a plate without stretching its edges and rivets.</summary>
        public static void Nine(Graphics g, Image im, Rectangle to, int cut, float scale)
        {
            int c = Math.Min((int)(cut * scale / 2), Math.Min(to.Width, to.Height) / 2);
            int[] sx = { 0, cut, im.Width - cut, im.Width }, sy = { 0, cut, im.Height - cut, im.Height };
            int[] dx = { to.X, to.X + c, to.Right - c, to.Right }, dy = { to.Y, to.Y + c, to.Bottom - c, to.Bottom };
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.InterpolationMode = InterpolationMode.HighQualityBilinear;
            for (int y = 0; y < 3; y++)
                for (int x = 0; x < 3; x++)
                    g.DrawImage(im, Rectangle.FromLTRB(dx[x], dy[y], dx[x + 1], dy[y + 1]),
                        sx[x], sy[y], sx[x + 1] - sx[x], sy[y + 1] - sy[y], GraphicsUnit.Pixel);
        }
    }

    /// <summary>An iron plate to press. A real Button, so Tab, Enter and screen readers work.</summary>
    class Plate : Button
    {
        public string Kind = "iron", Small = "";
        public float Zoom = 1, Size1 = 21;
        bool hot, down;

        public Plate()
        {
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true);
            Cursor = Cursors.Hand;
        }

        protected override void OnMouseEnter(EventArgs e) { hot = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { hot = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnMouseDown(MouseEventArgs e) { down = true; Invalidate(); base.OnMouseDown(e); }
        protected override void OnMouseUp(MouseEventArgs e) { down = false; Invalidate(); base.OnMouseUp(e); }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            string look = !Enabled ? "dead" : hot || (Focused && Small == "") ? Kind + "_hot" : Kind;
            Look.Nine(g, Look.Picture(look + ".png"), ClientRectangle, 26, Zoom);
            float push = down ? 2 * Zoom : 0;
            var ink = Enabled ? Color.FromArgb(255, 240, 214) : Look.Dim;
            using (var big = Look.Font(Size1 * Zoom))
            using (var small = Look.Font(16 * Zoom))
                if (Small == "")
                    Look.Text(g, Text, big, ink, new RectangleF(0, push, Width, Height), ContentAlignment.MiddleCenter);
                else
                {
                    float x = 26 * Zoom, w = Width - 2 * x;
                    using (var shade = new SolidBrush(Color.FromArgb(hot ? 90 : 130, 0, 0, 0)))
                        g.FillRectangle(shade, 9 * Zoom, 9 * Zoom, Width - 18 * Zoom, Height - 18 * Zoom);
                    Look.Text(g, Text, big, Enabled ? Look.Gold : Look.Dim, new RectangleF(x, 16 * Zoom + push, w, 38 * Zoom), ContentAlignment.TopLeft);
                    Look.Text(g, Small, small, Enabled ? Look.Bone : Look.Dim, new RectangleF(x, 54 * Zoom + push, w, Height - 62 * Zoom), ContentAlignment.TopLeft);
                }
            if (Focused)
                using (var pen = new Pen(Color.FromArgb(170, Look.Gold), Zoom))
                    g.DrawRectangle(pen, 5 * Zoom, 5 * Zoom, Width - 10 * Zoom, Height - 10 * Zoom);
        }
    }

    class Tick : CheckBox
    {
        public float Zoom = 1;

        public Tick()
        {
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true);
            Cursor = Cursors.Hand;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            ((Stage)FindForm()).Behind(g, this);
            g.SmoothingMode = SmoothingMode.AntiAlias;
            float s = 18 * Zoom, y = (Height - s) / 2;
            using (var fill = new SolidBrush(Look.Pit)) g.FillRectangle(fill, 1, y, s, s);
            using (var pen = new Pen(Focused ? Look.Gold : Look.Dim, Zoom)) g.DrawRectangle(pen, 1, y, s, s);
            if (Checked)
                using (var pen = new Pen(Look.Red, 3 * Zoom))
                    g.DrawLines(pen, new[] { new PointF(1 + s * .2f, y + s * .5f), new PointF(1 + s * .42f, y + s * .76f), new PointF(1 + s * .85f, y + s * .18f) });
            using (var font = Look.Font(17 * Zoom))
                Look.Text(g, Text, font, Look.Bone, new RectangleF(s + 9 * Zoom, 0, Width - s - 9 * Zoom, Height), ContentAlignment.MiddleLeft);
        }
    }

    /// <summary>The life bar of the game: it fills with blood.</summary>
    class BloodBar : Control
    {
        public double Part;

        public BloodBar()
        {
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true);
            AccessibleRole = AccessibleRole.ProgressBar;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            ((Stage)FindForm()).Behind(g, this);
            float u = Width / 320f;
            var hole = new RectangleF(14 * u, 5 * u, 292 * u, 17 * u);
            using (var pit = new SolidBrush(Look.Pit)) g.FillRectangle(pit, hole);
            var full = new RectangleF(hole.X, hole.Y, (float)(hole.Width * Math.Max(0, Math.Min(1, Part))), hole.Height);
            if (full.Width >= 1)
            {
                using (var blood = new TextureBrush(Look.Picture("blood.jpg"), WrapMode.Tile)) g.FillRectangle(blood, full);
                using (var sheen = new LinearGradientBrush(new RectangleF(full.X, full.Y - 1, full.Width, full.Height + 2),
                    Color.FromArgb(50, 255, 150, 120), Color.FromArgb(150, 0, 0, 0), 90f)) g.FillRectangle(sheen, full);
            }
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.DrawImage(Look.Picture("bar.png"), 0, 0, Width, Height);
        }
    }

    class Line
    {
        public string Text;
        public float Size;
        public Color Color;
        public Rectangle Box;
        public ContentAlignment At = ContentAlignment.TopLeft;
    }

    class Stage : Form
    {
        [DllImport("user32.dll")] static extern bool ReleaseCapture();
        [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l);
        [DllImport("uxtheme.dll", CharSet = CharSet.Unicode)] static extern int SetWindowTheme(IntPtr h, string app, string ids);

        const int X = 342, Wide = 544;          // the writing on the panel
        readonly float scale;
        readonly Bitmap back;
        readonly List<Line> lines = new List<Line>();
        readonly List<Control> page = new List<Control>();
        readonly List<KeyValuePair<Image, Rectangle>> pictures = new List<KeyValuePair<Image, Rectangle>>();
        readonly string toolDir = Path.GetDirectoryName(Application.ExecutablePath);

        Round latest;                           // what would be installed: from GitHub or a zip
        string trouble;                         // why there is no latest
        string installed;                       // the QDC folder we know about, or null
        bool looking;
        CancellationTokenSource cancel;
        Action refresh = () => { };             // redraws the page that is up when something was found

        public Stage()
        {
            Text = "QDC Installer";
            Icon = Look.Icon();
            FormBorderStyle = FormBorderStyle.None;
            AutoScaleMode = AutoScaleMode.None;
            StartPosition = FormStartPosition.CenterScreen;
            using (var g = CreateGraphics()) scale = g.DpiX / 96f;
            var room = Screen.PrimaryScreen.WorkingArea;
            scale = Math.Max(.75f, Math.Min(scale, Math.Min(room.Width / 960f, room.Height / 620f)));
            ClientSize = new Size(Z(940), Z(600));
            back = new Bitmap(ClientSize.Width, ClientSize.Height);
            using (var g = Graphics.FromImage(back))
            {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.DrawImage(Look.Picture("back.jpg"), 0, 0, back.Width, back.Height);
            }
            SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer, true);
            installed = Core.FindInstall(toolDir);
            Corner("Close", "X", 890, Close);
            Corner("Minimise", "_", 860, () => WindowState = FormWindowState.Minimized);
            Home();
            Shown += (s, e) => LookForLatest();
        }

        int Z(double v) { return (int)Math.Round(v * scale); }
        Rectangle Z(int x, int y, int w, int h) { return new Rectangle(Z(x), Z(y), Z(w), Z(h)); }

        // ------------------------------------------------------------ the window itself

        void Corner(string name, string sign, int x, Action act)
        {
            var b = new Plate { Text = sign, AccessibleName = name, Zoom = scale, Size1 = 15, Bounds = Z(x, 9, 28, 28), TabStop = false };
            b.Click += (s, e) => act();
            Controls.Add(b);
        }

        public void Behind(Graphics g, Control c)
        {
            g.DrawImage(back, c.ClientRectangle, c.Left, c.Top, c.Width, c.Height, GraphicsUnit.Pixel);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            e.Graphics.DrawImage(back, 0, 0, back.Width, back.Height);
            e.Graphics.InterpolationMode = InterpolationMode.NearestNeighbor;
            foreach (var p in pictures) e.Graphics.DrawImage(p.Key, p.Value);
            foreach (var l in lines)
                using (var font = Look.Font(l.Size * scale)) Look.Text(e.Graphics, l.Text, font, l.Color, l.Box, l.At);
        }

        protected override void OnMouseDown(MouseEventArgs e)
        {
            base.OnMouseDown(e);
            if (e.Button != MouseButtons.Left) return;
            try { ReleaseCapture(); SendMessage(Handle, 0xA1, (IntPtr)2, IntPtr.Zero); }     // drag it anywhere
            catch (DllNotFoundException) { }
        }

        protected override CreateParams CreateParams
        {
            get { var c = base.CreateParams; c.Style |= 0x20000; c.ClassStyle |= 0x20000; return c; }   // taskbar click, shadow
        }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (cancel != null && e.CloseReason == CloseReason.UserClosing)
            {
                cancel.Cancel();        // the page changes when the work has really stopped
                e.Cancel = true;
            }
            base.OnFormClosing(e);
        }

        // ------------------------------------------------------------ building pages

        void Clear()
        {
            SuspendLayout();
            var gone = page.ToList();
            foreach (var c in gone) Controls.Remove(c);
            // Later, because one of them is usually the button being pressed right now.
            if (IsHandleCreated) Later(() => gone.ForEach(c => c.Dispose()));
            page.Clear();
            lines.Clear();
            pictures.Clear();
            refresh = () => { };
            ResumeLayout();
            Invalidate();
        }

        Line Say(string text, float size, Color color, int y, int h, ContentAlignment at = ContentAlignment.TopLeft)
        {
            var l = new Line { Text = text, Size = size, Color = color, Box = Z(X, y, Wide, h), At = at };
            lines.Add(l);
            return l;
        }

        void Change(Line l, string text, Color color)
        {
            if (l.Text == text && l.Color == color) return;
            l.Text = text;
            l.Color = color;
            Invalidate(l.Box);
        }

        void Heading(string text) { Say(text, 32, Look.Gold, 66, 44); }

        T Put<T>(T c, Rectangle at) where T : Control
        {
            c.Bounds = at;
            page.Add(c);
            Controls.Add(c);
            return c;
        }

        Plate Button(string text, int x, int y, int w, Action act, string kind = "iron", int h = 44)
        {
            var b = Put(new Plate { Text = text, Kind = kind, Zoom = scale }, Z(x, y, w, h));
            if (act != null) b.Click += (s, e) => act();
            return b;
        }

        /// <summary>A path to type or to choose. Below it stands what we think of it.</summary>
        TextBox PathField(string title, string value, int y, string ask, out Line verdict)
        {
            Say(title, 18, Look.Bone, y, 24);
            var box = Put(new TextBox
            {
                Text = value ?? "", BackColor = Look.Pit, ForeColor = Look.Bone, BorderStyle = BorderStyle.FixedSingle,
                Font = new Font("Segoe UI", 15 * scale, FontStyle.Regular, GraphicsUnit.Pixel), AccessibleName = title
            }, Z(X, y + 30, 420, 28));
            Button("Browse", X + 432, y + 24, 112, () =>
            {
                using (var d = new FolderBrowserDialog { Description = ask, ShowNewFolderButton = true })
                {
                    if (Directory.Exists(box.Text)) d.SelectedPath = box.Text;
                    if (d.ShowDialog(this) == DialogResult.OK) box.Text = d.SelectedPath;
                }
            }, h: 38);
            verdict = Say("", 16, Look.Dim, y + 62, 40);
            return box;
        }

        Tick Check(string text, int y, bool on)
        {
            return Put(new Tick { Text = text, Checked = on, Zoom = scale }, Z(X, y, Wide, 28));
        }

        // ------------------------------------------------------------ finding the newest round

        void LookForLatest()
        {
            if (looking) return;
            looking = true;
            trouble = null;
            latest = null;
            refresh();
            new Thread(() =>
            {
                Round found = null;
                string wrong = null;
                try { found = Core.LatestRound(CancellationToken.None); }
                catch (InstallError e) { wrong = e.Message; }
                catch (Exception e) { wrong = "GitHub gave an answer I don't understand. " + e.Message; }
                Later(() =>
                {
                    looking = false;
                    if (latest == null) { latest = found; trouble = wrong; }    // a zip was chosen meanwhile
                    refresh();
                });
            }) { IsBackground = true }.Start();
        }

        void Later(Action act)
        {
            try { BeginInvoke(act); }
            catch (InvalidOperationException) { }       // the window has gone
        }

        void ChooseZip()
        {
            using (var d = new OpenFileDialog { Filter = "A round of QDC (*.zip)|*.zip", Title = "Choose the zip of a round" })
            {
                if (d.ShowDialog(this) != DialogResult.OK) return;
                string file = d.FileName;
                Round found = null;
                Work("Reading the zip", p => found = Core.RoundInZip(file, p), () => { latest = found; trouble = null; Home(); });
            }
        }

        // ------------------------------------------------------------ the pages

        void Home()
        {
            Clear();
            Heading("Quake Dungeon Crawler");
            var news = Say("", 17, Look.Dim, 110, 66);
            var fresh = Button("New install", X, 186, Wide, Fresh, "iron", 112);
            fresh.Size1 = 27;
            fresh.Small = "Gets QDC and the FTEQW engine, and copies the game data from your own Quake.";
            var up = Button("Upgrade", X, 310, Wide, Upgrade, "iron", 112);
            up.Size1 = 27;
            Button("Use a zip instead", X, 506, 190, ChooseZip);
            var again = Button("Look again", X + 202, 506, 150, LookForLatest);
            Button("Credits", X + 414, 506, 130, Credits);
            Say("Playing together? Everybody needs the same round.", 16, Look.Dim, 440, 26);
            refresh = () =>
            {
                again.Visible = trouble != null;
                fresh.Enabled = up.Enabled = latest != null;
                if (latest != null)
                    Change(news, latest.ZipFile != null ? latest.Name + ", from " + Path.GetFileName(latest.ZipFile)
                        : "Newest on GitHub: " + latest.Name, Look.Bone);
                else if (trouble != null) Change(news, trouble, Look.Red);
                else Change(news, "Looking for the newest round...", Look.Dim);
                string have = installed == null ? null : Core.InstalledRound(installed);
                up.Small = have == null ? "Brings a QDC you already have to the newest round. Saved games and settings stay."
                    : have + " in " + installed + (latest == null ? "" : latest.Number > Core.NumberIn(have)
                        ? "\r\n" + latest.Name + " is out. Saved games and settings stay." : "\r\nThat is up to date.");
                up.Kind = have != null && latest != null && latest.Number > Core.NumberIn(have) ? "blood" : "iron";
                up.Invalidate();
                fresh.Invalidate();
            };
            refresh();
        }

        void Credits()
        {
            Clear();
            Heading("Credits");
            var box = Notes(Look.Words("credits.txt").TrimEnd() + "\n\n\n"
                + "THE LICENCES IN FULL\n\n\nQDC (MIT)\n\n" + Look.Words("LICENSE").Trim()
                + "\n\n\nLIBREQUAKE TEXTURES (BSD)\n\n" + Look.Words("librequake.txt").Trim()
                + "\n\n\nBARLOW LETTERING (SIL OPEN FONT LICENSE)\n\n" + Look.Words("ofl.txt").Trim(), "Credits and licences", 116, 372);
            box.TabStop = true;
            Button("Back", X, 506, 130, Home).Select();
        }

        TextBox Notes(string text, string name, int y, int h)
        {
            var notes = Put(new TextBox
            {
                Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Vertical, BackColor = Look.Pit, ForeColor = Look.Bone,
                BorderStyle = BorderStyle.FixedSingle, Text = text.Replace("\r", "").Replace("\n", "\r\n"), TabStop = false,
                Font = new Font("Segoe UI", 14 * scale, FontStyle.Regular, GraphicsUnit.Pixel), AccessibleName = name
            }, Z(X, y, Wide, h));
            try { SetWindowTheme(notes.Handle, "DarkMode_Explorer", null); }
            catch (DllNotFoundException) { } catch (EntryPointNotFoundException) { }
            return notes;
        }

        void Fresh()
        {
            Clear();
            Heading("New install");
            Say("This will be " + latest.Name + ".", 17, Look.Dim, 106, 24);
            Line place, data;
            var dir = PathField("Where should QDC go?", @"C:\QDC", 138, "Choose a folder for QDC", out place);
            var id1 = PathField("Where is your Quake? Choose the id1 folder with PAK0.PAK in it.", Core.FindQuake(), 246,
                "Choose the id1 folder of your Quake", out data);
            var link = Check("Put QDC on the desktop", 362, true);
            var go = Button("Install", X + 354, 506, 190, null, "blood");
            Button("Back", X, 506, 130, Home);
            string target = null, quake = null;
            EventHandler judge = (s, e) =>
            {
                target = Target(dir.Text, place);
                quake = Core.FindId1In(id1.Text);
                string own = target == null ? null : Core.FindId1In(Path.Combine(target, "id1"));
                if (quake == null && own != null && id1.Text.Trim() == "") quake = own;
                if (quake == null)
                    Change(data, id1.Text.Trim() == "" ? "Steam: right-click Quake, Manage, Browse local files. The free LibreQuake works too."
                        : "There is no PAK0.PAK in that folder.", id1.Text.Trim() == "" ? Look.Dim : Look.Red);
                else if (Core.Pak(quake, "pak1.pak") == null)
                    Change(data, "Found PAK0.PAK, but no PAK1.PAK. QDC is made for the full Quake, so things may be missing.", Look.Gold);
                else Change(data, "Quake found. Your Quake folder is only read, never changed.", Look.Green);
                go.Enabled = target != null && quake != null;
                go.Invalidate();
            };
            dir.TextChanged += judge;
            id1.TextChanged += judge;
            judge(null, null);
            go.Click += (s, e) => Run(target, quake, true, link.Checked);
        }

        string Target(string text, Line verdict)
        {
            try
            {
                text = text.Trim().Trim('"');
                if (text == "" || !Path.IsPathRooted(text)) { Change(verdict, "Choose a folder, such as C:\\QDC.", Look.Dim); return null; }
                string dir = Path.GetFullPath(text), have = Core.FindQdcIn(dir);
                int has = have == null ? 0 : Core.NumberIn(Core.InstalledRound(have));
                if (has > latest.Number)        // its saved games may not work in an older round
                {
                    Change(verdict, "Round " + has + " is already here, and it is newer than " + latest.Name + ". Choose another folder.", Look.Red);
                    return null;
                }
                if (have != null)
                {
                    Change(verdict, Core.InstalledRound(have) + " is already here. It will be upgraded, and saved games stay.", Look.Gold);
                    return have;
                }
                if (Path.GetPathRoot(dir) == dir || (Directory.Exists(dir) && Directory.EnumerateFileSystemEntries(dir).Any()))
                    dir = Path.Combine(dir, "QDC");
                Change(verdict, "QDC goes in " + dir + ". It needs about 1 GB.", Look.Dim);
                return dir;
            }
            catch (Exception e)
            {
                if (!(e is ArgumentException || e is NotSupportedException || e is IOException || e is UnauthorizedAccessException)) throw;
                Change(verdict, "Windows can't use that folder.", Look.Red);
                return null;
            }
        }

        void Upgrade()
        {
            Clear();
            Heading("Upgrade");
            Line verdict;
            var dir = PathField("Which QDC?", installed, 116, "Choose your QDC folder", out verdict);
            Say(latest.Notes == "" ? "" : "What's new in " + latest.Name, 18, Look.Bone, 222, 24);
            if (latest.Notes != "") Notes(Plain(latest.Notes), "What's new", 252, 172);
            var engine = Check("Get the newest FTEQW engine too", 434, false);
            Say("Saved games, settings, keys and your Quake data are kept.", 16, Look.Green, 468, 24);
            var go = Button("Upgrade", X + 354, 506, 190, null, "blood");
            Button("Back", X, 506, 130, Home);
            string target = null;
            EventHandler judge = (s, e) =>
            {
                target = Core.FindQdcIn(dir.Text);
                int has = target == null ? 0 : Core.NumberIn(Core.InstalledRound(target));
                go.Text = "Upgrade";
                if (target == null)
                    Change(verdict, dir.Text.Trim() == "" ? "Choose the folder with Play QDC.bat in it." : "There is no QDC in that folder. Look for Play QDC.bat.",
                        dir.Text.Trim() == "" ? Look.Dim : Look.Red);
                else if (has > latest.Number && latest.Number > 0)
                {
                    Change(verdict, "This is Round " + has + ", which is newer than " + latest.Name + ". It stays as it is.", Look.Gold);
                    target = null;
                }
                else if (has == latest.Number && has > 0)
                {
                    go.Text = "Repair";
                    Change(verdict, "This is " + latest.Name + " already. Repair puts back files that are missing or changed.", Look.Green);
                }
                else Change(verdict, Core.InstalledRound(target) + " will become " + latest.Name + ".", Look.Bone);
                go.Enabled = target != null;
                go.Invalidate();
            };
            dir.TextChanged += judge;
            judge(null, null);
            go.Click += (s, e) => Run(target, null, engine.Checked, false);
        }

        /// <summary>Release texts are Markdown. A text box shows it better without the marks.</summary>
        static string Plain(string md)
        {
            md = Regex.Replace(md.Replace("\r", ""), @"^#+\s*", "", RegexOptions.Multiline);
            md = Regex.Replace(md, @"^\s*[-*]\s+", "\u2022 ", RegexOptions.Multiline);
            md = Regex.Replace(md, @"\[([^\]]+)\]\([^)]*\)", "$1").Replace("**", "").Replace("`", "");
            return md;
        }

        void Run(string dir, string id1, bool engine, bool link)
        {
            var round = latest;
            Outcome done = null;
            string warning = null;
            Work(id1 == null ? "Upgrading" : "Installing", p =>
            {
                done = Core.Apply(dir, round, p);
                if (id1 != null) Core.CopyId1(id1, dir, p);
                if (engine || Core.FindEngine(dir) == null)
                    try { Core.GetEngine(dir, p); }
                    catch (InstallError e)
                    {
                        if (Core.FindEngine(dir) == null) throw;
                        warning = "The newest engine couldn't be fetched, so the one you had stays.";
                        p.Log(e.Message);
                    }
                Core.Remember(dir);
                if (link)
                    try { Shortcut(dir); }
                    catch (Exception e) { warning = "QDC is ready, but the shortcut couldn't be made. " + e.Message; }
            }, () =>
            {
                installed = dir;
                Finished(dir, done, warning);
            });
        }

        static void Shortcut(string dir)
        {
            var link = (IShellLinkW)new ShellLink();
            link.SetPath(Path.Combine(dir, "Play QDC.bat"));
            link.SetWorkingDirectory(dir);
            link.SetDescription("QDC: Quake Dungeon Crawler");
            string engine = Core.FindEngine(dir);
            if (engine != null) link.SetIconLocation(engine, 0);
            ((IPersistFile)link).Save(Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), "QDC.lnk"), true);
        }

        void Finished(string dir, Outcome done, string warning)
        {
            Clear();
            Heading("The way down is open");
            Say(done.RoundName + " is ready in " + dir + ".", 20, Look.Bone, 116, 52);
            string text = done.Changed + done.Removed == 0 ? "Every file was already right."
                : done.Changed + (done.Changed == 1 ? " file" : " files") + " put in place"
                    + (done.Removed > 0 ? ", " + done.Removed + " old ones cleared away." : ".");
            if (done.Backup != null) text += "\r\n\r\nYour saved game and settings are still there, with a copy in Backups\\" + Path.GetFileName(done.Backup) + ".";
            if (done.KeptEdits) text += "\r\nGame files you had changed yourself were replaced. Your versions are in that folder too.";
            Say(text, 17, Look.Dim, 172, 130);
            Say(warning ?? "Friends who play with you need " + done.RoundName + " too.", 17, warning == null ? Look.Dim : Look.Gold, 306, 48);
            for (int i = 0; i < 4; i++)
                pictures.Add(new KeyValuePair<Image, Rectangle>(Look.Picture("face" + (i + 1) + ".png"), Z(X + i * 112, 372, 104, 104)));
            Button("Play", X + 354, 506, 190, () =>
            {
                Process.Start(new ProcessStartInfo(Path.Combine(dir, "Play QDC.bat")) { WorkingDirectory = dir, UseShellExecute = true });
                Close();
            }, "blood").Focus();
            Button("Open folder", X, 506, 160, () => Process.Start(new ProcessStartInfo(dir) { UseShellExecute = true }));
        }

        // ------------------------------------------------------------ doing the work

        void Work(string heading, Action<Progress> work, Action then)
        {
            Clear();
            Heading(heading);
            var status = Say("", 18, Look.Bone, 132, 26);
            var bar = Put(new BloodBar(), Z(X, 166, 544, 48));
            var percent = Say("", 24, Look.Gold, 222, 34, ContentAlignment.MiddleCenter);
            var log = Say("", 15, Look.Dim, 276, 200);
            cancel = new CancellationTokenSource();
            Plate stop = null;
            stop = Button("Cancel", X, 506, 130, () => { stop.Enabled = false; cancel.Cancel(); });
            // The work reports far more often than anybody can see, so a clock picks it up.
            object gate = new object();
            string now = "", written = "";
            double part = 0;
            var p = new Progress
            {
                Cancel = cancel.Token,
                Report = (t, d) => { lock (gate) { now = t; part = d; } },
                Log = t => { lock (gate) written += t + "\r\n"; }
            };
            var clock = new System.Windows.Forms.Timer { Interval = 80 };
            clock.Tick += (s, e) =>
            {
                lock (gate)
                {
                    Change(status, cancel != null && cancel.IsCancellationRequested ? "Stopping..." : now, Look.Bone);
                    Change(percent, Math.Floor(part * 100) + "%", Look.Gold);
                    Change(log, written, Look.Dim);
                    if (Math.Abs(bar.Part - part) > .0005) { bar.Part = part; bar.Invalidate(); }
                }
            };
            clock.Start();
            new Thread(() =>
            {
                Exception wrong = null;
                try { work(p); }
                catch (Exception e) { wrong = e; }
                Later(() =>
                {
                    clock.Dispose();
                    cancel.Dispose();
                    cancel = null;
                    if (wrong == null) then();
                    else if (wrong is OperationCanceledException) Home();
                    else Failed(wrong);
                });
            }) { IsBackground = true }.Start();
        }

#if TEST
        /// <summary>Goes through a real install by itself and takes a picture of every page.</summary>
        public void Tour(string pictures, string to, string quake)
        {
            int step = 0;
            var clock = new System.Windows.Forms.Timer { Interval = 1500 };
            Action<string> snap = name =>
            {
                using (var b = new Bitmap(Width, Height))
                {
                    DrawToBitmap(b, new Rectangle(0, 0, Width, Height));
                    b.Save(Path.Combine(pictures, name + ".png"));
                }
            };
            Action<string> press = text => page.OfType<Plate>().First(b => b.Text == text).PerformClick();
            clock.Tick += (s, e) =>
            {
                if (step == 0 && latest == null && trouble == null) return;
                if (step == 5 && lines[0].Text == "Installing") return;
                switch (step++)
                {
                    case 0: snap("1-home"); press("Credits"); break;
                    case 1: snap("2-credits"); press("Back"); break;
                    case 2:
                        press("New install");
                        var boxes = page.OfType<TextBox>().ToList();
                        boxes[0].Text = to;
                        boxes[1].Text = quake;
                        break;
                    case 3: snap("3-install"); press("Install"); break;
                    case 4: snap("4-working"); break;
                    case 5: snap("5-done"); break;
                    default: clock.Stop(); Close(); break;
                }
            };
            clock.Start();
        }
#endif

        void Failed(Exception e)
        {
            Clear();
            Heading("You have been slain");
            Say(e is InstallError ? e.Message : "Something went wrong that I didn't expect.\r\n" + e.GetType().Name + ": " + e.Message,
                19, Look.Bone, 122, 200);
            Say("Saved games and settings are safe. You can try again as often as you like.", 17, Look.Green, 340, 50);
            Button("Back", X, 506, 130, Home);
        }
    }
}
