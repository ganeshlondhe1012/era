import '../models/memory.dart';
import '../repository/local_repository.dart';

class MemoryService {
  final LocalMemoryRepository _repository = LocalMemoryRepository();

  List<Memory> _memories = [];

  List<Memory> get memories => List.unmodifiable(_memories);

  Future<void> initialize() async {
    _memories = await _repository.load();
  }

  /// Saves new facts. A person can like many things, so likes are all kept.
  /// For the other facts the newest value replaces the old one.
  Future<void> addMemories(List<Memory> newMemories) async {
    if (newMemories.isEmpty) return;

    for (final memory in newMemories) {
      _memories.removeWhere(
        (old) =>
            old.key == memory.key &&
            (old.key != 'Likes' || old.value == memory.value),
      );
      _memories.add(memory);
    }

    await _repository.save(_memories);
  }

  Future<void> clear() async {
    _memories.clear();
    await _repository.clear();
  }
}
