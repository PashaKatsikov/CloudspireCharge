/// Paths to the illustrated assets, trimmed by `tool/trim_art.py`.
abstract final class Art {
  static const String logo = 'assets/Game_Name.webp';
  static const String icon = 'assets/Icon.png';

  static const String heaven =
      'assets/art/olympus_heaven_background_asset.webp';
  static const String throneHall =
      'assets/art/olympus_throne_hall_background_asset.webp';
  static const String temple = 'assets/art/olympus_temple_asset.webp';
  static const String column = 'assets/art/greek_column_asset.webp';
  static const String cloud = 'assets/art/cloud_asset.webp';
  static const String rays = 'assets/art/divine_light_rays_asset.webp';
  static const String shard = 'assets/art/lightning_shard_asset.webp';
  static const String bolt = 'assets/art/zeus_lightning_asset.webp';
  static const String seal = 'assets/art/olympus_seal_asset.webp';
  static const String wreath = 'assets/art/laurel_wreath_asset.webp';
  static const String scroll = 'assets/art/prophecy_scroll_asset.webp';
  static const String zeus = 'assets/art/zeus_character_asset.webp';

  /// Warmed up on the splash so the first frame of the game is complete.
  static const List<String> preload = <String>[
    logo,
    icon,
    heaven,
    temple,
    cloud,
    rays,
    shard,
    bolt,
    zeus,
  ];
}
