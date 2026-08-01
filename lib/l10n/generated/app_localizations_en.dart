// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Nöbetçi Eczanem';

  @override
  String get navNearby => 'Nearby';

  @override
  String get navMap => 'Map';

  @override
  String get navFavorites => 'Favorites';

  @override
  String get navSettings => 'Settings';

  @override
  String get onboardingTitle =>
      'Let\'s find the on-duty pharmacy closest to you';

  @override
  String get onboardingBody =>
      'If you grant location permission we can instantly show the closest on-duty pharmacies with their distances. If you prefer not to, you can continue by selecting a city and district.';

  @override
  String get onboardingPrivacyNote =>
      'Your location is used only on your device to calculate distances; it is never stored or shared without your explicit consent.';

  @override
  String get onboardingUseLocation => 'Continue with my location';

  @override
  String get onboardingPickCity => 'Continue by selecting a city';

  @override
  String get regionPickerTitle => 'Select a city';

  @override
  String districtPickerTitle(String city) {
    return 'Districts of $city';
  }

  @override
  String get regionSearchHint => 'Search city or district';

  @override
  String get regionUseMyLocation => 'Use my location';

  @override
  String get regionRecent => 'Recently used';

  @override
  String get regionAllDistricts => 'All districts';

  @override
  String get dutyBadgeOnDuty => 'On duty';

  @override
  String dutyBadgeUpcoming(String time) {
    return 'Duty starts at $time';
  }

  @override
  String get dutyBadgeEnded => 'Duty ended';

  @override
  String get verifiedBadge => 'Verified';

  @override
  String get dutyHoursLabel => 'Duty hours';

  @override
  String distanceApprox(String distance) {
    return '~$distance';
  }

  @override
  String travelDurationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get call => 'Call';

  @override
  String get directions => 'Directions';

  @override
  String get showOnMap => 'Show on map';

  @override
  String get details => 'Details';

  @override
  String get retry => 'Retry';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Close';

  @override
  String get share => 'Share';

  @override
  String get copyAddress => 'Copy address';

  @override
  String get addressCopied => 'Address copied to clipboard';

  @override
  String get reportIssue => 'Report incorrect info';

  @override
  String get favoriteAdd => 'Add to favorites';

  @override
  String get favoriteRemove => 'Remove from favorites';

  @override
  String get addedToFavorites => 'Added to favorites';

  @override
  String get removedFromFavorites => 'Removed from favorites';

  @override
  String get selectRegionCta => 'Select a region';

  @override
  String get refreshTooltip => 'Refresh location and list';

  @override
  String get demoDataBadge => 'Demo data';

  @override
  String get relativeJustNow => 'just now';

  @override
  String relativeMinutesAgo(int minutes) {
    return '$minutes minutes ago';
  }

  @override
  String relativeHoursAgo(int hours) {
    return '$hours hours ago';
  }

  @override
  String relativeDaysAgo(int days) {
    return '$days days ago';
  }

  @override
  String updatedRelative(String relative) {
    return 'Updated $relative';
  }

  @override
  String updatedRelativeStale(String relative) {
    return 'This info may be outdated (updated $relative)';
  }

  @override
  String verifiedRelative(String relative) {
    return 'verified $relative';
  }

  @override
  String get freshnessUnknown => 'Update time unknown';

  @override
  String get dataSourceLabel => 'Data source';

  @override
  String get sourceSeed => 'Initial data set';

  @override
  String get sourceImport => 'Official/authorized import';

  @override
  String get sourceManual => 'Manual entry';

  @override
  String get sourceUnknown => 'Unknown source';

  @override
  String get actionDemoNotice =>
      'Demo data: this is not real duty information.';

  @override
  String get actionStaleNotice =>
      'This info may be outdated. Call the pharmacy to verify before heading out.';

  @override
  String regionMismatchBanner(String distance) {
    return 'Your location is about $distance away from the selected region. The list follows your region selection.';
  }

  @override
  String get regionFollowLocation => 'Use my location';

  @override
  String get searchHint => 'Search pharmacy, district, address or phone';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get filterVerified => 'Verified';

  @override
  String get filterFreshRecords => 'Up to date';

  @override
  String get filterFavorites => 'Favorites';

  @override
  String get emptySearchTitle => 'No results';

  @override
  String get emptySearchBody => 'No pharmacies match your search or filters.';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get offlineBanner => 'You are offline. Showing the last saved list.';

  @override
  String staleDataWarning(String time) {
    return 'This list may be outdated. Last successful update: $time';
  }

  @override
  String get locationDeniedBanner =>
      'Location permission not granted. Distances are hidden; you can select the region manually.';

  @override
  String get locationDeniedForeverBanner =>
      'Location permission permanently denied. Use system settings to grant it.';

  @override
  String get locationServiceOffBanner =>
      'Location service is off. Turn it on for distances or select the region manually.';

  @override
  String get locationFailedBanner =>
      'Could not get your location. Select the region manually or try again.';

  @override
  String get sortByDistance => 'Closest';

  @override
  String get sortByName => 'By name';

  @override
  String get sortByDutyEnd => 'By duty end';

  @override
  String get emergencyModeButton => 'Night Emergency Mode';

  @override
  String get emergencyModeTitle => 'Night Emergency Mode';

  @override
  String get emergencyCall => 'CALL';

  @override
  String get emergencyDirections => 'DIRECTIONS';

  @override
  String get emergencyEmpty =>
      'No on-duty pharmacy found for this region. Please check your region selection.';

  @override
  String get emergencyStaleWarning =>
      'This info may be outdated. Call the pharmacy to verify before heading out.';

  @override
  String get emergencyDemoWarning =>
      'Showing demo data; this is not real duty information.';

  @override
  String get emptyPharmaciesTitle => 'No on-duty pharmacies found';

  @override
  String get emptyPharmaciesBody =>
      'There are no on-duty pharmacies registered for the selected region right now. Try a different district or city.';

  @override
  String get changeRegion => 'Change region';

  @override
  String get noRegionTitle => 'No region selected yet';

  @override
  String get noRegionBody =>
      'Grant location permission or select a city to see on-duty pharmacies.';

  @override
  String get mapMyLocation => 'Go to my location';

  @override
  String get mapBackToList => 'Back to list';

  @override
  String get mapZoomIn => 'Zoom in';

  @override
  String get mapZoomOut => 'Zoom out';

  @override
  String get detailNotFound => 'Pharmacy information not found';

  @override
  String get sharePhoneLabel => 'Phone';

  @override
  String get shareDutyLabel => 'Duty';

  @override
  String get shareMapLabel => 'Map';

  @override
  String get shareUpdatedLabel => 'Data updated';

  @override
  String get shareDemoNotice =>
      'This is DEMO data; it is not real duty information.';

  @override
  String get reportTitle => 'Report incorrect info';

  @override
  String get reportTypeClosed => 'Pharmacy is closed';

  @override
  String get reportTypeWrongPhone => 'Phone number is wrong';

  @override
  String get reportTypeWrongAddress => 'Address is wrong';

  @override
  String get reportTypeWrongLocation => 'Map location is wrong';

  @override
  String get reportTypeWrongDuty => 'Duty info is wrong';

  @override
  String get reportTypeNotInRegion => 'Pharmacy is not in this region';

  @override
  String get reportTypeDuplicate => 'Duplicate entry';

  @override
  String get reportTypeOther => 'Other';

  @override
  String get reportDescriptionRequired =>
      'A description is required for this report type.';

  @override
  String get reportCooldown =>
      'You recently sent a report for this pharmacy. Please try again later.';

  @override
  String get reportDescriptionHint =>
      'Optional description (do not include personal info)';

  @override
  String get reportIncludeLocation => 'Attach my device location';

  @override
  String get reportIncludeLocationNote =>
      'Optional; used only to verify where the issue is.';

  @override
  String get reportSubmit => 'Send report';

  @override
  String get reportSuccess => 'Thank you, your report has been received.';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoritesSubtitle =>
      'Quickly access the pharmacies you have saved.';

  @override
  String get favoritesSearchHint => 'Search favorites...';

  @override
  String get favoritesTipTitle => 'Did you know?';

  @override
  String get favoritesTipBody =>
      'Saved pharmacy addresses remain available while you are offline.';

  @override
  String get favoriteUnlisted =>
      'This pharmacy is not on the current duty list.';

  @override
  String get favoritesEmptyTitle => 'No favorite pharmacies yet';

  @override
  String get favoritesEmptyBody =>
      'Tap the heart icon on a pharmacy card to add it to your favorites.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get themeSystem => 'Follow system theme';

  @override
  String get themeLight => 'Light theme';

  @override
  String get themeDark => 'Dark theme';

  @override
  String get settingsRegion => 'Region';

  @override
  String get settingsChangeRegion => 'Change city or district';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get notificationsComingSoon =>
      'Notification delivery is not active in this version; your preferences are saved and will apply once the feature is enabled.';

  @override
  String get notifDutyChanges =>
      'When on-duty pharmacies change in my favorite region';

  @override
  String get notifDataUpdates => 'When data is updated';

  @override
  String get notifCritical => 'Critical system announcements';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsDataSource => 'Data source';

  @override
  String get dataSourceMock => 'Demo data (fictional)';

  @override
  String get dataSourceSupabase => 'Supabase';

  @override
  String get dataSourceRemote => 'Custom API';

  @override
  String get dataSourceIzmirOpenApi =>
      'İzmir Metropolitan Municipality Open Data';

  @override
  String dataCoverageCityOnly(String city) {
    return 'Official duty data is currently available only for $city.';
  }

  @override
  String get settingsClearCache => 'Clear cache';

  @override
  String get settingsClearCacheConfirm =>
      'The saved duty list will be deleted. Offline access will be unavailable until the next successful update. Continue?';

  @override
  String get settingsCacheCleared => 'Cache cleared';

  @override
  String get settingsAbout => 'About';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get privacyNote =>
      'Your location is never sent to the server or stored permanently without your explicit consent.';

  @override
  String get errorNetwork =>
      'No internet connection or the server is unreachable. Check your connection and try again.';

  @override
  String get errorServer =>
      'Something went wrong on the server. Please try again shortly.';

  @override
  String get errorLocationServiceDisabled =>
      'Location service is off. You can enable it in settings or select the city manually.';

  @override
  String get errorLocationPermission =>
      'Location permission not granted. You can continue by selecting a city.';

  @override
  String get errorLocationPermissionPermanent =>
      'Location permission is permanently denied. Open system settings to grant it, or select the city manually.';

  @override
  String get errorLocationUnavailable =>
      'Your location could not be determined right now. Try again or select the city manually.';

  @override
  String get errorNoResults =>
      'No on-duty pharmacies found in the selected region.';

  @override
  String get errorRegionNotSelected =>
      'Select a city first or grant location permission.';

  @override
  String get errorLaunchFailed =>
      'The related app could not be opened. Make sure a suitable app is installed.';

  @override
  String get errorNoCachedData =>
      'You are offline and no saved data was found. Try again once you are connected.';

  @override
  String get errorRateLimited =>
      'Too many requests in a short time. Please try again in a few minutes.';

  @override
  String get errorUnauthorized =>
      'You are not authorized for this action or the session is invalid.';

  @override
  String get errorNotFound => 'The requested record was not found.';

  @override
  String get errorConflict => 'A record conflict occurred; please try again.';

  @override
  String get errorValidationRejected =>
      'The submitted data was rejected by the server.';

  @override
  String get configErrorTitle => 'Configuration error';

  @override
  String get configErrorBody =>
      'The app could not start because the production configuration is missing or invalid. This screen contains no user data; the setup team needs to fix the items below.';

  @override
  String get safetyCallVerify =>
      'Duty information can change. Call the pharmacy to verify before heading out.';

  @override
  String get dataStatusTitle => 'Data Status';

  @override
  String get dataStatusSource => 'Active data source';

  @override
  String get dataStatusLastUpdate => 'Last successful update';

  @override
  String get dataStatusLastVerified => 'Last verification';

  @override
  String get dataStatusCache => 'Cache status';

  @override
  String get dataStatusCacheLive => 'Showing live data';

  @override
  String get dataStatusCacheFresh => 'Showing cached data (fresh)';

  @override
  String get dataStatusCacheStale => 'Showing cached data (may be outdated)';

  @override
  String get dataStatusRegion => 'Selected region';

  @override
  String get dataStatusLastError => 'Last error';

  @override
  String get dataStatusRefresh => 'Refresh now';

  @override
  String get dataStatusNoData => 'No data loaded yet';

  @override
  String get dataStatusDevDetails => 'Technical details (development)';

  @override
  String get privacyPolicyLinkTitle => 'Privacy Policy';

  @override
  String get privacyPolicyLinkSubtitle => 'Open in browser';

  @override
  String get contactSectionTitle => 'Contact';

  @override
  String get addressSectionTitle => 'Address';

  @override
  String get dataStatusEnvironment => 'Environment';

  @override
  String get stagingBadge => 'Staging';

  @override
  String get stagingEnvironmentNotice =>
      'Staging (test environment) — data may not reflect real duty schedules.';

  @override
  String get errorUnexpected =>
      'An unexpected error occurred. Please try again.';
}
