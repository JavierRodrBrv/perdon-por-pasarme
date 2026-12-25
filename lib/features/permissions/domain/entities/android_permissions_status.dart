import 'package:equatable/equatable.dart';

enum AndroidPermissionType {
  usageStats,
  accessibility,
  overlay,
  battery,
  camera,
  microphone,
  oemBackground,
}

final class AndroidPermissionsStatus extends Equatable {
  final bool usageStats;
  final bool accessibility;
  final bool overlay;
  final bool batteryOptimizationIgnored;
  final bool camera;
  final bool microphone;
  final bool isXiaomiFamily;

  const AndroidPermissionsStatus({
    required this.usageStats,
    required this.accessibility,
    required this.overlay,
    required this.batteryOptimizationIgnored,
    required this.camera,
    required this.microphone,
    this.isXiaomiFamily = false,
  });

  const AndroidPermissionsStatus.allDenied()
      : usageStats = false,
        accessibility = false,
        overlay = false,
        batteryOptimizationIgnored = false,
        camera = false,
        microphone = false,
        isXiaomiFamily = false;

  bool get allGranted =>
      usageStats &&
      accessibility &&
      overlay &&
      batteryOptimizationIgnored &&
      camera &&
      microphone;

  int get missingCount {
    final states = [
      usageStats,
      accessibility,
      overlay,
      batteryOptimizationIgnored,
      camera,
      microphone,
    ];
    return states.where((granted) => !granted).length;
  }

  bool isGranted(AndroidPermissionType type) {
    return switch (type) {
      AndroidPermissionType.usageStats => usageStats,
      AndroidPermissionType.accessibility => accessibility,
      AndroidPermissionType.overlay => overlay,
      AndroidPermissionType.battery => batteryOptimizationIgnored,
      AndroidPermissionType.camera => camera,
      AndroidPermissionType.microphone => microphone,
      AndroidPermissionType.oemBackground => true,
    };
  }

  AndroidPermissionsStatus copyWith({
    bool? usageStats,
    bool? accessibility,
    bool? overlay,
    bool? batteryOptimizationIgnored,
    bool? camera,
    bool? microphone,
    bool? isXiaomiFamily,
  }) {
    return AndroidPermissionsStatus(
      usageStats: usageStats ?? this.usageStats,
      accessibility: accessibility ?? this.accessibility,
      overlay: overlay ?? this.overlay,
      batteryOptimizationIgnored:
          batteryOptimizationIgnored ?? this.batteryOptimizationIgnored,
      camera: camera ?? this.camera,
      microphone: microphone ?? this.microphone,
      isXiaomiFamily: isXiaomiFamily ?? this.isXiaomiFamily,
    );
  }

  @override
  List<Object?> get props => [
    usageStats,
    accessibility,
    overlay,
    batteryOptimizationIgnored,
    camera,
    microphone,
    isXiaomiFamily,
  ];
}
