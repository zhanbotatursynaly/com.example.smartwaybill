import 'package:flutter/material.dart';

class BrandLogo extends StatelessWidget {
  final double fontSize;
  final bool compact;

  const BrandLogo({super.key, this.fontSize = 22, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 16.0 : 20.0;
    final plateWidth = compact ? 30.0 : 38.0;
    final plateHeight = compact ? 20.0 : 28.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: plateWidth,
          height: plateHeight,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1B88FF), Color(0xFF0F5DC4)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(compact ? 7 : 9),
          ),
          child: Icon(Icons.directions_car_rounded, color: Colors.white, size: iconSize),
        ),
        const SizedBox(width: 6),
        RichText(
          text: TextSpan(
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w800),
            children: const [
              TextSpan(text: 'Smart', style: TextStyle(color: Color(0xFF1677F2))),
              TextSpan(text: 'Waybill', style: TextStyle(color: Color(0xFFF0B400))),
            ],
          ),
        ),
      ],
    );
  }
}
