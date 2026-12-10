enum SiteRegistrationResultKind { succeeded, uncertain, blocked }

class SiteRegistrationResult {
  const SiteRegistrationResult(this.kind, {this.message});
  final SiteRegistrationResultKind kind;
  final String? message;
}
