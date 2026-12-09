import 'package:hacki/styles/styles.dart';

enum FontSize {
  small('小', TextDimens.pt15),
  regular('常规', TextDimens.pt16),
  large('大', TextDimens.pt17),
  xlarge('特大', TextDimens.pt18),
  xxlarge('超大', TextDimens.pt19);

  const FontSize(this.description, this.fontSize);

  final String description;
  final double fontSize;
}
