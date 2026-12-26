import 'package:dice_bear/dice_bear.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: AvatarPage()));

class AvatarPage extends StatelessWidget {
  const AvatarPage({super.key});

  @override
  Widget build(BuildContext context) {
    final avatar = DiceBearRequest<DiceBearStyleOptions>(
      style: DiceBearStyle.adventurer,
      coreOptions: DiceBearCoreOptions(seed: 'Ada'),
    );

    return Scaffold(
      body: Center(
        child: avatar.toImage(
          width: 128,
          height: 128,
          semanticsLabel: "Ada's avatar",
        ),
      ),
    );
  }
}
