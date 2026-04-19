import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';

/// One-handed swipe-to-confirm button.
/// Drag the handle all the way right to trigger [onConfirmed].
class SwipeToConfirm extends StatefulWidget {
  final String label;
  final Color color;
  final VoidCallback onConfirmed;

  const SwipeToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.color = AppColors.primary,
  });

  @override
  State<SwipeToConfirm> createState() => _SwipeToConfirmState();
}

class _SwipeToConfirmState extends State<SwipeToConfirm>
    with SingleTickerProviderStateMixin {
  double _dragPos = 0;
  bool _confirmed = false;
  static const double _handleSize = 56;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final trackWidth = constraints.maxWidth;
      final maxDrag    = trackWidth - _handleSize;
      final progress   = (_dragPos / maxDrag).clamp(0.0, 1.0);

      return Container(
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: widget.color.withValues(alpha: 0.3)),
        ),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            // Fill track
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: progress,
                    child: Container(color: widget.color.withValues(alpha: 0.15)),
                  ),
                ),
              ),
            ),
            // Label
            Center(
              child: Opacity(
                opacity: (1 - progress * 1.5).clamp(0.0, 1.0),
                child: Text(
                  widget.label,
                  style: TextStyle(
                    color: widget.color,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            // Draggable handle
            if (!_confirmed)
              Positioned(
                left: _dragPos,
                child: GestureDetector(
                  onHorizontalDragUpdate: (d) {
                    setState(() {
                      _dragPos = (_dragPos + d.delta.dx).clamp(0, maxDrag);
                    });
                    if (_dragPos >= maxDrag * 0.95) {
                      _triggerConfirm();
                    }
                  },
                  onHorizontalDragEnd: (_) {
                    if (!_confirmed) {
                      setState(() => _dragPos = 0);
                    }
                  },
                  child: Container(
                    width: _handleSize,
                    height: _handleSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.color,
                    ),
                    child: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: AppColors.background,
                      size: 20,
                    ),
                  ),
                ),
              )
            else
              Center(
                child: Icon(Icons.check_circle, color: widget.color, size: 28),
              ),
          ],
        ),
      );
    });
  }

  void _triggerConfirm() {
    if (_confirmed) return;
    HapticFeedback.mediumImpact();
    setState(() { _confirmed = true; _dragPos = 0; });
    widget.onConfirmed();
  }
}
