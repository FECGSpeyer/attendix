#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"
#include "window_state.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // One Attendix at a time (like the Mac app): a second start brings the
  // open window to the front and ends. Not in debug builds, so `flutter run`
  // works next to an installed Attendix.
#ifndef _DEBUG
  HANDLE single_instance =
      ::CreateMutexW(nullptr, TRUE, L"Local\\de.attendix.windows");
  if (single_instance != nullptr && ::GetLastError() == ERROR_ALREADY_EXISTS) {
    BringWindowToFront(::FindWindowW(Win32Window::kWindowClassName, nullptr));
    ::CloseHandle(single_instance);
    return EXIT_SUCCESS;
  }
#endif

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  DefaultWindowFrame(&origin, &size);
  if (!window.Create(L"Attendix", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetShowMaximized(RestoreWindowPlacement(window.GetHandle()));
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
