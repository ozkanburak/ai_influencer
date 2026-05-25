/// Video oluşturma kredi hesaplayıcı.
///
/// Base: 50 kredi (4s, 540p, ses kapalı)
/// Süre: her ek 4 saniye +15 kredi
/// Kalite: 720p → +10, 1080p → +25
/// Ses: açık → +10
class VideoCreditCalculator {
  const VideoCreditCalculator._();

  /// Minimum kredi (4s, 540p, ses kapalı)
  static const int baseCost = 50;

  /// Süre başına ek maliyet (4 saniyelik blok başına)
  static const int costPerDurationBlock = 15;

  /// Kalite ek maliyetleri
  static const Map<int, int> qualityCost = {
    540: 0,
    720: 10,
    1080: 25,
  };

  /// Ses ek maliyeti
  static const int audioCost = 10;

  /// Toplam kredi hesapla.
  ///
  /// [duration] : 4–16 saniye
  /// [resolution] : 540, 720, 1080
  /// [audio] : ses açık/kapalı
  static int calculate({
    required int duration,
    required int resolution,
    required bool audio,
  }) {
    // Süre bloğu: 4s = 0 ek, 8s = 1 ek, 12s = 2 ek, 16s = 3 ek
    final durationBlocks = ((duration - 4) / 4).clamp(0, 3).toInt();
    final durationCost = durationBlocks * costPerDurationBlock;

    final quality = qualityCost[resolution] ?? 0;
    final sound = audio ? audioCost : 0;

    return baseCost + durationCost + quality + sound;
  }

  /// İnsan okunabilir kredi açıklaması
  static String breakdown({
    required int duration,
    required int resolution,
    required bool audio,
  }) {
    final parts = <String>['Base: $baseCost'];

    final durationBlocks = ((duration - 4) / 4).clamp(0, 3).toInt();
    if (durationBlocks > 0) {
      parts.add('Duration +${durationBlocks * costPerDurationBlock}');
    }

    final quality = qualityCost[resolution] ?? 0;
    if (quality > 0) {
      parts.add('${resolution}p +$quality');
    }

    if (audio) {
      parts.add('Audio +$audioCost');
    }

    final total = calculate(
      duration: duration,
      resolution: resolution,
      audio: audio,
    );
    parts.add('= $total');
    return parts.join(' · ');
  }
}
