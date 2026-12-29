import 'dart:async';
import 'dart:io';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:fa_flutter_ui_kit/fa_flutter_ui_kit.dart'
    show UnknownErrorWidget;
import 'package:fa_flutter_ui_kit/src/ui_common/camera/camera_capture_action.dart';
import 'package:fa_flutter_ui_kit/src/ui_common/camera/camera_host.dart';
import 'package:fa_flutter_ui_kit/src/ui_common/camera/camera_image_page.dart';
import 'package:fa_flutter_ui_kit/src/ui_common/camera/widgets/camera_switch_button.dart';
import 'package:fa_flutter_ui_kit/src/ui_common/config/ui_common_texts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';

const _backCamera = CameraDescription(
  name: '0',
  lensDirection: CameraLensDirection.back,
  sensorOrientation: 90,
);

/// Models camera_android_camerax: `dispose(cameraId)` releases the last
/// preview the plugin created, whichever controller it belonged to, and throws
/// when that preview's surface is already released.
class _FakeCameraPlatform extends CameraPlatform {
  _FakeCameraPlatform({
    required this.failingCreate,
    this.initializeError,
    this.picturePath,
    this.cameras = const [_backCamera],
  });

  /// This create call fails before the plugin makes a preview, as a denied
  /// camera permission does.
  final int failingCreate;

  /// Thrown by every initializeCamera call.
  final Object? initializeError;

  /// Where takePicture says it saved the photo.
  final String? picturePath;

  /// What the phone lists as its cameras.
  List<CameraDescription> cameras;

  /// The camera of each create call, in order.
  final created = <CameraDescription>[];
  int createCalls = 0;
  bool _hasPreview = false;
  bool _surfaceReleased = false;

  @override
  Future<List<CameraDescription>> availableCameras() async => cameras;

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings mediaSettings,
  ) async {
    createCalls++;
    created.add(cameraDescription);
    if (createCalls == failingCreate) {
      throw CameraException('CameraAccessDenied', 'denied');
    }
    _hasPreview = true;
    _surfaceReleased = false;
    return createCalls;
  }

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {
    if (initializeError != null) {
      throw initializeError!;
    }
  }

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.value(
        CameraInitializedEvent(
          cameraId,
          1920,
          1080,
          ExposureMode.auto,
          true,
          FocusMode.auto,
          true,
        ),
      );

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) =>
      StreamController<CameraErrorEvent>().stream;

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream.empty();

  @override
  Widget buildPreview(int cameraId) => const SizedBox();

  @override
  Future<XFile> takePicture(int cameraId) async => XFile(picturePath!);

  @override
  Future<void> dispose(int cameraId) async {
    if (!_hasPreview) {
      return;
    }
    if (_surfaceReleased) {
      throw PlatformException(
        code: 'IllegalStateException',
        message: 'releaseFlutterSurfaceTexture() cannot be called if the '
            'flutterSurfaceProducer for the camera preview has not yet been '
            'initialized.',
      );
    }
    _surfaceReleased = true;
  }
}

/// Behaves like flutter_image_compress_common 1.1.1: throws when the source
/// file is missing, otherwise writes the target.
class _Compress extends Fake implements FlutterImageCompressPlatform {
  @override
  Future<XFile?> compressAndGetFile(
    String path,
    String targetPath, {
    int minWidth = 1920,
    int minHeight = 1080,
    int inSampleSize = 1,
    int quality = 95,
    int rotate = 0,
    bool autoCorrectionAngle = true,
    CompressFormat format = CompressFormat.jpeg,
    bool keepExif = false,
    int numberOfRetries = 5,
  }) async {
    if (!File(path).existsSync()) {
      throw CompressError('Image file does not exist in $path.');
    }
    File(path).copySync(targetPath);
    return XFile(targetPath);
  }
}

/// Stamps a geo image the way GT does: by reading the photo first.
class _Host implements CameraHost {
  @override
  Color get primaryColor => Colors.blue;

  @override
  LinearGradient? get primaryGradient => null;

  @override
  Future<File> stampGeoImage(File image, String? text) async {
    await image.readAsBytes();
    return image;
  }
}

/// init() attaches a stock image instead on desktop hosts, where tests run, so
/// it does nothing here and each test drives the camera steps itself.
class _TestCameraImagePage extends CameraImagePage {
  const _TestCameraImagePage({
    super.key,
    super.captureAction,
    super.isGeoImage,
    super.showSwitchCameraButton,
  });

  @override
  CameraImagePageState createState() => _TestCameraImagePageState();
}

class _TestCameraImagePageState extends CameraImagePageState {
  @override
  Future<void> init() async {}
}

void main() {
  late CameraPlatform originalPlatform;

  setUp(() => originalPlatform = CameraPlatform.instance);

  tearDown(() => CameraPlatform.instance = originalPlatform);

  testWidgets(
      'initController: previous controller failed to initialize after an '
      'earlier session, its dispose throws → builds a new controller',
      (tester) async {
    final platform = _FakeCameraPlatform(failingCreate: 2);
    CameraPlatform.instance = platform;
    final key = GlobalKey<CameraImagePageState>();
    await tester.pumpWidget(MaterialApp(home: _TestCameraImagePage(key: key)));
    final state = key.currentState!;
    await state.initCameras();
    await state.initCamera();
    await state.initController();
    await state.initController();

    await state.initController();

    // a new camera was created after disposing the failed one
    expect(platform.createCalls, 3);
  });

  testWidgets(
      'initController: camera permission denied → completes and shows the '
      'error state with RETRY', (tester) async {
    CameraPlatform.instance = _FakeCameraPlatform(failingCreate: 1);
    final key = GlobalKey<CameraImagePageState>();
    await tester.pumpWidget(MaterialApp(home: _TestCameraImagePage(key: key)));
    final state = key.currentState!;
    await state.initCameras();
    await state.initCamera();

    await state.initController();
    await tester.pumpAndSettle();

    // the page's error state, from the failed controller future
    expect(find.text('RETRY'), findsOneWidget);
  });

  testWidgets(
      'initController: run in another error zone, camera permission denied → '
      'shows the error state', (tester) async {
    CameraPlatform.instance = _FakeCameraPlatform(failingCreate: 1);
    final key = GlobalKey<CameraImagePageState>();
    await tester.pumpWidget(MaterialApp(home: _TestCameraImagePage(key: key)));
    final state = key.currentState!;
    await state.initCameras();
    await state.initCamera();

    await runZonedGuarded(state.initController, (_, __) {});
    await tester.pumpAndSettle();

    // not the endless loading spinner
    expect(find.byType(UnknownErrorWidget), findsOneWidget);
  });

  testWidgets(
      'initController: the plugin throws a null check while initializing → '
      'completes and shows the error state with RETRY', (tester) async {
    // camera_android_camerax 0.6.30 null-checks getResolutionInfo() when
    // another controller's create has replaced its preview mid-initialize.
    CameraPlatform.instance =
        _FakeCameraPlatform(failingCreate: 0, initializeError: TypeError());
    // A phone screen: on the default 800x600 surface the error image, once an
    // earlier test has decoded it, overflows UnknownErrorWidget's Column.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final key = GlobalKey<CameraImagePageState>();
    await tester.pumpWidget(MaterialApp(home: _TestCameraImagePage(key: key)));
    final state = key.currentState!;
    await state.initCameras();
    await state.initCamera();

    await state.initController();
    await tester.pumpAndSettle();

    // the page's error state, from the failed controller future
    expect(find.text('RETRY'), findsOneWidget);
  });

  group('switch camera button', () {
    Future<_FakeCameraPlatform> openCamera(
      WidgetTester tester,
      CameraDescription secondCamera,
    ) async {
      final platform = _FakeCameraPlatform(
        failingCreate: 0,
        cameras: [_backCamera, secondCamera],
      );
      CameraPlatform.instance = platform;
      final key = GlobalKey<CameraImagePageState>();
      await tester.pumpWidget(
        MaterialApp(
          home: _TestCameraImagePage(key: key, showSwitchCameraButton: true),
        ),
      );
      await key.currentState!.openCamera();
      await tester.pumpAndSettle();
      return platform;
    }

    testWidgets('phone lists two back cameras and no front one → not shown',
        (tester) async {
      const secondBack = CameraDescription(
        name: '2',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      );

      await openCamera(tester, secondBack);

      // no camera to switch to; the switch used to null-check it and crash
      expect(find.byType(CameraSwitchButton), findsNothing);
    });

    testWidgets(
        'phone has a front camera, tapped twice → opens the front camera, then '
        'the back one', (tester) async {
      const front = CameraDescription(
        name: '1',
        lensDirection: CameraLensDirection.front,
        sensorOrientation: 270,
      );
      final platform = await openCamera(tester, front);
      final button = find.descendant(
        of: find.byType(CameraSwitchButton),
        matching: find.byType(FloatingActionButton),
      );

      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      // the first is the page opening the back camera
      expect(platform.created, [_backCamera, front, _backCamera]);
    });
  });

  testWidgets(
      'capture action: cancelled after no camera was found → looks for a '
      'camera again and opens it', (tester) async {
    final platform = _FakeCameraPlatform(failingCreate: 0, cameras: const []);
    CameraPlatform.instance = platform;
    final key = GlobalKey<CameraImagePageState>();
    await tester.pumpWidget(
      MaterialApp(
        home: _TestCameraImagePage(
          key: key,
          captureAction: CameraCaptureAction(
            label: 'Scan',
            icon: Icons.document_scanner,
            capture: (_) async => null,
          ),
        ),
      ),
    );
    await key.currentState!.openCamera();
    await tester.pumpAndSettle();
    platform.cameras = const [_backCamera];

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();

    // used to be an uncaught null check on the camera that was never found
    expect(platform.created, [_backCamera]);
  });

  group('taking a photo', () {
    const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late Directory dir;
    late FlutterImageCompressPlatform realCompress;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('camera_image_page_test');
      cameraHost = _Host();
      messenger.setMockMethodCallHandler(pathProvider, (_) async => dir.path);
      realCompress = FlutterImageCompressPlatform.instance;
      FlutterImageCompressPlatform.instance = _Compress();
    });

    tearDown(() {
      messenger.setMockMethodCallHandler(pathProvider, null);
      FlutterImageCompressPlatform.instance = realCompress;
      dir.deleteSync(recursive: true);
    });

    /// Opens the camera over a 'caller' page with its preview running.
    /// Whatever the camera pops with lands in the returned list.
    Future<List<File?>> openCamera(
      WidgetTester tester, {
      required String picturePath,
      CameraCaptureAction? captureAction,
      bool isGeoImage = false,
      int failingCreate = 0,
    }) async {
      CameraPlatform.instance = _FakeCameraPlatform(
        failingCreate: failingCreate,
        picturePath: picturePath,
      );
      final key = GlobalKey<CameraImagePageState>();
      final popped = <File?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => popped.add(
                await Navigator.of(context).push<File?>(
                  MaterialPageRoute<File?>(
                    builder: (_) => _TestCameraImagePage(
                      key: key,
                      captureAction: captureAction,
                      isGeoImage: isGeoImage,
                    ),
                  ),
                ),
              ),
              child: const Text('caller'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('caller'));
      // The page spins until its controller starts, so it never settles.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final state = key.currentState!;
      await state.initCameras();
      await state.initCamera();
      await state.initController();
      await tester.pumpAndSettle();
      return popped;
    }

    /// Pumps until the capture ends: the camera pops, or it shows its retake
    /// message. Processing a saved photo reads it with real file I/O, which
    /// only completes while the test yields to the real event loop.
    Future<void> finishCapture(WidgetTester tester, List<File?> popped) async {
      for (var i = 0; i < 200; i++) {
        if (popped.isNotEmpty || find.byType(SnackBar).evaluate().isNotEmpty) {
          await tester.pumpAndSettle();
          return;
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      fail('the capture neither popped nor showed the retake message');
    }

    final shutter = find.byType(FloatingActionButton);

    testWidgets(
        'shutter: photo file gone before the camera returns it → '
        'the camera stays open', (tester) async {
      final popped =
          await openCamera(tester, picturePath: '${dir.path}/CAP1.jpg');

      await tester.tap(shutter);
      await finishCapture(tester, popped);

      // no dead path handed back to the caller
      expect(popped, isEmpty);
      expect(find.byType(_TestCameraImagePage), findsOneWidget);
    });

    testWidgets(
        'shutter: photo file gone before the camera returns it → '
        'asks the user to take it again', (tester) async {
      final popped =
          await openCamera(tester, picturePath: '${dir.path}/CAP1.jpg');

      await tester.tap(shutter);
      await finishCapture(tester, popped);

      expect(find.text(UiCommonTexts().kPhotoNotSaved), findsOneWidget);
    });

    testWidgets('shutter: photo file saved → returns a photo that exists',
        (tester) async {
      final photo = File('${dir.path}/CAP1.jpg')..writeAsBytesSync([1, 2, 3]);
      final popped = await openCamera(tester, picturePath: photo.path);

      await tester.tap(shutter);
      await finishCapture(tester, popped);

      expect(popped.single!.existsSync(), isTrue);
    });

    testWidgets(
        'shutter: tapped in another error zone while the camera had failed to '
        'open → takes the photo once it opens', (tester) async {
      final photo = File('${dir.path}/CAP1.jpg')..writeAsBytesSync([1, 2, 3]);
      final popped = await openCamera(
        tester,
        picturePath: photo.path,
        failingCreate: 1,
      );
      await runZonedGuarded(() => tester.tap(shutter), (_, __) {});
      await tester
          .state<CameraImagePageState>(find.byType(_TestCameraImagePage))
          .openCamera();
      await tester.pumpAndSettle();

      await tester.tap(shutter);
      await finishCapture(tester, popped);

      // the first tap must not leave the shutter dead
      expect(popped.single!.existsSync(), isTrue);
    });

    testWidgets(
        'capture action: photo file gone before the camera returns it → '
        'the camera stays open', (tester) async {
      final popped = await openCamera(
        tester,
        picturePath: '${dir.path}/CAP1.jpg',
        captureAction: CameraCaptureAction(
          label: 'Scan',
          icon: Icons.document_scanner,
          capture: (_) async => '${dir.path}/scan.jpg',
        ),
      );

      await tester.tap(find.text('Scan'));
      await finishCapture(tester, popped);

      expect(popped, isEmpty);
      expect(find.byType(_TestCameraImagePage), findsOneWidget);
    });

    testWidgets(
        'shutter on a geo-image camera: photo file gone before the camera '
        'returns it → the camera stays open', (tester) async {
      final popped = await openCamera(
        tester,
        picturePath: '${dir.path}/CAP1.jpg',
        isGeoImage: true,
      );

      await tester.tap(shutter);
      await finishCapture(tester, popped);

      expect(popped, isEmpty);
      expect(find.byType(_TestCameraImagePage), findsOneWidget);
    });
  });
}
