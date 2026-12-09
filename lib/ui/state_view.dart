import 'package:flutter/material.dart';

import '../state/ui_state.dart';

class StateView<T> extends StatelessWidget {
  const StateView({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.builder,
    this.isEmpty,
    this.emptyText = 'Belum ada data.',
  });

  final UiState<T> state;
  final Future<void> Function() onRefresh;
  final Widget Function(BuildContext context, T data) builder;
  final bool Function(T data)? isEmpty;
  final String emptyText;

  String _formatTime(DateTime? dt) {
    if (dt == null) return '-';
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      Idle() || Loading(previous: null) => const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      Loading(:final previous?) => Column(
          children: [
            const LinearProgressIndicator(
              color: Colors.white,
              backgroundColor: Colors.transparent,
            ),
            Expanded(child: builder(context, previous)),
          ],
        ),
      Failure(:final message, previous: null) => RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 60),
              const Icon(Icons.error_outline,
                  size: 48, color: Color(0xFFFCA5A5)),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              Center(
                child: ElevatedButton(
                  onPressed: onRefresh,
                  child: const Text('Coba lagi'),
                ),
              ),
            ],
          ),
        ),
      Failure(:final message, :final previous?) => Column(
          children: [
            MaterialBanner(
              content: Text(message),
              leading: const Icon(Icons.warning_amber, color: Colors.orange),
              actions: [
                TextButton(
                  onPressed: onRefresh,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                child: builder(context, previous),
              ),
            ),
          ],
        ),
      Success(:final data, :final fromCache, :final savedAt) => Column(
          children: [
            if (fromCache)
              MaterialBanner(
                backgroundColor: Colors.amber.shade50,
                leading: const Icon(Icons.cloud_off, color: Colors.orange),
                content: Text(
                  'Offline — data cache tersimpan pukul ${_formatTime(savedAt)}',
                ),
                actions: [
                  TextButton(
                    onPressed: onRefresh,
                    child: const Text('Muat ulang'),
                  ),
                ],
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                child: (isEmpty?.call(data) ?? false)
                    ? ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          const SizedBox(height: 80),
                          Text(
                            emptyText,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      )
                    : builder(context, data),
              ),
            ),
          ],
        ),
    };
  }
}