using System;
using System.Diagnostics;

namespace BrowserThemeBuilder
{
  public class RgbColor
  {
    public byte R;
    public byte G;
    public byte B;

    public RgbColor(byte r, byte g, byte b)
    {
      R = r;
      G = g;
      B = b;
    }

    public static RgbColor FromChannels(byte[] channels)
    {
      if (channels.Length != 3)
        throw new ArgumentException("expected exactly 3 channels", "channels");

      return new RgbColor(channels[0], channels[1], channels[2]);
    }

    public override string ToString()
    {
      return string.Format("rgba({0:D}, {1:D}, {2:D}, 1)", R, G, B);
    }

    // From 0-255 sRGB channel to 0-1 linear RGB channel
    private static double LinearizeRgbChannel(byte channel)
    {
      double c = channel / 255.0d;
      return (c <= 0.04045d)
        ? c / 12.92d
        : Math.Pow((c + 0.055d) / 1.055d, 2.4d);
    }

    // From 0-1 linear RGB channel to 0-255 sRGB channel
    private static byte DelinearizeRgbChannel(double c)
    {
      c = (c <= 0.0031308d)
        ? c * 12.92d
        : c = Math.Pow(c, 1.0d / 2.4d) * 1.055d - 0.055d;
      return (byte)(c * 255);
    }

    // Computes WCAG relative luminance; returns double 0-1
    public double GetLuminance()
    {
      return 0.2126d * LinearizeRgbChannel(R) +
        0.7152d * LinearizeRgbChannel(G) +
        0.0722d * LinearizeRgbChannel(B);
    }


    // Converts 0-1 WCAG relative luminance to 0-100 CIELAB L* coordinate
    public static double LuminanceToLightness(double Y)
    {
      double L = (Y > 0.008856d)
        ? Math.Pow(Y, 1.0d / 3.0d)
        : 7.787037d * Y + 0.137931d;
      return 116.0d * L - 16.0d;
    }

    // Converts 0-100 CIELAB L* coordinate to 0-1 WCAG relative luminance
    public static double LightnessToLuminance(double L)
    {
      L = (L + 16.0d) / 116.0d;
      return (L > 0.206896d)
        ? Math.Pow(L, 3.0d)
        : 0.128419d * (L - 0.137931d);
    }

    public bool IsLight()
    {
      return LuminanceToLightness(GetLuminance()) > 50d;
    }

    public RgbColor ScaleLuminance(double scale)
    {
      byte[] channels = { R, G, B };
      for (int i = 0; i < channels.Length; i++)
      {
        double l = LinearizeRgbChannel(channels[i]);
        l = Math.Min(1.0, Math.Max(0.0, l * scale));
        channels[i] = DelinearizeRgbChannel(l);
      }
      return FromChannels(channels);
    }
  }

  public class ColorPalette
  {
    public RgbColor Primary;
    public RgbColor FrameBackground;
    public RgbColor ToolbarBackground;


    // Target lightnesses for default values; out of 100. NOTE: Can be modified to taste.

    private const double DARK_FRAME_BACKGROUND_LIGHTNESS = 3;
    private const double DARK_TOOLBAR_BACKGROUND_LIGHTNESS = 15;
    private const double LIGHT_FRAME_BACKGROUND_LIGHTNESS = 99;
    private const double LIGHT_TOOLBAR_BACKGROUND_LIGHTNESS = 90;

    private RgbColor ResolveColor(double targetLightness, Action<string> writeDebug = null)
    {
      double primaryLum = Primary.GetLuminance();
      double targetLum = RgbColor.LightnessToLuminance(targetLightness);

      double scale = targetLum / primaryLum;
      if (writeDebug != null)
      {
        writeDebug.Invoke(string.Concat("  target lightness: ", targetLightness));
        writeDebug.Invoke(string.Concat("  target luminance: ", targetLum));
        writeDebug.Invoke(string.Format("  target scale {0} on primaryLum={1}", scale, primaryLum));
      }
      return Primary.ScaleLuminance(scale);
    }

    public ColorPalette(
      RgbColor primary,
      RgbColor frameBackground = null,
      RgbColor toolbarBackground = null,
      Action<string> writeDebug = null
    )
    {
      Primary = primary;
      bool primaryIsLight = Primary.IsLight();
      if (writeDebug != null) writeDebug.Invoke(string.Concat("primary is light: ", primaryIsLight));

      if (frameBackground == null)
      {
        frameBackground = ResolveColor(
          primaryIsLight ? DARK_FRAME_BACKGROUND_LIGHTNESS : LIGHT_FRAME_BACKGROUND_LIGHTNESS,
          writeDebug
        );
        Console.WriteLine(string.Concat("Resolved frame background:   ", frameBackground));
      }

      if (toolbarBackground == null)
      {
        toolbarBackground = ResolveColor(
          primaryIsLight ? DARK_TOOLBAR_BACKGROUND_LIGHTNESS : LIGHT_TOOLBAR_BACKGROUND_LIGHTNESS,
          writeDebug
        );
        Console.WriteLine(string.Concat("Resolved toolbar background: ", toolbarBackground));
      }

      FrameBackground = frameBackground;
      ToolbarBackground = toolbarBackground;
    }
  }
}
