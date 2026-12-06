import '../../core/constants/asset_paths.dart';

/// Jenis rintangan yang muncul secara acak dan proporsional (bebas distorsi aspek rasio).
enum ObstacleType {
  woodenBox(
    assetPath: AssetPaths.obstacleWoodenBox,
    displayName: 'Peti Kayu',
    width: 82.0,
    height: 82.0,
  ),
  banana(
    assetPath: AssetPaths.obstacleBanana,
    displayName: 'Kulit Pisang',
    width: 94.0,
    height: 48.0,
  ),
  trafficCone(
    assetPath: AssetPaths.obstacleTrafficCone,
    displayName: 'Kerucut Jalan',
    width: 78.0,
    height: 86.0,
  ),
  roadSpikes(
    assetPath: AssetPaths.obstacleRoadSpikes,
    displayName: 'Paku Jalanan',
    width: 96.0,
    height: 70.0,
  );

  const ObstacleType({
    required this.assetPath,
    required this.displayName,
    required this.width,
    required this.height,
  });

  final String assetPath;
  final String displayName;
  final double width;
  final double height;
}
