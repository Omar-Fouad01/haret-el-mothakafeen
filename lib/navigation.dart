import 'package:flutter/material.dart';

/// بيخلي الشاشة الرئيسية تعرف إنك رجعتلها (عشان تحدّث اللعبة المحفوظة).
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();
