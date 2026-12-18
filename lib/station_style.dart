import 'package:flutter/material.dart';

const ink = Color(0xffebfff5);
const muted = Color(0xffacc6c1);
const mint = Color(0xff92f9c5);
const water = Color(0xff79d3ed);
const gold = Color(0xffffd886);
const violet = Color(0xffd8b5ff);
const panel = Color(0xff132425);
const line = Color(0xff34504d);
const background = Color(0xff091717);

BoxDecoration stationFrame([Color color = panel]) => BoxDecoration(
  color: color,
  border: Border.all(color: line),
  borderRadius: BorderRadius.circular(12),
);

const stationBackdrop = BoxDecoration(
  gradient: RadialGradient(
    center: Alignment(-.8, -1),
    radius: 1.45,
    colors: [Color(0xff21443e), background],
  ),
);
