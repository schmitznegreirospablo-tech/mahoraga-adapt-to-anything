using System;
using System.IO;
using System.Runtime.InteropServices;

// Runs every tests/*_test.lua with the game's own lua51.dll (LuaJIT, 32-bit), each in a fresh state.
// Usage: luatest.exe "<game folder>" <tests folder>   (run from the repo root; exit code = failures)
class LuaTest {
    [DllImport("lua51.dll", CallingConvention = CallingConvention.Cdecl)] static extern IntPtr luaL_newstate();
    [DllImport("lua51.dll", CallingConvention = CallingConvention.Cdecl)] static extern void luaL_openlibs(IntPtr L);
    [DllImport("lua51.dll", CallingConvention = CallingConvention.Cdecl)] static extern int luaL_loadfile(IntPtr L, string file);
    [DllImport("lua51.dll", CallingConvention = CallingConvention.Cdecl)] static extern int lua_pcall(IntPtr L, int nargs, int nresults, int errfunc);
    [DllImport("lua51.dll", CallingConvention = CallingConvention.Cdecl)] static extern IntPtr lua_tolstring(IntPtr L, int idx, IntPtr len);
    [DllImport("lua51.dll", CallingConvention = CallingConvention.Cdecl)] static extern void lua_close(IntPtr L);
    [DllImport("kernel32.dll")] static extern bool SetDllDirectory(string path);

    static int Main(string[] args) {
        SetDllDirectory(args[0]);
        int bad = 0;
        string[] files = Directory.GetFiles(args[1], "*_test.lua");
        Array.Sort(files);
        foreach (var f in files) {
            string name = f.Replace('\\', '/');
            IntPtr L = luaL_newstate();
            luaL_openlibs(L);
            if (luaL_loadfile(L, name) != 0 || lua_pcall(L, 0, 0, 0) != 0) {
                bad++;
                Console.WriteLine("FAIL " + name + ": " + Marshal.PtrToStringAnsi(lua_tolstring(L, -1, IntPtr.Zero)));
            } else {
                Console.WriteLine("ok " + name);
            }
            lua_close(L);
        }
        Console.WriteLine(bad == 0 ? files.Length + " test file(s) ok" : bad + " failing test file(s)");
        return bad;
    }
}
