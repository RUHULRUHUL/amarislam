import 'package:flutter/material.dart';

/// Shared loading, empty, error, offline and stale-content widgets.
/// Their strings move to translation files in Phase 2.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, this.message = 'Nothing here yet'});

  final String message;

  @override
  Widget build(BuildContext context) => _Message(Icons.inbox_outlined, message);
}

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    this.message = 'Something went wrong',
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => _Message(
    Icons.error_outline,
    message,
    action: onRetry == null
        ? null
        : FilledButton(onPressed: onRetry, child: const Text('Retry')),
  );
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.errorContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Icon(Icons.wifi_off, size: 18, color: colors.onErrorContainer),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'You are offline',
                  style: TextStyle(color: colors.onErrorContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Marks content shown from cache that could not be refreshed.
class StaleContentBadge extends StatelessWidget {
  const StaleContentBadge({super.key});

  @override
  Widget build(BuildContext context) => const Chip(
    avatar: Icon(Icons.history, size: 18),
    label: Text('May be out of date'),
  );
}

class _Message extends StatelessWidget {
  const _Message(this.icon, this.message, {this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}
