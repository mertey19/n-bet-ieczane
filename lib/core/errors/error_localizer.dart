import '../../l10n/generated/app_localizations.dart';
import 'app_exception.dart';

/// Bir hatayı kullanıcıya gösterilecek yerelleştirilmiş mesaja çevirir.
///
/// Teknik ayrıntılar (stack trace, sunucu mesajı) asla kullanıcıya
/// yansıtılmaz; bilinmeyen hatalar genel bir mesajla karşılanır.
String localizedErrorMessage(AppLocalizations l10n, Object error) {
  return switch (error) {
    NetworkException() => l10n.errorNetwork,
    ServerException() => l10n.errorServer,
    LocationServiceDisabledException() => l10n.errorLocationServiceDisabled,
    LocationPermissionDeniedException(permanent: true) =>
      l10n.errorLocationPermissionPermanent,
    LocationPermissionDeniedException() => l10n.errorLocationPermission,
    LocationUnavailableException() => l10n.errorLocationUnavailable,
    NoResultsException() => l10n.errorNoResults,
    RegionNotSelectedException() => l10n.errorRegionNotSelected,
    LaunchFailedException() => l10n.errorLaunchFailed,
    CacheMissException() => l10n.errorNoCachedData,
    RateLimitedException() => l10n.errorRateLimited,
    UnauthorizedException() => l10n.errorUnauthorized,
    NotFoundException() => l10n.errorNotFound,
    ConflictException() => l10n.errorConflict,
    ValidationRejectedException() => l10n.errorValidationRejected,
    _ => l10n.errorUnexpected,
  };
}
