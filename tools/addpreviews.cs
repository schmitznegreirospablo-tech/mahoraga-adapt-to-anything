using System; using System.IO; using System.Runtime.InteropServices; using System.Threading;
// Adds pictures to a Workshop item's page (noita_dev only uploads the cover). Steam must be running.
// Run in the game folder, next to steam_api.dll: addpreviews.exe <item id> <change note> <picture>...   (each under 1 MB)
// Build: csc /platform:x86 /out:addpreviews.exe addpreviews.cs
class AddPreviews {
    const string D = "steam_api.dll"; const CallingConvention C = CallingConvention.Cdecl;
    [DllImport(D, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_Init();
    [DllImport(D, CallingConvention = C)] static extern void SteamAPI_Shutdown();
    [DllImport(D, CallingConvention = C)] static extern int SteamAPI_GetHSteamUser();
    [DllImport(D, CallingConvention = C)] static extern int SteamAPI_GetHSteamPipe();
    [DllImport(D, CallingConvention = C)] static extern IntPtr SteamInternal_CreateInterface(string v);
    [DllImport(D, CallingConvention = C)] static extern IntPtr SteamAPI_ISteamClient_GetISteamUGC(IntPtr c, int user, int pipe, string v);
    [DllImport(D, CallingConvention = C)] static extern IntPtr SteamAPI_ISteamClient_GetISteamUtils(IntPtr c, int pipe, string v);
    [DllImport(D, CallingConvention = C)] static extern ulong SteamAPI_ISteamUGC_StartItemUpdate(IntPtr u, uint app, ulong item);
    [DllImport(D, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_ISteamUGC_AddItemPreviewFile(IntPtr u, ulong h, string file, int type);
    [DllImport(D, CallingConvention = C)] static extern ulong SteamAPI_ISteamUGC_SubmitItemUpdate(IntPtr u, ulong h, string note);
    [DllImport(D, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_ISteamUtils_IsAPICallCompleted(IntPtr u, ulong call, [MarshalAs(UnmanagedType.I1)] out bool failed);
    [DllImport(D, CallingConvention = C)] [return: MarshalAs(UnmanagedType.I1)] static extern bool SteamAPI_ISteamUtils_GetAPICallResult(IntPtr u, ulong call, byte[] data, int size, int id, [MarshalAs(UnmanagedType.I1)] out bool failed);

    static int Main(string[] a) {
        // PowerShell drops an empty note, which would turn the first picture into the note
        if (a.Length < 3 || a[1].Trim() == "" || File.Exists(a[1])) { Console.WriteLine("usage: addpreviews.exe <item id> <change note> <picture>..."); return 1; }
        for (int i = 2; i < a.Length; i++)
            if (!File.Exists(a[i]) || new FileInfo(a[i]).Length >= 1024 * 1024) { Console.WriteLine("missing or 1 MB or more: " + a[i]); return 1; }
        if (!SteamAPI_Init()) { Console.WriteLine("Steam is not ready"); return 1; }
        try {
            int pipe = SteamAPI_GetHSteamPipe();
            IntPtr client = SteamInternal_CreateInterface("SteamClient019");
            IntPtr ugc = SteamAPI_ISteamClient_GetISteamUGC(client, SteamAPI_GetHSteamUser(), pipe, "STEAMUGC_INTERFACE_VERSION013");
            IntPtr utils = SteamAPI_ISteamClient_GetISteamUtils(client, pipe, "SteamUtils009");
            if (ugc == IntPtr.Zero || utils == IntPtr.Zero) { Console.WriteLine("no Workshop interface"); return 1; }
            ulong h = SteamAPI_ISteamUGC_StartItemUpdate(ugc, 881100, ulong.Parse(a[0]));
            for (int i = 2; i < a.Length; i++)
                if (!SteamAPI_ISteamUGC_AddItemPreviewFile(ugc, h, Path.GetFullPath(a[i]), 0)) { Console.WriteLine("refused: " + a[i]); return 1; }
            ulong call = SteamAPI_ISteamUGC_SubmitItemUpdate(ugc, h, a[1]);
            bool failed; int waited = 0;
            while (!SteamAPI_ISteamUtils_IsAPICallCompleted(utils, call, out failed)) { Thread.Sleep(200); if (++waited > 450) { Console.WriteLine("timed out"); return 1; } }
            var r = new byte[16];   // SubmitItemUpdateResult_t: its first field is the EResult, 1 = OK
            bool got = SteamAPI_ISteamUtils_GetAPICallResult(utils, call, r, r.Length, 3404, out failed);
            int result = BitConverter.ToInt32(r, 0);
            Console.WriteLine("got " + got + ", failed " + failed + ", result " + result);
            return got && !failed && result == 1 ? 0 : 1;
        } finally { SteamAPI_Shutdown(); }
    }
}
