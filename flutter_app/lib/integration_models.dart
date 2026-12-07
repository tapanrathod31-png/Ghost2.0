enum IntegrationStatus {
  configured,
  unverified,
  missing,
  planned,
}

class IntegrationItem {
  final String id;
  final String name;
  final String description;
  final IntegrationStatus status;
  final String detail;

  const IntegrationItem({
    required this.id,
    required this.name,
    required this.description,
    required this.status,
    required this.detail,
  });
}
