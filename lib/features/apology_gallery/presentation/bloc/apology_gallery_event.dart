import 'package:equatable/equatable.dart';

sealed class ApologyGalleryEvent extends Equatable {
  const ApologyGalleryEvent();

  @override
  List<Object?> get props => const [];
}

final class ApologyGalleryLoaded extends ApologyGalleryEvent {
  const ApologyGalleryLoaded();
}

final class ApologyGallerySyncRetried extends ApologyGalleryEvent {
  const ApologyGallerySyncRetried();
}

final class ApologyGalleryFeedbackCleared extends ApologyGalleryEvent {
  const ApologyGalleryFeedbackCleared();
}
