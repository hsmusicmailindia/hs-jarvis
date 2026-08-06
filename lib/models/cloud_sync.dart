enum CloudSyncStatus { localOnly, pending, syncing, synced, restoring, error }

extension CloudSyncStatusData on CloudSyncStatus {
  String get label {
    return switch (this) {
      CloudSyncStatus.localOnly => 'Saved on this device',
      CloudSyncStatus.pending => 'Backup ready to sync',
      CloudSyncStatus.syncing => 'Syncing securely',
      CloudSyncStatus.synced => 'Cloud backup up to date',
      CloudSyncStatus.restoring => 'Restoring cloud data',
      CloudSyncStatus.error => 'Sync needs attention',
    };
  }
}

class SyncActionResult {
  const SyncActionResult({
    required this.success,
    required this.message,
    this.requiresDecision = false,
  });

  final bool success;
  final String message;
  final bool requiresDecision;
}
