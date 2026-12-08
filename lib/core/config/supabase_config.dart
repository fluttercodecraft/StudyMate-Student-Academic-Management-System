import 'package:flutter_dotenv/flutter_dotenv.dart';

class SupabaseConfig {
  static const String _defaultUrl = 'https://iabghehjetpnwfiyjedv.supabase.co';
  static const String _defaultAnonKey =
      'sb_publishable_jhdLXIRlASsR9z07D-rEtQ_ZBMNgqS7';

  static String get supabaseUrl {
    return dotenv.env['SUPABASE_URL'] ??
        dotenv.env['Supabase_url'] ??
        _defaultUrl;
  }

  static String get supabasePublishableKey {
    return dotenv.env['SUPABASE_PUBLISHABLE_KEY'] ??
        dotenv.env['SUPABASE_ANON_KEY'] ??
        dotenv.env['Supabase_key'] ??
        _defaultAnonKey;
  }

  static String get supabaseAnonKey => supabasePublishableKey;
}
