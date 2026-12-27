import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/wheel_of_life.dart';
import '../repositories/wheel_of_life_repository.dart';

final wheelOfLifeRepositoryProvider = Provider<WheelOfLifeRepository>((ref) {
  return WheelOfLifeRepository();
});

final wheelSnapshotsProvider = FutureProvider<List<WheelSnapshot>>((ref) async {
  return ref.watch(wheelOfLifeRepositoryProvider).getSnapshots();
});

final latestWheelSnapshotProvider = FutureProvider<WheelSnapshot?>((ref) async {
  return ref.watch(wheelOfLifeRepositoryProvider).getLatestSnapshot();
});
