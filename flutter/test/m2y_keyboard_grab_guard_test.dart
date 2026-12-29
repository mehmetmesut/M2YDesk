import 'package:flutter_hbb/common/widgets/m2y_keyboard_grab_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<bool> calls;
  M2yKeyboardGrabGuard guard({required bool enabled}) =>
      M2yKeyboardGrabGuard(enabled: enabled, setGrab: calls.add);

  setUp(() => calls = []);

  group('macOS', () {
    test('pencere odağı kaybedince fare oynamadan klavye bırakılır', () {
      final g = guard(enabled: true)..onPointerEnter();
      g.onWindowBlur();
      expect(calls, [true, false]);
    });

    test('pencere öne gelince fare görüntüdeyse klavye geri alınır', () {
      final g = guard(enabled: true)
        ..onPointerEnter()
        ..onWindowBlur();
      g.onWindowFocus();
      expect(calls.last, isTrue);
    });

    test('pencere önde değilken fare üzerinden geçince klavye alınmaz', () {
      final g = guard(enabled: true)..onWindowBlur();
      calls.clear();
      g.onPointerEnter();
      expect(calls, isEmpty);
    });

    test('odak dönünce fare görüntüde değilse klavye alınmaz', () {
      final g = guard(enabled: true)
        ..onPointerEnter()
        ..onWindowBlur()
        ..onPointerExit();
      calls.clear();
      g.onWindowFocus();
      expect(calls, isEmpty);
    });

    test('odak olayı gelmese de görüntüye tıklamak klavyeyi geri alır', () {
      final g = guard(enabled: true)
        ..onPointerEnter()
        ..onWindowBlur();
      calls.clear();
      g.onPointerDown(grabbed: false);
      expect(calls, [true]);
    });

    test('klavye zaten uzaktaysa tıklama yeniden almaz', () {
      final g = guard(enabled: true)..onPointerEnter();
      calls.clear();
      g.onPointerDown(grabbed: true);
      expect(calls, isEmpty);
    });
  });

  group('Windows ve Linux (eski davranış)', () {
    test('odak olayları klavyeye dokunmaz', () {
      final g = guard(enabled: false)
        ..onWindowBlur()
        ..onWindowFocus()
        ..onPointerDown(grabbed: false);
      expect(calls, isEmpty);
      expect(g.windowFocused, isTrue);
    });

    test('fare girince alınır, çıkınca bırakılır', () {
      guard(enabled: false)
        ..onWindowBlur()
        ..onPointerEnter()
        ..onPointerExit();
      expect(calls, [true, false]);
    });
  });
}
