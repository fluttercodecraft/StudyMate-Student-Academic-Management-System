/// Public client configuration. The publishable key is designed for client apps;
/// never place a Supabase service-role/secret key in this file or build defines.
class SupabaseConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://iabghehjetpnwfiyjedv.supabase.co',
  );

  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_jhdLXIRlASsR9z07D-rEtQ_ZBMNgqS7',
  );
}
