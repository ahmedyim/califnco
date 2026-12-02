import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/utils/money.dart';

/// Shows the most recent AI-generated product post from Firestore 'dailyPosts'.
/// Updates automatically when the automation script writes a new post.
class DailyPostCard extends StatelessWidget {
  const DailyPostCard({super.key});

  void _openZoom(BuildContext context, String name, String imageUrl) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => _DailyPostZoomDialog(name: name, imageUrl: imageUrl),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('dailyPosts')
          .orderBy('date', descending: true)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _Frame(
            child: Text(
              'Could not load today\'s post.',
              style: TextStyle(color: scheme.error),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const _Frame(
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return _Frame(
            child: Text(
              'No product of the day yet.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          );
        }

        final docId = docs.first.id;
        final data = docs.first.data() as Map<String, dynamic>;

        final name = data['name'] as String? ?? 'Product';
        final price = (data['price'] as num?)?.toInt() ?? 0;
        final caption = data['caption'] as String? ?? '';
        final imageUrl = data['imageUrl'] as String?;

        return TweenAnimationBuilder<double>(
          key: ValueKey(docId),
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, (1 - value) * 14),
                child: Transform.scale(
                  scale: 0.97 + (0.03 * value),
                  child: child,
                ),
              ),
            );
          },
          child: _Frame(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: imageUrl == null
                      ? null
                      : () => _openZoom(context, name, imageUrl),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      height: 190,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (imageUrl == null)
                            ColoredBox(color: scheme.surfaceContainerHighest)
                          else
                            Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) =>
                                  progress == null
                                  ? child
                                  : const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                              errorBuilder: (_, __, ___) => Center(
                                child: Icon(
                                  Icons.image_not_supported_outlined,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          if (imageUrl != null)
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Icon(
                                  Icons.zoom_in,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const _Badge(),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface, // ✅ Dynamic text color
                        ),
                      ),
                    ),
                    Text(
                      rupees(price),
                      style: TextStyle(
                        color: scheme.primary, // ✅ Dynamic primary color
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  caption,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DailyPostZoomDialog extends StatefulWidget {
  const _DailyPostZoomDialog({required this.name, required this.imageUrl});

  final String name;
  final String imageUrl;

  @override
  State<_DailyPostZoomDialog> createState() => _DailyPostZoomDialogState();
}

class _DailyPostZoomDialogState extends State<_DailyPostZoomDialog> {
  final TransformationController _controller = TransformationController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    final currentScale = _controller.value.getMaxScaleOnAxis();
    _controller.value = currentScale > 1.2
        ? Matrix4.identity()
        : (Matrix4.identity()..scale(2.5));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  widget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 340,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(16),
            ),
            child: GestureDetector(
              onDoubleTap: _toggleZoom,
              child: InteractiveViewer(
                transformationController: _controller,
                minScale: 1.0,
                maxScale: 4.0,
                child: Center(
                  child: Image.network(
                    widget.imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.image_not_supported_outlined,
                      color: Colors.white70,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Pinch or double-tap to zoom',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame({required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        // ✅ Subtle border to make the card pop in dark mode
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.2)),
      ),
      child: child,
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.primary, // ✅ Dynamic accent color
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Today',
        style: TextStyle(
          color: scheme.onPrimary, // ✅ Dynamic text color for contrast
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
