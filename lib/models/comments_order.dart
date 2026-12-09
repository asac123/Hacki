enum CommentsOrder {
  natural('默认顺序'),
  newestFirst('最新在前'),
  oldestFirst('最旧在前');

  const CommentsOrder(this.description);

  final String description;

  @override
  String toString() => description;
}
