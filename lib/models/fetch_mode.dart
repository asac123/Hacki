enum FetchMode {
  lazy('懒加载'),
  eager('预加载');

  const FetchMode(this.description);

  final String description;

  @override
  String toString() => description;
}
