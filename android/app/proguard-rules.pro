# TensorFlow Lite GPU delegate is optional. The app uses CPU inference, so R8
# can ignore this optional class reference during release minification.
-dontwarn org.tensorflow.lite.gpu.GpuDelegateFactory$Options
-dontwarn org.tensorflow.lite.gpu.**

# Keep TensorFlow Lite classes used by tflite_flutter.
-keep class org.tensorflow.lite.** { *; }
