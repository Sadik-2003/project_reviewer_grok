# Project Reviewer (Groq AI)

Project Reviewer is a Flutter-based application that leverages the power of Groq's LLMs (like Llama 3) to analyze and provide detailed feedback on Flutter projects. Users can upload a ZIP file of their project, and the AI will evaluate the code structure, UI/Design, best practices, performance, and suggest improvements.

## 🚀 Features

- **ZIP Analysis**: Automatically extracts and analyzes relevant Flutter files (`.dart`, `.yaml`).
- **AI-Powered Insights**: Uses Groq's fast and free API to generate comprehensive code reviews.
- **Detailed Scoring**: Provides an overall score and categorical scores (UI/Design, Code Structure, etc.).
- **Actionable Suggestions**: Offers specific tips for improvement based on the actual code.
- **Modern UI**: Clean and intuitive interface built with Flutter.

## 🛠️ Built With

- **Flutter**: The core framework for the mobile/web application.
- **Groq API**: High-performance LLM inference for generating reviews.
- **Llama 3 (via Groq)**: The underlying AI model used for analysis.
- **Dart**: The programming language for the application logic.

### Dependencies

- `file_picker`: For selecting project ZIP files.
- `archive`: For extracting files from ZIP archives.
- `http`: For making API requests to Groq.
- `path`: For file path manipulations.
- `cupertino_icons`: For iOS-style icons.

## ⚙️ Setup & Installation

1.  **Clone the repository**:
    ```bash
    git clone <repository-url>
    cd project_reviewer_groq
    ```

2.  **Install dependencies**:
    ```bash
    flutter pub get
    ```

3.  **Configure Groq API Key**:
    - Obtain a free API key from [console.groq.com](https://console.groq.com/).
    - Open `lib/services/review_service.dart`.
    - Replace the value of `_apiKey` with your actual Groq API key:
      ```dart
      static const String _apiKey = 'YOUR_GROQ_API_KEY_HERE';
      ```

4.  **Run the app**:
    ```bash
    flutter run
    ```

## 📁 Project Structure

- `lib/models/`: Data models for API responses and review results.
- `lib/screens/`: UI screens for uploading projects and viewing results.
- `lib/services/`: Core logic for file extraction and Groq API communication.
- `lib/main.dart`: Application entry point and theme configuration.

## 📝 How to Use

1.  Launch the application.
2.  Click the "Pick Project ZIP" button.
3.  Select a ZIP file containing a Flutter project (ensure it includes the `lib/` folder and `pubspec.yaml`).
4.  Wait for the AI to analyze the project.
5.  View the detailed report and scoring.

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.
