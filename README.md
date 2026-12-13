# NeuroGuard — Cross-Platform Clinical Brain MRI AI

NeuroGuard is a responsive Flutter application for client-side brain MRI tumor screening and segmentation running on **Android, iOS, Web, Windows, macOS, and Linux** using a single unified pure-builtin TensorFlow Lite model (`assets/models/neuroguard_unified.tflite`).

> **Medical Disclaimer:** NeuroGuard is an AI research and clinical decision-support prototype. Results must be verified by a qualified radiologist or physician.

---

## Quick Local Build Commands

Ensure [Flutter 3.27+](https://docs.flutter.dev/get-started/install) (Dart `>=3.6.0 <4.0.0`) is installed, unzip this project, `cd neuroguard_app`, and run any one-line command below:

```bash
# Web (client-side WASM via tflite_web)
flutter create . --project-name neuroguard --org ai.neuroguard && flutter pub get && flutter build web --release

# Android APK
flutter create . --project-name neuroguard --org ai.neuroguard && flutter pub get && flutter build apk --release

# Windows Desktop (x64)
flutter create . --project-name neuroguard --org ai.neuroguard && flutter pub get && flutter build windows --release

# Linux Desktop (x64)
flutter create . --project-name neuroguard --org ai.neuroguard && flutter pub get && flutter build linux --release

# macOS Desktop (on macOS)
flutter create . --project-name neuroguard --org ai.neuroguard && flutter pub get && flutter build macos --release

# iOS (on macOS)
flutter create . --project-name neuroguard --org ai.neuroguard && flutter pub get && flutter build ios --release --no-codesign
```

To apply the bundled NeuroGuard app & favicon icons across all generated runners right after `flutter create . && flutter pub get`:

```bash
dart run flutter_launcher_icons
```

To run the local test suite (`preprocessing`, `cls_out` index mapping, strict `> 0.5` threshold, `No Tumor` noise suppression, bounding box, area %, and RLE history round-trip):

```bash
flutter test
```

---

## Automated GitHub Actions Multi-OS Builds

This archive includes `.github/workflows/build.yml`. Push the extracted folder to a GitHub repository (`main` or `master` branch) and GitHub Actions will automatically:

1. Run `flutter analyze` and `flutter test` (`analyze_and_test`).
2. Run `flutter create . --project-name neuroguard --org ai.neuroguard`, `flutter pub get`, and `dart run flutter_launcher_icons`.
3. Patch Android's Gradle config (`minSdk = 26` and `noCompress` for `.tflite`) and Web's HTML/manifest branding automatically.
4. Build and upload downloadable workflow artifacts for:
   - **`neuroguard-web`** (`neuroguard-web.zip`)
   - **`neuroguard-android-apk`** (`NeuroGuard-android-release.apk`)
   - **`neuroguard-windows-x64`** (`neuroguard-windows-x64.zip`)
   - **`neuroguard-linux-x64`** (`neuroguard-linux-x64.tar.gz`)
5. Pushing a version tag (e.g., `git tag v1.0.0 && git push origin v1.0.0`) automatically publishes all four artifacts in a GitHub Release.

---

## Verified Model Contract (`assets/models/neuroguard_unified.tflite`)

Verified directly from the bundled TFLite FlatBuffer (`34,624,452` bytes · `270` tensors · `138` graph nodes · **0 custom/Flex ops**):

| Role | Tensor Index | FlatBuffer / Signature Name | Shape | Data Type | Normalization / Rule |
| :--- | :---: | :--- | :--- | :---: | :--- |
| **Input** | `0` | `serving_default_scan_input:0` (`scan_input`) | `[1, 256, 256, 3]` | `float32` | Resize `256 × 256`, RGB order, `pixel / 255.0` → `[0.0, 1.0]` |
| **Segmentation** | `0` | `StatefulPartitionedCall_1:1` (`seg_out`) | `[1, 256, 256, 1]` | `float32` | Probability map `[0.0, 1.0]`, binary mask via `prob > 0.5` |
| **Classification** | `1` | `StatefulPartitionedCall_1:0` (`cls_out`) | `[1, 4]` | `float32` | `argmax` over the 4 verified classes below |

### Verified `cls_out` Class Mapping

- **Index `0`:** `Glioma`
- **Index `1`:** `Meningioma`
- **Index `2`:** `Pituitary`
- **Index `3`:** `No Tumor` (suppresses stray mask noise pixels and reports `No Tumor Region Detected` with `0.00%` area)

### Pure `TFLITE_BUILTINS` Operator Set (No Flex Delegate)

`ADD`, `CONCATENATION`, `CONV_2D`, `FULLY_CONNECTED`, `LOGISTIC`, `LOGICAL_OR`, `MAX_POOL_2D`, `MEAN`, `MUL`, `PACK`, `SHAPE`, `SOFTMAX`, `STRIDED_SLICE`, `TRANSPOSE_CONV`.

---

## Platform Inference Notes

`NeuroGuardInferenceService` uses conditional Dart imports so Web builds never reference `dart:ffi`:

- **Android & iOS (`tflite_flutter: ^0.12.1`):** Native runtimes are pulled automatically during Gradle / CocoaPods builds. Hardware delegation tries **Android GPU v2** or **iOS Metal**, then **XNNPACK**, then multi-threaded **CPU**. When building Android locally (outside GitHub Actions), ensure `minSdk = 26` and `noCompress += "tflite"` are present in `android/app/build.gradle.kts` so the asset is memory-mapped uncompressed.
- **Web (`tflite_web: ^0.4.0`):** Loads TensorFlow.js & `tfjs-tflite` WebAssembly binaries automatically via `TFLiteWeb.initializeUsingCDN()` and instantiates `assets/models/neuroguard_unified.tflite` directly in browser memory. For fully air-gapped intranets, swap to `TFLiteWeb.initialize()` and host the `tfjs-tflite` WASM script bundle under `web/tflite/`.
- **Desktop Native Runtime (Windows / Linux / macOS):** While `flutter build windows` and `flutter build linux` compile without edits, upstream `tflite_flutter` expects the TensorFlow Lite C shared library at runtime (`blobs/libtensorflowlite_c-win.dll` on Windows, `blobs/libtensorflowlite_c-linux.so` on Linux, or `libtensorflowlite_c.dylib` on macOS). Dropping the binary into a top-level `blobs/` directory is detected and bundled automatically by `.github/workflows/build.yml`. (If `libtensorflowlite_c` is absent at launch, NeuroGuard displays a clear diagnostic notice rather than crashing.)

---

## Project Layout

```text
neuroguard_app/
├── .github/workflows/build.yml
├── assets/
│   ├── images/
│   │   ├── logo.png
│   │   ├── logo_transparent.png
│   │   ├── logo_mark.png
│   │   └── app_icon.png
│   └── models/
│       └── neuroguard_unified.tflite
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/
│   │   ├── constants/neuroguard_constants.dart
│   │   ├── theme/clinical_theme.dart
│   │   └── utils/{date_formatters.dart, platform_capabilities.dart}
│   ├── models/
│   │   └── {tumor_class.dart, bounding_box.dart, diagnosis_result.dart, scan_record.dart}
│   ├── services/
│   │   ├── image_preprocessing_service.dart
│   │   ├── postprocessing_service.dart
│   │   ├── inference/{neuroguard_inference_service.dart, neuroguard_inference_native.dart, neuroguard_inference_web.dart, neuroguard_inference_stub.dart}
│   │   ├── history/scan_history_service.dart
│   │   └── export/{report_export_service.dart, file_saver.dart, file_saver_native.dart, file_saver_web.dart, file_saver_stub.dart}
│   ├── state/neuroguard_controller.dart
│   └── ui/
│       ├── shell/adaptive_shell.dart
│       ├── screens/{workspace_screen.dart, history_screen.dart, about_screen.dart}
│       └── widgets/{clinical_card.dart, disclaimer_banner.dart, model_status_chip.dart, mri_upload_zone.dart, diagnostic_viewer.dart, diagnosis_badge_card.dart, probability_bars_card.dart, metrics_card.dart}
└── test/postprocessing_test.dart
```
