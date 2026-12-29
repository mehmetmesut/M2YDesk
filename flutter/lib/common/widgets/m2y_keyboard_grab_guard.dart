/// Decides when the remote session may hold the keyboard. `enabled` is true
/// only on macOS; when false it behaves exactly like the old code
/// (grab on pointer enter, release on pointer exit).
class M2yKeyboardGrabGuard {
  M2yKeyboardGrabGuard({required this.enabled, required this.setGrab});

  final bool enabled;
  final void Function(bool grab) setGrab;
  bool windowFocused = true;
  bool cursorOverImage = false;

  void onPointerEnter() {
    cursorOverImage = true;
    if (!enabled || windowFocused) setGrab(true);
  }

  void onPointerExit() {
    cursorOverImage = false;
    setGrab(false);
  }

  void onWindowBlur() {
    if (!enabled) return;
    windowFocused = false;
    setGrab(false);
  }

  void onWindowFocus() {
    if (!enabled) return;
    windowFocused = true;
    if (cursorOverImage) setGrab(true);
  }

  /// A click inside the image proves the window is active even if the OS
  /// did not deliver the focus event. It also takes the keyboard back after
  /// an outside release (toolbar indicator, connection error).
  void onPointerDown({required bool grabbed}) {
    if (!enabled) return;
    windowFocused = true;
    if (cursorOverImage && !grabbed) setGrab(true);
  }
}
