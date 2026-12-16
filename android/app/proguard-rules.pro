# ML Kit text recognition (Phase 8): DuitKu bundles only the Latin script model.
# The Flutter plugin also references the optional Chinese, Devanagari, Japanese
# and Korean recognisers, which are not included, so R8 must not fail on them.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
