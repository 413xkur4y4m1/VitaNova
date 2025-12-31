# Blueprint: VITA-NOVA

## Overview

VITA-NOVA is a Flutter-based mobile application designed to connect patients and families with professional home care nurses. The platform aims to provide a trustworthy, accessible, and secure way to find, book, and manage nursing services.

## Design & Style

The application follows a clean, professional, and minimalist design system with a strong emphasis on user trust and clarity.

*   **Color Palette**: The theme is based on a primary color of "Azul médico oscuro" (`#2C5F8D`) to convey confidence and professionalism. It's complemented by a lighter blue for accessibility and a teal-green accent for health and vitality.
*   **Typography**: The primary font is "Poppins", implemented using the `google_fonts` package. A full typographic scale has been defined to ensure a clear visual hierarchy.
*   **Iconography**: The app will use Material Icons.
*   **Component Styling**: All major components (buttons, cards, inputs, etc.) will be styled centrally in the app's theme to ensure consistency.

## Implemented Features

### Initial Setup & Theming
*   **Project Configuration**: Set the application name to `vita_nova` and added `google_fonts` and `provider` dependencies.
*   **Theming**: Created `lib/app_theme.dart` with a full `ThemeData` implementation based on the design system.
*   **Main Structure**: Refactored `main.dart` to use the theme and a `ThemeProvider`. Created an initial `HomeScreen` placeholder.
*   **Error Correction**: Fixed analysis errors in `test/widget_test.dart` and corrected deprecated theme properties.

## Current Plan: Onboarding & Authentication

This step focuses on creating the initial user entry point into the application.

1.  **Create Onboarding Screen**:
    *   Develop `lib/screens/onboarding_screen.dart`.
    *   Implement a `PageView` to display several informational slides about the app's value.
    *   Add placeholder images to `assets/images/` and declare them in `pubspec.yaml`.
2.  **Create Authentication Screen**:
    *   Develop `lib/screens/auth_screen.dart`.
    *   Build a single screen with a toggleable form for both user login and registration.
    *   Include fields for name (registration only), email, and password.
3.  **Update Navigation**:
    *   Set the `OnboardingScreen` as the initial route (`home`) in `lib/main.dart`.
    *   Implement navigation from the onboarding screen to the authentication screen.

## Future Steps

*   **Home Screen (Patient)**: Implement the patient-facing home screen with a search bar, filters, and lists for featured and nearby nurses.
*   **Nurse Profile Screen**: Create the detailed nurse profile view.
*   **Booking Flow**: Implement the multi-step service booking process.
*   **Backend Integration**: Connect the application to Firebase for authentication, data storage (Cloud Firestore), and other services.
