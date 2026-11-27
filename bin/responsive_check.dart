#!/usr/bin/env dart
// ignore_for_file: avoid_print

import 'dart:io';

import 'package:flutter_smart_responsive_check/static.dart';

void main(List<String> args) {
  final path = args.isNotEmpty ? args.first : 'lib';
  final dir = Directory(path);

  if (!dir.existsSync()) {
    stderr.writeln('Path not found: $path');
    exit(2);
  }

  const analyzer = ResponsiveStaticAnalyzer();
  final issues = analyzer.scanDirectoryPath(dir.path);

  if (issues.isEmpty) {
    stdout.writeln('No fixed-size responsive smells found under $path.');
    exit(0);
  }

  stdout.writeln('Found ${issues.length} issue(s) under $path:\n');
  for (final issue in issues) {
    stdout.writeln(issue.toString());
  }

  exit(1);
}
