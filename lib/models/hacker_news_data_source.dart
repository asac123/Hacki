enum HackerNewsDataSource {
  api('API'),
  web('网页');

  const HackerNewsDataSource(this.description);

  final String description;
}
