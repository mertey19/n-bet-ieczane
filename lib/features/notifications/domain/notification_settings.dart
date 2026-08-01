/// Kullanıcının bildirim tercihleri.
///
/// MVP'de bildirim gönderimi aktif değildir; tercih altyapısı hazırdır ve
/// push sağlayıcısı (ör. FCM) eklendiğinde doğrudan kullanılır.
class NotificationSettings {
  const NotificationSettings({
    this.dutyChangesInFavoriteRegion = false,
    this.dataUpdates = false,
    this.criticalAnnouncements = true,
  });

  /// Favori bölgede nöbetçi eczane değiştiğinde bildir.
  final bool dutyChangesInFavoriteRegion;

  /// Veri güncellendiğinde bildir.
  final bool dataUpdates;

  /// Kritik sistem duyuruları.
  final bool criticalAnnouncements;

  NotificationSettings copyWith({
    bool? dutyChangesInFavoriteRegion,
    bool? dataUpdates,
    bool? criticalAnnouncements,
  }) {
    return NotificationSettings(
      dutyChangesInFavoriteRegion:
          dutyChangesInFavoriteRegion ?? this.dutyChangesInFavoriteRegion,
      dataUpdates: dataUpdates ?? this.dataUpdates,
      criticalAnnouncements:
          criticalAnnouncements ?? this.criticalAnnouncements,
    );
  }

  Map<String, Object?> toJson() => {
    'dutyChangesInFavoriteRegion': dutyChangesInFavoriteRegion,
    'dataUpdates': dataUpdates,
    'criticalAnnouncements': criticalAnnouncements,
  };

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      dutyChangesInFavoriteRegion:
          json['dutyChangesInFavoriteRegion'] as bool? ?? false,
      dataUpdates: json['dataUpdates'] as bool? ?? false,
      criticalAnnouncements: json['criticalAnnouncements'] as bool? ?? true,
    );
  }
}
