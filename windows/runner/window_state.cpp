#include "window_state.h"

#include <flutter_windows.h>

#include <algorithm>

namespace {

constexpr wchar_t kRegistryKey[] = L"Software\\Attendix";
constexpr wchar_t kPlacementValue[] = L"WindowPlacement";

constexpr int kDefaultWidth = 1200;
constexpr int kDefaultHeight = 820;

}  // namespace

void DefaultWindowFrame(Win32Window::Point* origin, Win32Window::Size* size) {
  const POINT zero = {0, 0};
  HMONITOR monitor = MonitorFromPoint(zero, MONITOR_DEFAULTTOPRIMARY);
  MONITORINFO info = {};
  info.cbSize = sizeof(info);
  const double scale = FlutterDesktopGetDpiForMonitor(monitor) / 96.0;
  if (!GetMonitorInfo(monitor, &info) || scale <= 0) {
    *origin = Win32Window::Point(10, 10);
    *size = Win32Window::Size(1280, 720);
    return;
  }
  const RECT& work = info.rcWork;
  // Win32Window::Create takes logical pixels and scales them itself.
  const int work_width = static_cast<int>((work.right - work.left) / scale);
  const int work_height = static_cast<int>((work.bottom - work.top) / scale);
  const int width = std::max(
      kMinWindowWidth, std::min(kDefaultWidth, work_width * 9 / 10));
  const int height = std::max(
      kMinWindowHeight, std::min(kDefaultHeight, work_height * 9 / 10));
  const int left = static_cast<int>(work.left / scale);
  const int top = static_cast<int>(work.top / scale);
  *origin = Win32Window::Point(left + std::max(0, (work_width - width) / 2),
                               top + std::max(0, (work_height - height) / 2));
  *size = Win32Window::Size(width, height);
}

bool RestoreWindowPlacement(HWND window) {
  WINDOWPLACEMENT placement = {};
  DWORD bytes = sizeof(placement);
  if (RegGetValueW(HKEY_CURRENT_USER, kRegistryKey, kPlacementValue,
                   RRF_RT_REG_BINARY, nullptr, &placement,
                   &bytes) != ERROR_SUCCESS ||
      bytes != sizeof(placement) || placement.length != sizeof(placement)) {
    return false;
  }
  // A screen that is no longer connected: keep the default frame.
  if (MonitorFromRect(&placement.rcNormalPosition, MONITOR_DEFAULTTONULL) ==
      nullptr) {
    return false;
  }
  const bool maximized = placement.showCmd == SW_SHOWMAXIMIZED ||
                         (placement.showCmd == SW_SHOWMINIMIZED &&
                          (placement.flags & WPF_RESTORETOMAXIMIZED) != 0);
  // Only the frame here; the window is shown after the first Flutter frame
  // (FlutterWindow::OnCreate), never minimized.
  placement.showCmd = SW_HIDE;
  placement.flags = 0;
  SetWindowPlacement(window, &placement);
  return maximized;
}

void SaveWindowPlacement(HWND window) {
  WINDOWPLACEMENT placement = {};
  placement.length = sizeof(placement);
  if (!GetWindowPlacement(window, &placement)) {
    return;
  }
  RegSetKeyValueW(HKEY_CURRENT_USER, kRegistryKey, kPlacementValue,
                  REG_BINARY, &placement, sizeof(placement));
}

void BringWindowToFront(HWND window) {
  if (window == nullptr) {
    return;
  }
  if (IsIconic(window)) {
    ShowWindow(window, SW_RESTORE);
  } else if (!IsWindowVisible(window)) {
    ShowWindow(window, SW_SHOW);
  }
  // Windows only lets the app in front hand over the front. Attaching to
  // the input of the window in front lets Attendix take it, as the Mac app
  // does with activate(ignoringOtherApps:).
  HWND foreground = GetForegroundWindow();
  const DWORD foreground_thread =
      foreground ? GetWindowThreadProcessId(foreground, nullptr) : 0;
  const DWORD own_thread = GetCurrentThreadId();
  const bool attached = foreground_thread != 0 &&
                        foreground_thread != own_thread &&
                        AttachThreadInput(foreground_thread, own_thread, TRUE);
  BringWindowToTop(window);
  SetForegroundWindow(window);
  if (attached) {
    AttachThreadInput(foreground_thread, own_thread, FALSE);
  }
  if (GetForegroundWindow() != window) {
    FLASHWINFO flash = {};
    flash.cbSize = sizeof(flash);
    flash.hwnd = window;
    flash.dwFlags = FLASHW_ALL | FLASHW_TIMERNOFG;
    FlashWindowEx(&flash);
  }
}
