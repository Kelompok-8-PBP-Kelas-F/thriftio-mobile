import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/app/theme_controller.dart';
import 'package:thriftio_mobile/features/outfit_builder/pages/outfit_builder_page.dart';

void main() {
  testWidgets('empty slots can select, browse, and remove local images', (
    tester,
  ) async {
    final originalPicker = FilePickerPlatform.instance;
    final picker = _FakeFilePicker([
      _TestPlatformFile('cap-front.png'),
      _TestPlatformFile('cap-side.png'),
    ]);
    FilePickerPlatform.instance = picker;
    addTearDown(() => FilePickerPlatform.instance = originalPicker);
    final themeController = ThemeController();
    addTearDown(themeController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: ThemeScope(
          controller: themeController,
          child: const OutfitBuilderPage(),
        ),
      ),
    );

    expect(find.widgetWithText(AppBar, 'Outfit Builder'), findsOneWidget);
    expect(find.text('Tambah gambar'), findsNWidgets(4));
    for (final button in tester.widgetList<IconButton>(
      find.byType(IconButton),
    )) {
      expect(
        button.style?.backgroundColor?.resolve({WidgetState.disabled}),
        AppColors.cream50,
      );
    }

    await _addHeadwearImage(tester);
    expect(find.text('cap-front.png'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);

    await _addHeadwearImage(tester);
    expect(find.text('cap-side.png'), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);
    expect(picker.lastType, FileType.custom);
    expect(picker.lastAllowedExtensions, contains('png'));

    await tester.tap(find.byTooltip('Sebelumnya: Topi'));
    await tester.pumpAndSettle();
    expect(find.text('cap-front.png'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);

    await _deleteHeadwearImage(tester);
    expect(find.text('cap-front.png'), findsNothing);
    expect(find.text('cap-side.png'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);

    await _deleteHeadwearImage(tester);
    expect(find.text('cap-side.png'), findsNothing);
    expect(find.text('Tambah gambar'), findsNWidgets(4));
  });
}

Future<void> _addHeadwearImage(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('outfit-slot-headwear')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Tambah gambar').last);
  await tester.pumpAndSettle();
}

Future<void> _deleteHeadwearImage(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('outfit-slot-headwear')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Hapus gambar'));
  await tester.pumpAndSettle();
}

base class _TestPlatformFile extends PlatformFile {
  _TestPlatformFile(this.name);

  @override
  final String name;

  final Uint8List _bytes = Uint8List.fromList([1, 2, 3]);

  @override
  Uri get uri => Uri.file(name);

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => _bytes.length;

  @override
  Future<int?> length() async => _bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(_bytes);
}

class _FakeFilePicker extends FilePickerPlatform {
  _FakeFilePicker(this._files);

  final List<PlatformFile> _files;
  FileType? lastType;
  List<String>? lastAllowedExtensions;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    lastType = type;
    lastAllowedExtensions = allowedExtensions;
    return _files.removeAt(0);
  }
}
