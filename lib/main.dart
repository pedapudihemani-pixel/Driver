import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/constants/app_constants.dart';
import 'data/local/location_local_data_source.dart';
import 'data/local/prefs_location_data_source.dart';
import 'data/remote/location_remote_data_source.dart';
import 'data/repositories/location_repository.dart';
import 'data/services/connectivity_service.dart';
import 'data/services/location_provider.dart';
import 'presentation/cubit/tracking_cubit.dart';
import 'presentation/screens/driver_tracking_screen.dart';
import 'presentation/screens/splash_screen.dart';
import 'presentation/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RoutePulseApp());
}

class RoutePulseApp extends StatelessWidget {
  const RoutePulseApp({
    super.key,
    this.cubitOverride,
    this.showSplash = true,
  });

  final TrackingCubit? cubitOverride;
  final bool showSplash;

  TrackingCubit _createDefaultCubit() {
    final LocationLocalDataSource localDataSource =
        kIsWeb ? PrefsLocationDataSource() : SqliteLocationDataSource();
    final remoteDataSource = MockLocationApiService();
    final connectivityService = AppConnectivityService();
    final locationProvider = SimulatedLocationProvider();
    final repository = LocationRepository(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      connectivityService: connectivityService,
    );

    return TrackingCubit(
      repository: repository,
      locationProvider: locationProvider,
      connectivityService: connectivityService,
    )..initialize();
  }

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: showSplash ? const SplashScreen() : const DriverTrackingScreen(),
    );

    if (cubitOverride != null) {
      return BlocProvider<TrackingCubit>.value(
        value: cubitOverride!,
        child: app,
      );
    }

    return BlocProvider<TrackingCubit>(
      create: (_) => _createDefaultCubit(),
      child: app,
    );
  }
}
