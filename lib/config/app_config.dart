class AppConfig {
  static const String appName = 'Barberia Atlas Pro';
  static const String barberEmail = 'dano.alexper@gmail.com';
  static const String barberDisplayName = 'Dano Alexper';

  // Use --dart-define to override these values in production builds.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://lbjbrisucxkjaqfraotm.supabase.co',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_5P3OUWFr66wukPpPrSuLwQ_oOmMCIjY',
  );

  static const String googleApiKey = String.fromEnvironment(
    'GOOGLE_API_KEY',
    defaultValue: 'AIzaSyAcvy_JIRLtC7voFdkRIOS9lToclE4oQ_Y',
  );

  static const String calendarId = 'primary';
  static const Duration notificationLeadTime = Duration(minutes: 45);

  // Example: barberia-demo://reset
  static const String passwordResetRedirectUrl = String.fromEnvironment(
    'SUPABASE_RESET_REDIRECT',
    defaultValue: 'barberia-demo://reset',
  );
}
