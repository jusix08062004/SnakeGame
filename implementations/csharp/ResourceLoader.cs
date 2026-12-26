using System.Reflection;

namespace SnakeGame_C_Sharp;

internal static class ResourceLoader
{
    public static byte[] GetResourceBytes(string filename)
    {
        string resourceName = $"SnakeGame_C_Sharp.Resources.{filename}";
        using Stream stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(resourceName)
            ?? throw new FileNotFoundException($"Embedded resource '{resourceName}' was not found.");

        byte[] buffer = new byte[stream.Length];
        stream.ReadExactly(buffer);
        return buffer;
    }
}
