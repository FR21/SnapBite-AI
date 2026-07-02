<div align="center">
  <h1>FoodRecognizer AI</h1>
  <p><strong>A smart Flutter application to scan food, predict instantly, and learn what's on your plate.</strong></p>

  [![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)](https://flutter.dev/)
  [![TensorFlow Lite](https://img.shields.io/badge/TensorFlow_Lite-FF6F00?style=for-the-badge&logo=tensorflow&logoColor=white)](https://www.tensorflow.org/lite)
  [![Google Gemini](https://img.shields.io/badge/Gemini_AI-4285F4?style=for-the-badge&logo=google&logoColor=white)](https://ai.google.dev/)
</div>

<hr>

## Features

- **Smart Scanning**: Take a photo using the camera or select from your gallery.
- **Precision Cropping**: Crop the essential parts of your food image for better accuracy (`image_cropper`).
- **Live Camera Feed**: Real-time food recognition straight from your camera.
- **Offline AI Inference**: Uses a pre-trained LiteRT / TensorFlow Lite model (`tflite_flutter`) for fast, on-device classification.
- **Smooth Performance**: Heavy ML inferences run on a background thread (`Isolate.run`), keeping the UI buttery smooth.
- **Gemini AI Integration**: Get estimated nutritional information powered by Google Gemini.
- **MealDB References**: Instantly fetch recipe references based on the recognized food.

## Tech Stack

- **Framework**: Flutter (Dart)
- **Machine Learning**: TensorFlow Lite (TFLite)
- **Generative AI**: Google Gemini API (`google_generative_ai`)

## Getting Started

### 1. Prerequisites
- Flutter SDK installed
- A physical device or emulator for testing

### 2. Download the Model (Jika belum ada)
This app uses a pre-trained food classification model. 

1. Download the model from Kaggle: [Vision Classifier Food V1](https://www.kaggle.com/models/google/aiy/tfLite/vision-classifier-food-v1)
2. Place the downloaded `.tflite` file in the assets folder:
   ```text
   assets/models/food_classification.tflite
   ```
*(Note: The `labels.txt` file is already included in this repository and contains 2024 labels).*

### 3. Install Dependencies
```bash
flutter pub get
```

### 4. Run the App
To run the app with all features (including Gemini AI nutrition estimates), you need a Gemini API Key. 

#### Running WITH Gemini API (Recommended)
Inject your API key at compile time using `--dart-define`. **Your API key will remain safe and won't be hardcoded in the source code.**
```bash
flutter run --dart-define=GEMINI_API_KEY=YOUR_GEMINI_API_KEY_HERE
```

#### Running WITHOUT Gemini API
You can still run the app normally without an API key. The TFLite on-device classification and MealDB recipe references will still work perfectly.
```bash
flutter run
```

## Screenshots
> **Note to developer**: You can place screenshots of your app inside a `docs` or `assets` folder and link them here later.
<br>

<div align="center">
  <img src="https://via.placeholder.com/250x500.png?text=Home+Screen" width="200" hspace="10"/>
  <img src="https://via.placeholder.com/250x500.png?text=Scanning" width="200" hspace="10"/>
  <img src="https://via.placeholder.com/250x500.png?text=Prediction+Result" width="200" hspace="10"/>
</div>

## License
This project is submitted as part of the Machine Learning for Flutter course.
