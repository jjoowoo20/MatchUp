import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/i18n.dart';

/// Future 결과에 따라 로딩 / 에러(다시 시도) / 데이터 화면을 보여주는 공통 위젯
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.future,
    required this.builder,
    this.onRetry,
    this.compact = false,
  });

  final Future<T> future;
  final Widget Function(BuildContext context, T data) builder;
  final VoidCallback? onRetry;

  /// 화면 일부(섹션)에 쓸 때 true: 작게 표시
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return Padding(
            padding: EdgeInsets.all(compact ? 24 : 0),
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          );
        }
        if (snapshot.hasError) {
          return MessageView(
            icon: Icons.wifi_off_rounded,
            title: tr('불러오지 못했어요', 'Couldn\'t load'),
            message: '${snapshot.error}',
            actionLabel: onRetry == null ? null : tr('다시 시도', 'Retry'),
            onAction: onRetry,
            compact: compact,
          );
        }
        return builder(context, snapshot.data as T);
      },
    );
  }
}

/// 빈 화면 / 에러 / 안내 공통
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(compact ? 20 : 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 48 : 72,
              height: compact ? 48 : 72,
              decoration: ShapeDecoration(
                color: AppColors.accent.withValues(alpha: 0.08),
                shape: appShape(
                  radius: compact ? 16 : 24,
                  side: BorderSide(
                    color: AppColors.accent.withValues(alpha: 0.4),
                  ),
                ),
              ),
              child: Icon(
                icon,
                size: compact ? 24 : 34,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: 220,
                child: FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView(this.message, {super.key, this.icon = Icons.sports_soccer});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) =>
      MessageView(icon: icon, title: message, compact: true);
}
