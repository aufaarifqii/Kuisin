import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/widgets/kuisin_app_bar.dart';

class AvailableQuizzesScreen extends ConsumerWidget {
  const AvailableQuizzesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Scaffold(
      appBar: KuisinAppBar(title: 'Kuis Tersedia'),
      body: Center(
        child: Text('Kuis Tersedia'),
      ),
    );
  }
}
