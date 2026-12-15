Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @"
using System;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

public static class Prank {
    [DllImport("user32.dll")] static extern bool BlockInput(bool f);
    [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte sc, uint fl, UIntPtr ex);
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
    [DllImport("user32.dll")] static extern bool BringWindowToTop(IntPtr h);
    [DllImport("user32.dll")] static extern IntPtr SetThreadExecutionState(IntPtr f);
    [DllImport("user32.dll")] static extern bool ShowCursor(bool b);
    [DllImport("user32.dll")] static extern IntPtr SetWindowsHookEx(int id, IntPtr fn, IntPtr mod, uint tid);
    [DllImport("user32.dll")] static extern IntPtr SetCapture(IntPtr h);
    [DllImport("kernel32.dll")] static extern IntPtr GetModuleHandle(string n);

    delegate IntPtr LowLevelProc(int nCode, IntPtr wParam, IntPtr lParam);

    static IntPtr kbHook = IntPtr.Zero;
    static IntPtr msHook = IntPtr.Zero;
    static LowLevelProc kbProc;
    static LowLevelProc msProc;

    static IntPtr BlockHook(int nCode, IntPtr wParam, IntPtr lParam) {
        return (IntPtr)1;
    }

    class BlankForm : Form {
        protected override void OnPaint(PaintEventArgs e) {}
        protected override void OnPaintBackground(PaintEventArgs e) {}
        protected override void WndProc(ref Message m) {
            if (m.Msg == 0x000F) { m.Result = IntPtr.Zero; return; }
            if (m.Msg == 0x0014) { m.Result = (IntPtr)1; return; }
            if (m.Msg == 0x0002 || m.Msg == 0x00A1 || m.Msg == 0x0005) return;
            base.WndProc(ref m);
        }
    }

    public static void Run() {
        SetThreadExecutionState((IntPtr)0x80000003);

        keybd_event(0x7A, 0, 0, UIntPtr.Zero);
        keybd_event(0x7A, 0, 2, UIntPtr.Zero);

        kbProc = BlockHook;
        msProc = BlockHook;
        IntPtr mod = GetModuleHandle(null);
        kbHook = SetWindowsHookEx(13, Marshal.GetFunctionPointerForDelegate(kbProc), mod, 0);
        msHook = SetWindowsHookEx(14, Marshal.GetFunctionPointerForDelegate(msProc), mod, 0);

        IntPtr hwnd = IntPtr.Zero;
        var ready = new ManualResetEvent(false);

        var ui = new Thread(() => {
            var f = new BlankForm {
                FormBorderStyle = FormBorderStyle.None,
                StartPosition   = FormStartPosition.Manual,
                Bounds          = Screen.PrimaryScreen.Bounds,
                TopMost         = true,
                ShowInTaskbar   = false,
                BackColor       = Color.Black,
                Cursor          = Cursors.Default
            };
            f.Show();
            hwnd = f.Handle;
            SetWindowPos(hwnd, new IntPtr(-1), 0, 0, 0, 0, 0x0053);
            BringWindowToTop(hwnd);
            SetCapture(hwnd);
            ready.Set();
            Application.Run(f);
        });
        ui.SetApartmentState(ApartmentState.STA);
        ui.IsBackground = true;
        ui.Start();
        ready.WaitOne();

        ShowCursor(false);
        BlockInput(true);

        using (var g = Graphics.FromHwnd(hwnd)) {
            bool white = false;
            while (true) {
                g.Clear(white ? Color.White : Color.Black);
                white = !white;
            }
        }
    }
}
"@

[Prank]::Run()