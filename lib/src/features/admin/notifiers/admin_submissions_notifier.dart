import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../data/restaurant_submission_store.dart';
import '../../../utils/app_exception.dart';

/// State for the submissions list, including selection and search.
class AdminSubmissionsState {
  const AdminSubmissionsState({
    this.submissions = const [],
    this.isLoading = true,
    this.selectedIds = const {},
    this.searchQuery = '',
    this.highlightedSubmission,
    this.error,
  });

  final List<RestaurantSubmission> submissions;
  final bool isLoading;
  final Set<String> selectedIds;
  final String searchQuery;
  final RestaurantSubmission? highlightedSubmission;
  final String? error;

  AdminSubmissionsState copyWith({
    List<RestaurantSubmission>? submissions,
    bool? isLoading,
    Set<String>? selectedIds,
    String? searchQuery,
    RestaurantSubmission? Function()? highlightedSubmission,
    String? Function()? error,
  }) {
    return AdminSubmissionsState(
      submissions: submissions ?? this.submissions,
      isLoading: isLoading ?? this.isLoading,
      selectedIds: selectedIds ?? this.selectedIds,
      searchQuery: searchQuery ?? this.searchQuery,
      highlightedSubmission: highlightedSubmission != null
          ? highlightedSubmission()
          : this.highlightedSubmission,
      error: error != null ? error() : this.error,
    );
  }

  List<RestaurantSubmission> get filtered {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return submissions;
    return submissions.where((s) =>
        s.restaurant.toLowerCase().contains(q) ||
        s.city.toLowerCase().contains(q) ||
        s.category.toLowerCase().contains(q) ||
        s.status.toLowerCase().contains(q),
    ).toList();
  }

  List<RestaurantSubmission> get selectedSubmissions {
    return submissions
        .where((s) => selectedIds.contains(stableKey(s)))
        .toList();
  }

  bool isSelected(RestaurantSubmission s) =>
      selectedIds.contains(stableKey(s));

  bool get hasSelection => selectedIds.isNotEmpty;

  static String stableKey(RestaurantSubmission s) => s.id.isNotEmpty
      ? s.id
      : '${s.restaurant}_${s.city}_${s.createdAt.toIso8601String()}';
}

final adminSubmissionsNotifierProvider = NotifierProvider<
    AdminSubmissionsNotifier, AdminSubmissionsState>(
  AdminSubmissionsNotifier.new,
);

class AdminSubmissionsNotifier extends Notifier<AdminSubmissionsState> {
  @override
  AdminSubmissionsState build() => const AdminSubmissionsState();

  /// Load submissions from the backend.
  Future<void> load() async {
    state = state.copyWith(isLoading: true, error: () => null);
    try {
      ref.invalidate(adminSubmissionsProvider);
      final list = await ref.read(adminSubmissionsProvider.future);
      final highlighted = _resolveHighlighted(list, state.highlightedSubmission);
      state = state.copyWith(
        submissions: list,
        isLoading: false,
        selectedIds: {},
        highlightedSubmission: () => highlighted,
      );
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, error: () => e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: () => e.toString());
    }
  }

  /// Approve a single submission.
  Future<void> approve(RestaurantSubmission submission) async {
    await ref
        .read(adminPanelActionsProvider.notifier)
        .approveSubmission(submission);
    await load();
  }

  /// Reject a single submission with an optional note.
  Future<void> reject(RestaurantSubmission submission, {String note = ''}) async {
    await ref
        .read(adminPanelActionsProvider.notifier)
        .rejectSubmission(submission, note: note);
    await load();
  }

  /// Bulk approve all selected pending submissions.
  Future<int> approveSelected() async {
    final pending = state.selectedSubmissions
        .where((s) => s.status != 'approved')
        .toList();
    if (pending.isEmpty) return 0;
    await Future.wait(
      pending.map((s) =>
          ref.read(adminPanelActionsProvider.notifier).approveSubmission(s)),
    );
    clearSelection();
    await load();
    return pending.length;
  }

  /// Bulk reject all selected non-rejected submissions.
  Future<int> rejectSelected() async {
    final pending = state.selectedSubmissions
        .where((s) => s.status != 'rejected')
        .toList();
    if (pending.isEmpty) return 0;
    await Future.wait(
      pending.map((s) =>
          ref.read(adminPanelActionsProvider.notifier).rejectSubmission(s)),
    );
    clearSelection();
    await load();
    return pending.length;
  }

  void setHighlighted(RestaurantSubmission? s) {
    state = state.copyWith(highlightedSubmission: () => s);
  }

  void toggleSelected(RestaurantSubmission s, bool selected) {
    final key = AdminSubmissionsState.stableKey(s);
    final next = Set<String>.from(state.selectedIds);
    if (selected) {
      next.add(key);
    } else {
      next.remove(key);
    }
    state = state.copyWith(selectedIds: next);
  }

  void toggleAllFiltered() {
    final filtered = state.filtered;
    final allSelected = filtered.every((s) =>
        state.selectedIds.contains(AdminSubmissionsState.stableKey(s)));
    final next = Set<String>.from(state.selectedIds);
    for (final s in filtered) {
      final key = AdminSubmissionsState.stableKey(s);
      if (allSelected) {
        next.remove(key);
      } else {
        next.add(key);
      }
    }
    state = state.copyWith(selectedIds: next);
  }

  void clearSelection() {
    state = state.copyWith(selectedIds: {});
  }

  void setSearch(String query) {
    state = state.copyWith(searchQuery: query);
  }

  // ---------------------------------------------------------------------------

  RestaurantSubmission? _resolveHighlighted(
    List<RestaurantSubmission> list,
    RestaurantSubmission? previous,
  ) {
    if (list.isEmpty) return null;
    if (previous == null) return list.first;
    for (final s in list) {
      if (s.createdAt == previous.createdAt) return s;
    }
    return list.first;
  }
}
