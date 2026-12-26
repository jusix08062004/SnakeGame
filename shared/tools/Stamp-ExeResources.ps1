param(
    [Parameter(Mandatory)][string]$ExePath,
    [Parameter(Mandatory)][string]$ResPath
)

$code = @"
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

public static class PeResStamper {
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern IntPtr BeginUpdateResourceW(string pFileName, [MarshalAs(UnmanagedType.Bool)] bool bDeleteExistingResources);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    static extern bool UpdateResourceW(IntPtr hUpdate, IntPtr lpType, IntPtr lpName, ushort wLanguage, byte[] lpData, uint cb);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    static extern bool EndUpdateResourceW(IntPtr hUpdate, [MarshalAs(UnmanagedType.Bool)] bool fDiscard);

    static bool ReadIdOrName(BinaryReader br, out ushort ordinal, out string strName) {
        ushort first = br.ReadUInt16();
        if (first == 0xFFFF) {
            ordinal = br.ReadUInt16();
            strName = null;
            return true;
        }
        var bytes = new MemoryStream();
        while (first != 0) {
            bytes.WriteByte((byte)(first & 0xFF));
            bytes.WriteByte((byte)(first >> 8));
            first = br.ReadUInt16();
        }
        ordinal = 0;
        strName = Encoding.Unicode.GetString(bytes.ToArray());
        return false;
    }

    static void Align4(Stream s) {
        long mod = s.Position & 3L;
        if (mod != 0) s.Position += (4L - mod);
    }

    public static void Stamp(string exePath, string resPath) {
        byte[] raw = File.ReadAllBytes(resPath);
        IntPtr h = BeginUpdateResourceW(exePath, false);
        if (h == IntPtr.Zero) throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());

        bool commit = false;
        try {
            using (var ms = new MemoryStream(raw))
            using (var br = new BinaryReader(ms)) {
                while (ms.Position + 8 <= ms.Length) {
                    uint dataSize = br.ReadUInt32();
                    uint headerSize = br.ReadUInt32();
                    long recordStart = ms.Position - 8;

                    ushort typeOrd, nameOrd;
                    string typeStr, nameStr;
                    bool typeIsOrd = ReadIdOrName(br, out typeOrd, out typeStr);
                    bool nameIsOrd = ReadIdOrName(br, out nameOrd, out nameStr);
                    Align4(ms);

                    br.ReadUInt32(); // DataVersion
                    br.ReadUInt16(); // MemoryFlags
                    ushort langId = br.ReadUInt16();
                    br.ReadUInt32(); // Version
                    br.ReadUInt32(); // Characteristics

                    ms.Position = recordStart + headerSize;
                    byte[] data = br.ReadBytes((int)dataSize);
                    Align4(ms);

                    if (dataSize == 0) continue;

                    IntPtr lpType = typeIsOrd ? (IntPtr)typeOrd : Marshal.StringToHGlobalUni(typeStr);
                    IntPtr lpName = nameIsOrd ? (IntPtr)nameOrd : Marshal.StringToHGlobalUni(nameStr);
                    try {
                        if (!UpdateResourceW(h, lpType, lpName, langId, data, dataSize)) {
                            throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
                        }
                    } finally {
                        if (!typeIsOrd) Marshal.FreeHGlobal(lpType);
                        if (!nameIsOrd) Marshal.FreeHGlobal(lpName);
                    }
                }
            }
            commit = true;
        } finally {
            if (!EndUpdateResourceW(h, !commit) && commit) {
                throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
            }
        }
    }
}
"@
Add-Type -TypeDefinition $code
[PeResStamper]::Stamp((Resolve-Path $ExePath).Path, (Resolve-Path $ResPath).Path)
