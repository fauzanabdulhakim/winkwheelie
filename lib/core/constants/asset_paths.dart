/// Kumpulan jalur aset lokal aplikasi yang sudah dioptimasi dan aman hak cipta.
///
/// Seluruh nama berkas menggunakan konvensi `snake_case` ASCII agar kompatibel
/// penuh dengan Android dan iOS.
abstract final class AssetPaths {
  // Sprite latar & foreground parallax (prefix `assets/images/` dikelola Flame)
  static const String backgroundRoad = 'bg_road.png';
  static const String backgroundRoadForeground = 'bg_road_foreground.png';

  // 6 frame animasi karakter pesepeda (4 gowes + lompat + mendarat)
  static const String cyclistPedal1 = 'cyclist_pedal_1.png';
  static const String cyclistPedal2 = 'cyclist_pedal_2.png';
  static const String cyclistPedal3 = 'cyclist_pedal_3.png';
  static const String cyclistPedal4 = 'cyclist_pedal_4.png';
  static const String cyclistJump = 'cyclist_jump.png';
  static const String cyclistLand = 'cyclist_land.png';

  // 4 aset rintangan proporsional aman hak cipta
  static const String obstacleWoodenBox = 'obstacle_wooden_box.png';
  static const String obstacleBanana = 'obstacle_banana.png';
  static const String obstacleTrafficCone = 'obstacle_traffic_cone.png';
  static const String obstacleRoadSpikes = 'obstacle_road_spikes.png';

  // Aset audio BGM & SFX (prefix `assets/` otomatis ditambahkan oleh AssetSource audioplayers)
  static const String bgmArcade = 'audio/bgm_arcade.wav';
  static const String sfxJump = 'audio/sfx_jump.wav';
  static const String sfxLand = 'audio/sfx_land.wav';
  static const String sfxScore = 'audio/sfx_score.wav';
  static const String sfxGameOver = 'audio/sfx_gameover.wav';
  static const String sfxNewRecord = 'audio/sfx_new_record.wav';
  static const String sfxButton = 'audio/sfx_button.wav';

  /// Daftar seluruh aset gambar yang perlu dipramuat oleh Flame Engine.
  static const List<String> allGameSprites = <String>[
    backgroundRoad,
    backgroundRoadForeground,
    cyclistPedal1,
    cyclistPedal2,
    cyclistPedal3,
    cyclistPedal4,
    cyclistJump,
    cyclistLand,
    obstacleWoodenBox,
    obstacleBanana,
    obstacleTrafficCone,
    obstacleRoadSpikes,
  ];
}
