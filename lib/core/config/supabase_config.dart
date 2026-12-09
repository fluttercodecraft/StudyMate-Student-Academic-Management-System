class SupabaseConfig {
  static const String _defaultUrl =
      'https://iabghehjetpnwfiyjedv.supabase.co';
  // Publishable keys are intended for client applications. Never put a
  // Supabase service_role or secret key in a Flutter app.
  static const String _defaultPublishableKey =
      'sb_publishable_jhdLXIRlASsR9z07D-rEtQ_ZBMNgqS7';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: _defaultUrl,
  );

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: _defaultPublishableKey,
  );

  static const String supabaseAnonKey = supabasePublishableKey;
}
