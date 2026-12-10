using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Runtime.InteropServices;

// Deterministic pixel processing for the approved 1254px mascot source.
// 2026-11-25 (M2): the illustration itself is not redrawn. Only the blue
// background is removed and the blue mortarboard is recoloured to caramel
// walnut, so the original mascot sits on the warm ivory + amber UI theme.
// Must stay C# 5 compatible so Windows PowerShell 5.1 can compile it too.
public static class BrandIcon
{
    private const int SourceSize = 1254;
    private const double CenterX = 646.5;
    private const double CenterY = 634.5;
    // Soft warm contact shadow, in source pixels; ShadowReach bounds every offset.
    private static readonly int[] ShadowX = { -9, 0, 9, -13, 13, -8, 8, 0 };
    private static readonly int[] ShadowY = { 6, 9, 6, 15, 15, 23, 23, 17 };
    private const double ShadowReach = 25.0;

    private static double Clamp(double v, double lo, double hi) { return v < lo ? lo : (v > hi ? hi : v); }
    private static double Mix(double a, double b, double t) { return a + (b - a) * t; }
    private static double SmoothStep(double e0, double e1, double x)
    {
        double t = Clamp((x - e0) / (e1 - e0), 0.0, 1.0);
        return t * t * (3.0 - 2.0 * t);
    }
    private static double Channel(int hex, int shift) { return ((hex >> shift) & 255) / 255.0; }
    private static void Lerp(int a, int b, double t, out double r, out double g, out double bl)
    {
        r = Mix(Channel(a, 16), Channel(b, 16), t);
        g = Mix(Channel(a, 8), Channel(b, 8), t);
        bl = Mix(Channel(a, 0), Channel(b, 0), t);
    }
    private static byte ToByte(double v) { return (byte)Math.Round(Clamp(v, 0.0, 1.0) * 255.0); }

    // Warm ivory paper (#FFFDFA -> #FBF1E3 -> #F1DEC2) with a soft amber aura behind the mascot.
    public static Bitmap Background(int size)
    {
        var result = new Bitmap(size, size, PixelFormat.Format24bppRgb);
        var data = result.LockBits(new Rectangle(0, 0, size, size), ImageLockMode.WriteOnly, PixelFormat.Format24bppRgb);
        byte[] buffer = new byte[data.Stride * size];
        for (int y = 0; y < size; y++)
        {
            double v = (y + 0.5) / size;
            for (int x = 0; x < size; x++)
            {
                double u = (x + 0.5) / size;
                double diag = Clamp((u * 0.62 + v * 0.78) / 1.40, 0.0, 1.0);
                double r, g, b;
                if (diag < 0.55) Lerp(0xFFFDFA, 0xFBF1E3, diag / 0.55, out r, out g, out b);
                else Lerp(0xFBF1E3, 0xF1DEC2, (diag - 0.55) / 0.45, out r, out g, out b);
                double glow = Math.Exp(-((u - 0.38) * (u - 0.38) + (v - 0.34) * (v - 0.34)) * 3.0) * 0.30;
                r = Mix(r, 1.0, glow); g = Mix(g, 0.996, glow); b = Mix(b, 0.988, glow);
                double aura = Math.Exp(-((u - 0.50) * (u - 0.50) + (v - 0.52) * (v - 0.52)) * 7.5) * 0.22;
                r = Mix(r, Channel(0xE8A948, 16), aura);
                g = Mix(g, Channel(0xE8A948, 8), aura);
                b = Mix(b, Channel(0xE8A948, 0), aura);
                int i = y * data.Stride + x * 3;
                buffer[i] = ToByte(b);
                buffer[i + 1] = ToByte(g);
                buffer[i + 2] = ToByte(r);
            }
        }
        Marshal.Copy(buffer, 0, data.Scan0, buffer.Length);
        result.UnlockBits(data);
        return result;
    }

    private static GraphicsPath CapPath()
    {
        // Mortarboard outline in the approved source; its blue shares hues with the background.
        var cap = new GraphicsPath();
        cap.AddBezier(230, 431, 229, 420, 235, 414, 248, 407);
        cap.AddLine(248, 407, 571, 211);
        cap.AddBezier(571, 211, 582, 204, 590, 202, 603, 205);
        cap.AddLine(603, 205, 860, 249);
        cap.AddBezier(860, 249, 883, 252, 886, 273, 869, 292);
        cap.AddLine(869, 292, 787, 371);
        cap.AddLine(787, 371, 812, 418);
        cap.AddLine(812, 418, 409, 551);
        cap.AddLine(409, 551, 401, 482);
        cap.AddLine(401, 482, 247, 459);
        cap.AddBezier(247, 459, 234, 458, 230, 449, 230, 431);
        cap.CloseFigure();
        return cap;
    }

    private static byte[] ReadPixels(Bitmap bitmap, out int stride)
    {
        var data = bitmap.LockBits(new Rectangle(0, 0, bitmap.Width, bitmap.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        stride = data.Stride;
        byte[] buffer = new byte[data.Stride * bitmap.Height];
        Marshal.Copy(data.Scan0, buffer, 0, buffer.Length);
        bitmap.UnlockBits(data);
        return buffer;
    }

    public static Bitmap Extract(Bitmap source)
    {
        if (source.Width != SourceSize || source.Height != SourceSize)
            throw new InvalidDataException("The source-specific matte requires the approved 1254 x 1254 image.");
        int stride;
        byte[] src;
        using (var copy = source.Clone(new Rectangle(0, 0, SourceSize, SourceSize), PixelFormat.Format32bppArgb))
            src = ReadPixels(copy, out stride);
        byte[] mask;
        using (var capMask = new Bitmap(SourceSize, SourceSize, PixelFormat.Format32bppArgb))
        {
            using (var g = Graphics.FromImage(capMask))
            using (var cap = CapPath())
            using (var edge = new Pen(Color.White, 5))
            {
                g.Clear(Color.Black);
                g.SmoothingMode = SmoothingMode.AntiAlias;
                g.FillPath(Brushes.White, cap);
                g.DrawPath(edge, cap);
            }
            int maskStride;
            mask = ReadPixels(capMask, out maskStride);
        }

        byte[] dst = new byte[src.Length];
        for (int y = 200; y < 1070; y++)
        for (int x = 200; x < 1095; x++)
        {
            int i = y * stride + x * 4;
            int cb = src[i], cg = src[i + 1], cr = src[i + 2];
            double capMask = mask[i + 2] / 255.0;
            bool background = cb - cr > 82 && cg - cr > 20;
            if (background && capMask < 0.02) continue;

            double r = cr / 255.0, g = cg / 255.0, b = cb / 255.0, alpha = 1.0;
            if (capMask > 0.02 && cb - cr > 22)
            {
                // Blue cap -> caramel walnut with honey highlights, keeping the original shading.
                double lum = Clamp(0.16 * r + 0.44 * g + 0.40 * b, 0.0, 1.0);
                double tr, tg, tb;
                if (lum < 0.38) Lerp(0x3D2412, 0x73441D, Clamp((lum - 0.14) / 0.24, 0.0, 1.0), out tr, out tg, out tb);
                else if (lum < 0.58) Lerp(0x73441D, 0xC97A1A, (lum - 0.38) / 0.20, out tr, out tg, out tb);
                else Lerp(0xC97A1A, 0xFAD689, Clamp((lum - 0.58) / 0.32, 0.0, 1.0), out tr, out tg, out tb);
                double blend = SmoothStep(22.0, 58.0, cb - cr) * capMask;
                r = Mix(r, tr, blend); g = Mix(g, tg, blend); b = Mix(b, tb, blend);
                if (background) alpha = capMask;
            }
            else if (cb - cr > 6)
            {
                // Antialiased blue fringe and cool bounce light on the white body -> warm cream.
                if (cb - cr > 44) alpha = Clamp(1.0 - (cb - cr - 44.0) / 40.0, 0.0, 1.0);
                double lumW = Clamp(0.30 * r + 0.45 * g + 0.25 * b, 0.0, 1.0);
                double warm = Clamp((cb - cr) / 48.0, 0.0, 1.0);
                double wr, wg, wb;
                Lerp(0xEBD6BA, 0xFFFDF9, Clamp((lumW - 0.72) / 0.25, 0.0, 1.0), out wr, out wg, out wb);
                r = Mix(r, wr, warm); g = Mix(g, wg, warm); b = Mix(b, wb, warm);
            }
            else if (cr > 185 && cg > 130 && cb < 135)
            {
                // Lemon yellow props -> slightly richer amber gold.
                g *= 0.95;
                b *= 0.84;
            }
            dst[i] = ToByte(b);
            dst[i + 1] = ToByte(g);
            dst[i + 2] = ToByte(r);
            dst[i + 3] = ToByte(alpha);
        }

        var result = new Bitmap(SourceSize, SourceSize, PixelFormat.Format32bppArgb);
        var data = result.LockBits(new Rectangle(0, 0, SourceSize, SourceSize), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
        Marshal.Copy(dst, 0, data.Scan0, dst.Length);
        result.UnlockBits(data);
        return result;
    }

    private static double MascotRadius(Bitmap mascot)
    {
        int stride;
        byte[] pixels = ReadPixels(mascot, out stride);
        double radius = 0;
        for (int y = 200; y < 1070; y++)
        for (int x = 200; x < 1095; x++)
            if (pixels[y * stride + x * 4 + 3] > 0)
                radius = Math.Max(radius, Math.Sqrt((x - CenterX) * (x - CenterX) + (y - CenterY) * (y - CenterY)));
        return radius;
    }

    public static Bitmap Compose(Bitmap mascot, int size, double safeRadius, bool transparent)
    {
        var result = transparent ? new Bitmap(size, size, PixelFormat.Format32bppArgb) : Background(size);
        // The radial bound includes the shadow, so circular masks never clip either.
        double scale = size * safeRadius / (MascotRadius(mascot) + ShadowReach);
        float left = (float)(size / 2.0 - CenterX * scale);
        float top = (float)(size / 2.0 - CenterY * scale);
        float side = (float)(SourceSize * scale);
        using (var g = Graphics.FromImage(result))
        using (var shadow = new ImageAttributes())
        {
            Quality(g);
            var matrix = new ColorMatrix();
            matrix.Matrix00 = 0; matrix.Matrix11 = 0; matrix.Matrix22 = 0;
            matrix.Matrix33 = 0.032f;
            matrix.Matrix40 = 0.62f; matrix.Matrix41 = 0.38f; matrix.Matrix42 = 0.12f;
            shadow.SetColorMatrix(matrix);
            var sourceRect = new RectangleF(0, 0, SourceSize, SourceSize);
            for (int k = 0; k < ShadowX.Length; k++)
            {
                float dx = (float)(left + ShadowX[k] * scale), dy = (float)(top + ShadowY[k] * scale);
                g.DrawImage(mascot, new[] { new PointF(dx, dy), new PointF(dx + side, dy), new PointF(dx, dy + side) },
                    sourceRect, GraphicsUnit.Pixel, shadow);
            }
            g.DrawImage(mascot, new RectangleF(left, top, side, side));
        }
        return result;
    }

    public static Bitmap Resize(Bitmap source, int size, bool rounded)
    {
        var result = new Bitmap(size, size, rounded ? PixelFormat.Format32bppArgb : PixelFormat.Format24bppRgb);
        using (var g = Graphics.FromImage(result))
        {
            Quality(g);
            using (var attributes = new ImageAttributes())
            {
                attributes.SetWrapMode(WrapMode.TileFlipXY);
                g.DrawImage(source, new Rectangle(0, 0, size, size), 0, 0,
                    source.Width, source.Height, GraphicsUnit.Pixel, attributes);
            }
        }
        if (rounded)
        for (int y = 0; y < size; y++)
        for (int x = 0; x < size; x++)
        {
            double r = size * 0.22;
            double dx = Math.Max(0, Math.Max(r - x - 0.5, x + 0.5 - (size - r)));
            double dy = Math.Max(0, Math.Max(r - y - 0.5, y + 0.5 - (size - r)));
            double alpha = Math.Max(0, Math.Min(1, r + 0.5 - Math.Sqrt(dx * dx + dy * dy)));
            var c = result.GetPixel(x, y);
            result.SetPixel(x, y, Color.FromArgb((int)(c.A * alpha), c.R, c.G, c.B));
        }
        return result;
    }

    public static void Save(Bitmap image, string path)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(path));
        image.Save(path, ImageFormat.Png);
    }

    public static void Preview(string project)
    {
        using (var sheet = new Bitmap(1260, 700))
        using (var g = Graphics.FromImage(sheet))
        using (var title = new Font("Segoe UI", 18))
        using (var label = new Font("Segoe UI", 12))
        using (var ink = new SolidBrush(Color.FromArgb(48, 44, 40)))
        {
            g.Clear(Color.FromArgb(251, 250, 248));
            Quality(g);
            g.DrawString("FingertipPiePro | generated icon resources", title, ink, 30, 16);
            using (var bg = new Bitmap(Path.Combine(project, "android/app/src/main/res/drawable-xxxhdpi/ic_launcher_background.png")))
            using (var fg = new Bitmap(Path.Combine(project, "android/app/src/main/res/drawable-xxxhdpi/ic_launcher_foreground.png")))
            {
                for (int i = 0; i < 2; i++)
                {
                    g.DrawString(i == 0 ? "Android / circle" : "Android / rounded", label, ink, 30 + i * 245, 60);
                    using (var mask = i == 0 ? new GraphicsPath() : RoundRect(new RectangleF(30 + i * 245, 92, 210, 210), 50))
                    {
                        if (i == 0) mask.AddEllipse(30, 92, 210, 210);
                        g.SetClip(mask);
                        var destination = new Rectangle(30 + i * 245, 92, 210, 210);
                        g.DrawImage(bg, destination, 72, 72, 288, 288, GraphicsUnit.Pixel);
                        g.DrawImage(fg, destination, 72, 72, 288, 288, GraphicsUnit.Pixel);
                        g.ResetClip();
                    }
                }
            }
            string[] paths = { "ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png", "web/icons/Icon-maskable-512.png", "web/icons/Icon-512.png" };
            string[] labels = { "iOS / system mask", "Web / maskable circle", "Web / full square" };
            for (int i = 0; i < paths.Length; i++)
            using (var bitmap = new Bitmap(Path.Combine(project, paths[i])))
            {
                int x = 520 + i * 245;
                g.DrawString(labels[i], label, ink, x, 60);
                using (var mask = i == 1 ? new GraphicsPath() : RoundRect(new RectangleF(x, 92, 210, 210), i == 0 ? 47 : 0.1f))
                {
                    if (i == 1) mask.AddEllipse(x, 92, 210, 210);
                    g.SetClip(mask);
                    g.DrawImage(bitmap, x, 92, 210, 210);
                    g.ResetClip();
                }
            }
            g.DrawString("Windows ICO / actual pixel sizes", title, ink, 30, 340);
            byte[] ico = File.ReadAllBytes(Path.Combine(project, "windows/runner/resources/app_icon.ico"));
            int position = 30;
            for (int i = 0; i < 7; i++)
            {
                int start = 6 + i * 16;
                int length = BitConverter.ToInt32(ico, start + 8), offset = BitConverter.ToInt32(ico, start + 12);
                using (var stream = new MemoryStream(ico, offset, length))
                using (var bitmap = new Bitmap(stream))
                {
                    g.DrawImageUnscaled(bitmap, position, 650 - bitmap.Height);
                    g.DrawString(bitmap.Width + "px", label, ink, position, 660);
                    position += bitmap.Width + 35;
                }
            }
            Save(sheet, Path.Combine(project, "docs/brand/icon-preview.png"));
        }
    }

    public static void Quality(Graphics g)
    {
        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        g.PixelOffsetMode = PixelOffsetMode.HighQuality;
        g.SmoothingMode = SmoothingMode.AntiAlias;
    }

    private static GraphicsPath RoundRect(RectangleF r, float radius)
    {
        var p = new GraphicsPath();
        float d = radius * 2;
        p.AddArc(r.Left, r.Top, d, d, 180, 90);
        p.AddArc(r.Right - d, r.Top, d, d, 270, 90);
        p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
        p.AddArc(r.Left, r.Bottom - d, d, d, 90, 90);
        p.CloseFigure();
        return p;
    }
}
