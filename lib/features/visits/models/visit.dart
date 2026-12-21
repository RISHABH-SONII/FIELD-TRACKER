/// Possible outcomes recorded for a shop visit.
enum VisitOutcome {
  interested('Interested'),
  notInterested('Not Interested'),
  followUpRequired('Follow-up Required'),
  orderPlaced('Order Placed'),
  shopClosed('Shop Closed'),
  other('Other');

  const VisitOutcome(this.label);

  /// Human-readable label displayed in UI and stored in SQLite.
  final String label;

  /// Parses a stored string back into [VisitOutcome], defaulting to [other].
  static VisitOutcome fromValue(String value) {
    return VisitOutcome.values.firstWhere(
      (outcome) => outcome.name == value || outcome.label == value,
      orElse: () => VisitOutcome.other,
    );
  }
}

/// Synchronization lifecycle states for a locally persisted visit.
enum SyncStatus {
  pending('pending', 'Pending'),
  syncing('syncing', 'Syncing'),
  synced('synced', 'Synced'),
  failed('failed', 'Failed');

  const SyncStatus(this.storageValue, this.label);

  /// Value persisted in SQLite.
  final String storageValue;

  /// Human-readable label shown in UI badges.
  final String label;

  /// Parses a stored string back into [SyncStatus], defaulting to [pending].
  static SyncStatus fromValue(String value) {
    return SyncStatus.values.firstWhere(
      (status) => status.storageValue == value || status.name == value,
      orElse: () => SyncStatus.pending,
    );
  }
}

/// Domain model representing a field agent's shop visit.
class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    this.note,
    this.photoPath,
    required this.createdAt,
    this.updatedAt,
    required this.syncStatus,
    this.syncAttempts = 0,
    this.lastSyncAttempt,
    this.syncedAt,
    this.lastSyncError,
  });

  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String? note;
  final String? photoPath;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final SyncStatus syncStatus;
  final int syncAttempts;
  final DateTime? lastSyncAttempt;
  final DateTime? syncedAt;
  final String? lastSyncError;

  bool get hasPhoto => photoPath != null && photoPath!.trim().isNotEmpty;
  bool get hasNote => note != null && note!.trim().isNotEmpty;
  bool get canRetry =>
      syncStatus == SyncStatus.failed || syncStatus == SyncStatus.pending;

  Visit copyWith({
    String? id,
    String? shopName,
    VisitOutcome? outcome,
    String? note,
    bool clearNote = false,
    String? photoPath,
    bool clearPhotoPath = false,
    DateTime? createdAt,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
    int? syncAttempts,
    DateTime? lastSyncAttempt,
    bool clearLastSyncAttempt = false,
    DateTime? syncedAt,
    bool clearSyncedAt = false,
    String? lastSyncError,
    bool clearLastSyncError = false,
  }) {
    return Visit(
      id: id ?? this.id,
      shopName: shopName ?? this.shopName,
      outcome: outcome ?? this.outcome,
      note: clearNote ? null : (note ?? this.note),
      photoPath: clearPhotoPath ? null : (photoPath ?? this.photoPath),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      syncAttempts: syncAttempts ?? this.syncAttempts,
      lastSyncAttempt: clearLastSyncAttempt
          ? null
          : (lastSyncAttempt ?? this.lastSyncAttempt),
      syncedAt: clearSyncedAt ? null : (syncedAt ?? this.syncedAt),
      lastSyncError: clearLastSyncError
          ? null
          : (lastSyncError ?? this.lastSyncError),
    );
  }

  /// Serializes this visit into a SQLite-compatible map.
  /// Dates are stored in UTC ISO-8601 format so lexicographical range queries work reliably.
  Map<String, Object?> toMap() {
    return {
      'id': id,
      'shop_name': shopName,
      'outcome': outcome.label,
      'note': note,
      'photo_path': photoPath,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt?.toUtc().toIso8601String(),
      'sync_status': syncStatus.storageValue,
      'sync_attempts': syncAttempts,
      'last_sync_attempt': lastSyncAttempt?.toUtc().toIso8601String(),
      'synced_at': syncedAt?.toUtc().toIso8601String(),
      'last_sync_error': lastSyncError,
    };
  }

  /// Serializes this visit for mock API upload payloads.
  Map<String, Object?> toApiPayload() {
    return {
      'id': id,
      'shop_name': shopName,
      'outcome': outcome.label,
      'note': note,
      'has_photo': hasPhoto,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  /// Reconstructs a [Visit] from a SQLite row map.
  factory Visit.fromMap(Map<String, Object?> map) {
    return Visit(
      id: map['id'] as String,
      shopName: map['shop_name'] as String,
      outcome: VisitOutcome.fromValue(map['outcome'] as String),
      note: map['note'] as String?,
      photoPath: map['photo_path'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      updatedAt: _parseNullableDate(map['updated_at'] as String?),
      syncStatus: SyncStatus.fromValue(map['sync_status'] as String),
      syncAttempts: (map['sync_attempts'] as int?) ?? 0,
      lastSyncAttempt: _parseNullableDate(map['last_sync_attempt'] as String?),
      syncedAt: _parseNullableDate(map['synced_at'] as String?),
      lastSyncError: map['last_sync_error'] as String?,
    );
  }

  static DateTime? _parseNullableDate(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return DateTime.parse(raw).toLocal();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Visit &&
        other.id == id &&
        other.shopName == shopName &&
        other.outcome == outcome &&
        other.note == note &&
        other.photoPath == photoPath &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.syncStatus == syncStatus &&
        other.syncAttempts == syncAttempts &&
        other.lastSyncAttempt == lastSyncAttempt &&
        other.syncedAt == syncedAt &&
        other.lastSyncError == lastSyncError;
  }

  @override
  int get hashCode => Object.hash(
    id,
    shopName,
    outcome,
    note,
    photoPath,
    createdAt,
    updatedAt,
    syncStatus,
    syncAttempts,
    lastSyncAttempt,
    syncedAt,
    lastSyncError,
  );
}
