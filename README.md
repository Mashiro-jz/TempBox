# TempBox

**TempBox** is a cross-platform mobile application for quickly creating and managing disposable email addresses. It uses the Mail.tm service to generate temporary mailboxes and lets users read, filter, search, and delete messages without exposing their primary inbox.

<p align="center">
  <img src="https://github.com/user-attachments/assets/3c2e0c5f-6689-436b-ab3e-2696a104e21e" alt="TempBox screenshot" width="260"/>
  <img src="https://github.com/user-attachments/assets/845592c8-5810-4f64-820c-dbedccaebe75" alt="TempBox screenshot" width="260"/>
  <img src="https://github.com/user-attachments/assets/acc11a7a-281f-452c-8719-d5e3abd4a3f4" alt="TempBox screenshot" width="260"/>
</p>

## Features

- Create temporary email accounts in seconds
- Log in to an existing temporary mailbox
- View and refresh received messages
- Search messages and filter by unread or attachments
- Open HTML and plain-text message content
- Download and open message attachments
- Delete individual messages or the entire account
- Copy the active email address
- Switch between light and dark themes
- Store account credentials locally

## Tech Stack

- **Flutter** and **Dart**
- **Riverpod** for application state management
- **Go Router** for declarative navigation
- **Mail.tm API** through `mailtm_client`
- **Freezed** and `json_serializable` for immutable models and JSON serialization
- **Shared Preferences** for local settings and account persistence
- `cached_network_image` for remote images
- `flutter_widget_from_html` for HTML email content
- `open_filex` and `path_provider` for attachment handling
- `url_launcher` for opening external links

## Project Structure

```text
lib/
├── core/
│   ├── storage/
│   ├── theme/
│   └── widgets/
├── data/
│   ├── datasources/
│   ├── models/
│   └── repositories/
├── domain/
│   ├── entities/
│   └── repositories/
└── presentation/
    ├── pages/
    └── providers/
```

The project follows a feature-oriented, layered architecture:

- **Presentation** contains pages and Riverpod providers.
- **Domain** defines entities and repository contracts.
- **Data** implements API communication, models, and repositories.
- **Core** contains shared themes, storage, and reusable widgets.

## Requirements

- [Flutter](https://docs.flutter.dev/get-started/install) with Dart SDK `^3.9.0`
- An internet connection
- Access to [Mail.tm](https://mail.tm/) API services

## Getting Started

1. Clone the repository:

   ```bash
   git clone https://github.com/Mashiro-jz/TempBox.git
   cd TempBox
   ```

2. Install dependencies:

   ```bash
   flutter pub get
   ```

3. Generate code for Freezed and JSON Serializable, if needed:

   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. Run the application:

   ```bash
   flutter run
   ```

## How It Works

TempBox communicates with the Mail.tm API to create a temporary account, retrieve messages, and perform account or message operations. Account data is stored locally so the user can return to the mailbox after reopening the app. Message streams and repository providers keep the mailbox view synchronized with API updates.

## Privacy

Temporary email addresses should not be used for sensitive information or as a permanent alternative to a private email account. The availability and retention period of messages depend on the Mail.tm service.

## Contributing

Contributions, bug reports, and feature suggestions are welcome. Please open an issue or submit a pull request.
