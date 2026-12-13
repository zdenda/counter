import 'package:material_ui/material_ui.dart';


class MyTextButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String text;

  const MyTextButton({ Key? key, required this.text, required this.onPressed }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return TextButton(
        onPressed: onPressed,
        child: Text(text.toUpperCase()),
    );
  }
}
