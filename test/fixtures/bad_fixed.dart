// Fixture for static analyzer / CLI smoke checks.
import 'package:flutter/widgets.dart';

class BadFixed extends StatelessWidget {
  const BadFixed({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 400,
      height: 200,
      child: Text('fixed'),
    );
  }
}
