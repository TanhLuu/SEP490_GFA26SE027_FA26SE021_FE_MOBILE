import '../../../../core/bloc/bloc_reply.dart';

export '../../../../core/bloc/bloc_reply.dart';
import '../../../../core/network/request_id.dart';
import '../../domain/package_offer.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';

import '../../domain/membership_repository.dart';

part 'package_purchase_event.dart';

class PackagePurchaseState {
  const PackagePurchaseState({
    this.offers = const [],
    this.terms = const [],
    this.busy = false,
    this.failure,
    this.notice,
  });
  final List<PackageOffer> offers;
  final List<PackageSubscriptionView> terms;
  final bool busy;
  final AppFailure? failure;
  final String? notice;
}

class PackagePurchaseBloc extends Bloc<PackagePurchaseEvent, PackagePurchaseState> {
  PackagePurchaseBloc(this.repository, this.companyId, this.member, {this.onChanged})
    : super(const PackagePurchaseState()) {
    on<PackagePurchaseLoadRequested>((event, emit) => event.settle(() => _onLoad(event, emit)));
    on<PackagePurchasePurchaseRequested>(_onPurchase);
    on<PackagePurchasePreviewRenewalRequested>(_onPreviewRenewal);
    on<PackagePurchaseRetryRequested>(_onRetry);
    on<PackagePurchaseCancelRequested>((event, emit) => event.settle(() => _onCancel(event, emit)));
  }
  final MembershipRepository repository;
  final String companyId;
  final MembershipRecord member;
  final VoidCallback? onChanged;
  PackagePurchaseRequest? _request;
  String get id => member.membershipId;
  AppFailure _failure(Object e) =>
      e is AppFailure ? e : const AppFailure(FailureCategory.unexpected);
  Future<void> _onLoad(
    PackagePurchaseLoadRequested event,
    Emitter<PackagePurchaseState> emit,
  ) async {
    if (state.busy) return;
    var offers = state.offers;
    var terms = state.terms;
    AppFailure? failure;
    emit(PackagePurchaseState(offers: offers, terms: terms, busy: true));
    // Read apart: a suspended association or company sells nothing, but what was bought stays readable.
    try {
      terms = await repository.subscriptions(companyId, id);
      if (_request != null &&
          terms.any((item) => item.subscription.clientRequestId == _request!.clientRequestId)) {
        _request = null;
      }
    } catch (e) {
      failure = _failure(e);
    }
    try {
      offers = (await repository.packageOptions(companyId, member.tenantId)).packages;
    } catch (e) {
      failure ??= _failure(e);
    }
    if (!isClosed) emit(PackagePurchaseState(offers: offers, terms: terms, failure: failure));
  }

  Future<void> _onPurchase(
    PackagePurchasePurchaseRequested event,
    Emitter<PackagePurchaseState> emit,
  ) {
    final PackagePurchasePurchaseRequested(:versionId, :operation, :expectedSubscriptionId) = event;
    return event.settle(() async {
      if (state.busy) return null;
      if (_request != null &&
          (_request!.packageVersionId != versionId || _request!.operation != operation)) {
        // The earlier request got no answer. See whether it was created before asking for another package.
        emit(PackagePurchaseState(offers: state.offers, terms: state.terms, busy: true));
        try {
          final terms = await repository.subscriptions(companyId, id);
          _request = null;
          if (isClosed) return null;
          emit(PackagePurchaseState(offers: state.offers, terms: terms));
        } catch (e) {
          if (!isClosed) {
            emit(
              PackagePurchaseState(offers: state.offers, terms: state.terms, failure: _failure(e)),
            );
          }
          return null;
        }
      }
      final now = DateTime.now();
      if (state.terms.any(
        (item) => item.subscription.status == 'PENDING' || item.subscription.isScheduledAt(now),
      )) {
        emit(
          PackagePurchaseState(
            offers: state.offers,
            terms: state.terms,
            notice:
                'Đã có một yêu cầu mua gói. Hoàn tất hoặc hủy yêu cầu đó trước khi chọn gói khác.',
          ),
        );
        return null;
      }
      _request ??= PackagePurchaseRequest(
        operation: operation,
        packageVersionId: versionId,
        expectedSubscriptionId: operation == 'renew' ? expectedSubscriptionId : null,
        clientRequestId: newClientRequestId(),
      );
      return _write(
        emit,
        () => repository.buyPackage(companyId, id, _request!),
        notifyParent: false,
      );
    });
  }

  Future<void> _onPreviewRenewal(
    PackagePurchasePreviewRenewalRequested event,
    Emitter<PackagePurchaseState> emit,
  ) => event.settle(() async {
    if (state.busy) return null;
    final old = state;
    emit(PackagePurchaseState(offers: old.offers, terms: old.terms, busy: true));
    try {
      final quote = await repository.previewRenewal(companyId, id);
      if (!isClosed) emit(PackagePurchaseState(offers: old.offers, terms: old.terms));
      return quote;
    } catch (e) {
      if (!isClosed) {
        emit(PackagePurchaseState(offers: old.offers, terms: old.terms, failure: _failure(e)));
      }
      return null;
    }
  });

  Future<void> _onRetry(PackagePurchaseRetryRequested event, Emitter<PackagePurchaseState> emit) {
    final PackagePurchaseRetryRequested(:subscriptionId) = event;
    return event.settle(
      () => _write(
        emit,
        () => repository.retryInvoice(companyId, id, subscriptionId),
        notifyParent: false,
      ),
    );
  }

  Future<void> _onCancel(
    PackagePurchaseCancelRequested event,
    Emitter<PackagePurchaseState> emit,
  ) async {
    final PackagePurchaseCancelRequested(:subscriptionId) = event;
    await _write(emit, () async {
      await repository.cancelPackage(companyId, id, subscriptionId);
      return const PackagePurchaseResult();
    }, checkProvisioning: false);
  }

  Future<PackagePurchaseResult?> _write(
    Emitter<PackagePurchaseState> emit,
    Future<PackagePurchaseResult> Function() action, {
    bool checkProvisioning = true,
    bool notifyParent = true,
  }) async {
    if (state.busy) return null;
    final old = state;
    PackagePurchaseResult? completed;
    emit(PackagePurchaseState(offers: old.offers, terms: old.terms, busy: true));
    try {
      final result = await action();
      completed = result;
      final warnings = result.warnings;
      _request = null;
      final terms = await repository.subscriptions(companyId, id);
      if (!isClosed) {
        emit(
          PackagePurchaseState(
            offers: old.offers,
            terms: terms,
            notice: warnings.isNotEmpty
                ? warnings
                      .map(
                        (w) =>
                            '${w.name}: đã dùng ${w.used}, hạn mức gói mới ${w.targetLimit}. Lượt đã dùng được giữ nguyên.',
                      )
                      .join('\n')
                : !checkProvisioning || result.invoiceProvisioningStatus == 'PROVISIONED'
                ? null
                : 'Chưa tạo được hóa đơn. Vui lòng thử lại yêu cầu đã có.',
          ),
        );
        if (notifyParent) onChanged?.call();
      }
    } catch (e) {
      final failure = _failure(e);
      if (failure.statusCode != null && failure.statusCode! >= 400 && failure.statusCode! < 500) {
        _request = null;
      }
      if (!isClosed) {
        emit(PackagePurchaseState(offers: old.offers, terms: old.terms, failure: _failure(e)));
      }
    }
    return completed;
  }
}
