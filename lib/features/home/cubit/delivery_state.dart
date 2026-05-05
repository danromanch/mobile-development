import '../../../core/models/delivery_model.dart';
import '../../../core/models/user_model.dart';

sealed class DeliveryState {
  const DeliveryState();
}

class DeliveryInitial extends DeliveryState {
  const DeliveryInitial();
}

class DeliveryLoading extends DeliveryState {
  const DeliveryLoading();
}

class DeliveryReady extends DeliveryState {
  const DeliveryReady({
    required this.user,
    required this.deliveries,
    required this.isOnline,
  });

  final UserModel user;
  final List<DeliveryModel> deliveries;
  final bool isOnline;

  DeliveryReady copyWith({
    UserModel? user,
    List<DeliveryModel>? deliveries,
    bool? isOnline,
  }) =>
      DeliveryReady(
        user: user ?? this.user,
        deliveries: deliveries ?? this.deliveries,
        isOnline: isOnline ?? this.isOnline,
      );
}

class DeliveryActionError extends DeliveryState {
  const DeliveryActionError({required this.message, required this.previous});
  final String message;
  final DeliveryReady previous;
}

class DeliveryLoggedOut extends DeliveryState {
  const DeliveryLoggedOut();
}
