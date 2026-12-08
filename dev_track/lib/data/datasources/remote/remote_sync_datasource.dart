/// Cloud-synchronization boundary designed for future remote backends.
/// DevTrack currently operates 100% offline via [NoOpRemoteSyncDataSource].
abstract class RemoteSyncDataSource {
  bool get isEnabled;
  Future<void> pushPendingChanges();
  Future<void> pullRemoteChanges();
}

class NoOpRemoteSyncDataSource implements RemoteSyncDataSource {
  const NoOpRemoteSyncDataSource();

  @override
  bool get isEnabled => false;

  @override
  Future<void> pushPendingChanges() async {}

  @override
  Future<void> pullRemoteChanges() async {}
}
