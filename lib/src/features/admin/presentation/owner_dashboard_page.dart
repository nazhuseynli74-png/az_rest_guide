import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../data/restaurant_submission_store.dart';
import '../../../localization/app_localizations.dart';
import '../../../models/campaign.dart';
import '../../../models/menu_item.dart';
import '../../../models/reservation_record.dart';
import '../../../models/review.dart';
import '../../../models/restaurant.dart';
import '../../../theme/app_design_system.dart';
import '../../../utils/app_exception.dart';
import 'owner_dashboard/owner_add_restaurant_tab.dart';
import 'owner_dashboard/owner_dashboard_controller.dart';
import 'owner_dashboard/owner_dashboard_constants.dart';
import 'owner_dashboard/owner_manage_tab.dart';
import 'owner_dashboard/owner_overview_tab.dart';
import 'owner_dashboard/widgets/dashboard_primitives.dart';

class OwnerDashboardPage extends ConsumerStatefulWidget {
  const OwnerDashboardPage({super.key, this.initialCity});

  final String? initialCity;

  @override
  ConsumerState<OwnerDashboardPage> createState() => _OwnerDashboardPageState();
}

class _OwnerDashboardPageState extends ConsumerState<OwnerDashboardPage> {
  final _reviewReplyController = TextEditingController();

  @override
  void dispose() {
    _reviewReplyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final roleAsync = ref.watch(currentUserRoleProvider);
    return roleAsync.when(
      loading: () => Scaffold(
        backgroundColor: AppDesignSystem.background,
        appBar: AppBar(title: Text(loc.translate('ownerDashboardTitle'))),
        body: const DashboardLoadingView(),
      ),
      error: (error, _) => Scaffold(
        backgroundColor: AppDesignSystem.background,
        appBar: AppBar(title: Text(loc.translate('ownerDashboardTitle'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  appErrorMessage(error),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (currentRole) {
        if (currentRole == AppUserRole.guest) {
          return Scaffold(
            backgroundColor: AppDesignSystem.background,
            appBar: AppBar(title: Text(loc.translate('ownerDashboardTitle'))),
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: EmptyStateCard(
                  icon: Icons.lock_outline,
                  title: loc.translate('ownerAccessDenied'),
                  subtitle: loc.translate('authToggleToSignIn'),
                  tone: StatusBadgeTone.warning,
                ),
              ),
            ),
          );
        }

        final dashboardAsync = ref.watch(ownerDashboardControllerProvider);
        final runningActions = ref.watch(ownerActionStatusProvider);
        return dashboardAsync.when(
          loading: () => Scaffold(
            backgroundColor: AppDesignSystem.background,
            appBar: AppBar(title: Text(loc.translate('ownerDashboardTitle'))),
            body: const DashboardLoadingView(),
          ),
          error: (error, _) => Scaffold(
            backgroundColor: AppDesignSystem.background,
            appBar: AppBar(title: Text(loc.translate('ownerDashboardTitle'))),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      appErrorMessage(error),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => ref
                          .read(ownerDashboardControllerProvider.notifier)
                          .refresh(),
                      child: Text(loc.translate('ownerRetry')),
                    ),
                  ],
                ),
              ),
            ),
          ),
          data: (dashboard) {
            final authUser = ref.watch(authServiceProvider).currentUser;
            final restaurant = dashboard.selectedRestaurant;
            final canManageSelectedRestaurant = currentRole == AppUserRole.admin ||
                (currentRole == AppUserRole.owner &&
                    restaurant != null &&
                    restaurant.ownerId.isNotEmpty &&
                    restaurant.ownerId == authUser?.uid);

            final initialTabIndex = dashboard.restaurants.isEmpty ? 1 : 0;
            return DefaultTabController(
              initialIndex: initialTabIndex,
              length: 3,
              child: Scaffold(
                backgroundColor: AppDesignSystem.background,
                appBar: AppBar(
                  title: Text(loc.translate('ownerDashboardTitle')),
                  bottom: TabBar(
                    tabs: [
                      Tab(text: loc.translate('ownerTabOverview')),
                      Tab(text: loc.translate('ownerTabAdd')),
                      Tab(text: loc.translate('ownerTabManage')),
                    ],
                  ),
                ),
                body: Stack(
                  children: [
                    TabBarView(
                      children: [
                        OwnerOverviewTab(
                          restaurants: dashboard.restaurants,
                          selectedRestaurant: restaurant,
                          metrics: dashboard.metrics,
                          recentReservations: dashboard.recentReservations,
                          reviews: dashboard.selectedRestaurantReviews,
                          fcmToken: dashboard.fcmToken,
                          userRole: currentRole,
                          canManageSelectedRestaurant: canManageSelectedRestaurant,
                          reservationDisplayCount: dashboard.reservationDisplayCount,
                          hasMoreReservations: dashboard.hasMoreReservations,
                          paymentHistoryAsync: ref.watch(paymentHistoryProvider),
                          supportTicketsAsync: ref.watch(supportTicketsProvider),
                          isUpdatingReservationStatus:
                              runningActions.contains(
                                OwnerDashboardActionKeys.reservationStatus,
                              ),
                          onRestaurantChanged: _handleRestaurantChanged,
                          onUpdateReservationStatus: _updateReservationStatus,
                          onLoadMoreReservations: () => ref
                              .read(ownerDashboardControllerProvider.notifier)
                              .loadMoreReservations(),
                        ),
                        OwnerAddRestaurantTab(
                          initialCity: widget.initialCity,
                          recentSubmissions: dashboard.recentSubmissions,
                          fcmToken: dashboard.fcmToken,
                          isSubmitting: runningActions.contains(
                            OwnerDashboardActionKeys.submitOwner,
                          ),
                          onSubmit: _submitOwnerRestaurant,
                        ),
                        OwnerManageTab(
                          restaurants: dashboard.restaurants,
                          selectedRestaurant: restaurant,
                          onRestaurantChanged: _handleRestaurantChanged,
                          draftMenu: dashboard.draftMenu,
                          draftImages: dashboard.draftImages,
                          draftAvailability: dashboard.draftAvailability,
                          reviews: dashboard.selectedRestaurantReviews,
                          isLoadingReviews: dashboard.isLoadingSelectedReviews,
                          isCampaignHappyHour: dashboard.isCampaignHappyHour,
                          isCreatingCampaign: runningActions.contains(
                            OwnerDashboardActionKeys.campaignCreate,
                          ),
                          isDeletingCampaign: runningActions.contains(
                            OwnerDashboardActionKeys.campaignDelete,
                          ),
                          isUpdatingMenu: runningActions.contains(
                            OwnerDashboardActionKeys.updateMenu,
                          ),
                          isUpdatingImages: runningActions.contains(
                            OwnerDashboardActionKeys.updateImages,
                          ),
                          isUpdatingPrice: runningActions.contains(
                            OwnerDashboardActionKeys.updatePrice,
                          ),
                          isUpdatingAvailability: runningActions.contains(
                            OwnerDashboardActionKeys.updateAvailability,
                          ),
                          isUpdatingReviewReply: runningActions.contains(
                            OwnerDashboardActionKeys.reviewReply,
                          ),
                          canManageSelectedRestaurant: canManageSelectedRestaurant,
                          onCampaignHappyHourChanged: (value) {
                            ref
                                .read(ownerDashboardControllerProvider.notifier)
                                .setCampaignHappyHour(value);
                          },
                          onCreateCampaign: _createCampaign,
                          onDeleteCampaign: _deleteCampaign,
                          onAddMenuItem: _addDraftMenuItem,
                          onSubmitMenu: _updateMenu,
                          onAddImage: _addDraftImage,
                          onSubmitImages: _updateImages,
                          onClearDraftMenu: () => ref
                              .read(ownerDashboardControllerProvider.notifier)
                              .clearDraftMenu(),
                          onRemoveDraftMenuItem: (item) => ref
                              .read(ownerDashboardControllerProvider.notifier)
                              .removeDraftMenuItem(item),
                          onRemoveDraftImage: (url) => ref
                              .read(ownerDashboardControllerProvider.notifier)
                              .removeDraftImage(url),
                          onAvailabilityChanged: (slot, enabled) => ref
                              .read(ownerDashboardControllerProvider.notifier)
                              .updateAvailabilitySlot(slot, enabled),
                          onUpdatePrice: _updatePriceRange,
                          onUpdateAvailability: _updateAvailability,
                          onEditReviewReply: _editReviewReply,
                        ),
                      ],
                    ),
                    if (dashboard.isRefreshing)
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: LinearProgressIndicator(minHeight: 2),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _handleRestaurantChanged(Restaurant? restaurant) async {
    await ref
        .read(ownerDashboardControllerProvider.notifier)
        .selectRestaurant(restaurant);
  }

  void _showMessage(String message, {bool success = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  Future<bool> _runAction({
    required Future<String?> Function() action,
    String? successMessage,
  }) async {
    try {
      final message = await action();
      if (!mounted) return false;
      final resolvedMessage = message ?? successMessage;
      if (resolvedMessage != null && resolvedMessage.isNotEmpty) {
        _showMessage(resolvedMessage);
      }
      return true;
    } on AppException catch (error) {
      if (!mounted) return false;
      _showMessage(error.message, success: false);
    } catch (error) {
      if (!mounted) return false;
      _showMessage(appErrorMessage(error), success: false);
    }
    return false;
  }

  Future<bool> _submitOwnerRestaurant({
    required String city,
    required String restaurant,
    required String category,
    required String address,
    required String phone,
    required String email,
  }) async {
    final submission = RestaurantSubmission(
      restaurant: restaurant,
      city: city,
      category: category,
      phone: phone,
      email: email,
      address: address,
      openingTime: '09:00',
      closingTime: '23:00',
      qrMenuUrl: '',
      createdAt: DateTime.now(),
    );

    final submitted = await _runAction(
      action: () => ref
          .read(ownerDashboardControllerProvider.notifier)
          .submitOwnerRestaurant(submission),
      successMessage:
          AppLocalizations.of(context)!.translate('ownerRestaurantUpdated'),
    );
    if (submitted && mounted) {
      DefaultTabController.maybeOf(context)?.animateTo(2);
    }
    return submitted;
  }

  Future<bool> _addDraftMenuItem({
    required String name,
    required String description,
    required double price,
  }) async {
    final dashboard = ref.read(ownerDashboardControllerProvider).valueOrNull;
    if (dashboard?.selectedRestaurant == null) {
      _showMessage(
        AppLocalizations.of(context)!.translate('ownerSelectRestaurantFirst'),
        success: false,
      );
      return false;
    }
    if (name.trim().isEmpty) {
      _showMessage(
        AppLocalizations.of(context)!.translate('ownerMenuValidation'),
        success: false,
      );
      return false;
    }
    ref.read(ownerDashboardControllerProvider.notifier).addDraftMenuItem(
          MenuItem(
            name: name.trim(),
            description: description.trim(),
            price: price,
          ),
        );
    _showMessage(AppLocalizations.of(context)!.translate('ownerDraftMealAdded'));
    return true;
  }

  Future<bool> _addDraftImage(String url) async {
    final dashboard = ref.read(ownerDashboardControllerProvider).valueOrNull;
    if (dashboard?.selectedRestaurant == null) {
      _showMessage(
        AppLocalizations.of(context)!.translate('ownerSelectRestaurantFirst'),
        success: false,
      );
      return false;
    }
    final parsed = Uri.tryParse(url);
    final isValidUrl = parsed != null &&
        (parsed.scheme == 'http' || parsed.scheme == 'https') &&
        parsed.host.isNotEmpty;
    if (url.isEmpty || !isValidUrl) {
      _showMessage(
        AppLocalizations.of(context)!.translate('ownerImageUrlInvalid'),
        success: false,
      );
      return false;
    }
    ref.read(ownerDashboardControllerProvider.notifier).addDraftImage(url);
    _showMessage(AppLocalizations.of(context)!.translate('ownerDraftImageAdded'));
    return true;
  }

  Future<bool> _createCampaign({
    required String title,
    required String description,
    double? discount,
  }) async {
    if (title.isEmpty || description.isEmpty) {
      _showMessage(
        AppLocalizations.of(context)!.translate('ownerCampaignValidation'),
        success: false,
      );
      return false;
    }
    return _runAction(
      action: () async {
        await ref.read(ownerDashboardControllerProvider.notifier).createCampaign(
              title: title,
              description: description,
              discountPercent: discount,
            );
        return null;
      },
      successMessage: AppLocalizations.of(context)!.translate('ownerCampaignAdded'),
    );
  }

  Future<void> _deleteCampaign(Campaign campaign) async {
    await _runAction(
      action: () async {
        await ref
            .read(ownerDashboardControllerProvider.notifier)
            .deleteCampaign(campaign);
        return null;
      },
      successMessage: AppLocalizations.of(context)!.translate('ownerCampaignDeleted'),
    );
  }

  Future<void> _updateMenu() async {
    await _runAction(
      action: () => ref.read(ownerDashboardControllerProvider.notifier).updateMenu(),
      successMessage:
          AppLocalizations.of(context)!.translate('ownerMenuUpdatedMessage'),
    );
  }

  Future<void> _updateImages() async {
    await _runAction(
      action: () => ref.read(ownerDashboardControllerProvider.notifier).updateImages(),
      successMessage:
          AppLocalizations.of(context)!.translate('ownerImagesUpdatedMessage'),
    );
  }

  Future<bool> _updatePriceRange(String priceRange) async {
    if (priceRange.trim().isEmpty) {
      _showMessage(
        AppLocalizations.of(context)!.translate('ownerPriceMissing'),
        success: false,
      );
      return false;
    }
    return _runAction(
      action: () => ref
          .read(ownerDashboardControllerProvider.notifier)
          .updatePriceRange(priceRange.trim()),
      successMessage:
          AppLocalizations.of(context)!.translate('ownerPriceUpdatedMessage'),
    );
  }

  Future<void> _updateAvailability() async {
    await _runAction(
      action: () =>
          ref.read(ownerDashboardControllerProvider.notifier).updateAvailability(),
      successMessage: AppLocalizations.of(context)!
          .translate('ownerAvailabilityUpdatedMessage'),
    );
  }

  Future<void> _updateReservationStatus(
    ReservationRecord reservation,
    String status,
  ) async {
    await _runAction(
      action: () async {
        await ref
            .read(ownerDashboardControllerProvider.notifier)
            .updateReservationStatus(reservation, status);
        return null;
      },
      successMessage: AppLocalizations.of(context)!.translate(
        'ownerReservationStatusUpdated',
        args: {'status': status},
      ),
    );
  }

  Future<void> _editReviewReply(Review review) async {
    final loc = AppLocalizations.of(context)!;
    _reviewReplyController.text = review.ownerReply;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(loc.translate('ownerReplyDialogTitle')),
          content: TextField(
            controller: _reviewReplyController,
            minLines: 3,
            maxLines: 5,
            decoration: InputDecoration(
              hintText: loc.translate('ownerReplyDialogHint'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(loc.translate('ownerCancelLabel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(loc.translate('ownerSaveLabel')),
            ),
          ],
        );
      },
    );
    if (saved != true) return;
    await _runAction(
      action: () async {
        await ref
            .read(ownerDashboardControllerProvider.notifier)
            .updateReviewReply(review, _reviewReplyController.text.trim());
        return null;
      },
      successMessage: loc.translate('ownerReplyUpdated'),
    );
  }
}
