/// إعدادات البناء. القيم بتتغير بـ --dart-define، فالكود نفسه يشتغل على
/// مشروع تجريبي أو على مشروع الإنتاج.
class AppConfig {
  AppConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://kcflbapeptqeqfbpttcd.supabase.co',
  );

  /// المفتاح العام (publishable) لمشروع سوبابيز. آمن إنه يتحط في التطبيق.
  static const String supabaseKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_BMoO80qwoOzTt18sOSxB3w_zaXuZ_yX',
  );

  /// بيانات الموقع (مباريات، جداول، أخبار مولّدة) — ملف واحد بيتولد من الموقع.
  static const String dataUrl = String.fromEnvironment(
    'DATA_URL',
    defaultValue: 'https://khedmetak-eg.github.io/livekora-app/data.json',
  );

  static const String siteUrl = 'https://khedmetak-eg.github.io/livekora/';

  static const String releasesUrl =
      'https://github.com/khedmetak-eg/livekora-app/releases/latest';

  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '1.0.0',
  );

  /// صاحب الموقع — نفس الحساب اللي بيكتب بيه في أدمن الموقع.
  static const String ownerEmail = 'amre4036@gmail.com';
}
