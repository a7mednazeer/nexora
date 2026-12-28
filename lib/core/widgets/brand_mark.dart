import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 96, this.icon = Icons.all_inclusive});
  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient:
                const LinearGradient(colors: [AppTheme.violet, AppTheme.blue]),
            borderRadius: BorderRadius.circular(size * .3),
          ),
          child: Icon(icon, color: Colors.white, size: size * .55),
        ),
      );
}
