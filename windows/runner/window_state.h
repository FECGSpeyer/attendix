#ifndef RUNNER_WINDOW_STATE_H_
#define RUNNER_WINDOW_STATE_H_

#include <windows.h>

#include "win32_window.h"

// WINDOWS_APP: what the Mac app does in macos/Runner/MainFlutterWindow.swift,
// for the Windows window (docs/windows.md).

// Smallest window, in logical pixels: the narrowest phone layout (like
// `minSize` of the Mac window).
constexpr int kMinWindowWidth = 360;
constexpr int kMinWindowHeight = 560;

// Frame of the first start (no saved window yet), in logical pixels: a
// desktop size that fits the work area of the main screen, centered
// (at most 1200 x 820, at most 90 % of the screen).
void DefaultWindowFrame(Win32Window::Point* origin, Win32Window::Size* size);

// Puts |window| (still hidden) where it was closed the last time, if that
// place is still on a connected screen. Returns whether it was maximized
// then; false also when nothing was saved.
bool RestoreWindowPlacement(HWND window);

// Remembers size, position and maximized state of |window| for the next
// start (registry, HKEY_CURRENT_USER\Software\Attendix).
void SaveWindowPlacement(HWND window);

// Brings |window| to the front, also when it is minimized or another app is
// in front (after a Stimmen export from Sibelius, or when Attendix is
// started a second time). Where Windows does not allow that, the taskbar
// button flashes instead.
void BringWindowToFront(HWND window);

#endif  // RUNNER_WINDOW_STATE_H_
