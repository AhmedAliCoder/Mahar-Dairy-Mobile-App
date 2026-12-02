import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/repositories/chat_repository.dart';
import 'package:mahar_dairy_farm/utils/network/connection_monitor.dart';

class OfflineSyncService {
  OfflineSyncService({
    required ConnectionMonitor connectionMonitor,
    ChatRepository? chatRepository,
    AnimalRepository? animalRepository,
  }) : _connectionMonitor = connectionMonitor,
       _chatRepository = chatRepository ?? ChatRepository.instance,
       _animalRepository = animalRepository ?? AnimalRepository.instance;

  final ConnectionMonitor _connectionMonitor;
  final ChatRepository _chatRepository;
  final AnimalRepository _animalRepository;
  bool _isSyncing = false;

  Future<void> syncPendingChanges() async {
    if (_isSyncing || !_connectionMonitor.isBackendAvailable) return;
    _isSyncing = true;
    try {
      final pendingMessages = await _chatRepository.pendingMessageCount();
      final pendingAnimals =
          await _animalRepository.pendingOfflineAnimalDraftCount();
      final pending = pendingMessages + pendingAnimals;
      if (pending == 0) {
        _connectionMonitor.setSyncStatus(
          status: SyncStatus.idle,
          pendingOperations: 0,
        );
        return;
      }

      _connectionMonitor.setSyncStatus(
        status: SyncStatus.syncing,
        pendingOperations: pending,
      );
      final remainingMessages = await _chatRepository.syncPendingMessages();
      final remainingAnimals =
          await _animalRepository.syncPendingAnimalDrafts();
      final remaining = remainingMessages + remainingAnimals;
      final failed =
          await _chatRepository.hasFailedPendingMessages() ||
          await _animalRepository.hasFailedOfflineAnimalDrafts();
      _connectionMonitor.setSyncStatus(
        status:
            failed
                ? SyncStatus.failed
                : remaining > 0
                ? SyncStatus.pending
                : SyncStatus.idle,
        pendingOperations: remaining,
      );
    } catch (error) {
      if (kDebugMode) debugPrint('Offline synchronization failed: $error');
      int pending = 0;
      try {
        pending =
            await _chatRepository.pendingMessageCount() +
            await _animalRepository.pendingOfflineAnimalDraftCount();
      } catch (countError) {
        if (kDebugMode) {
          debugPrint('Unable to count pending offline changes: $countError');
        }
      }
      _connectionMonitor.setSyncStatus(
        status: SyncStatus.failed,
        pendingOperations: pending,
      );
    } finally {
      _isSyncing = false;
    }
  }
}
