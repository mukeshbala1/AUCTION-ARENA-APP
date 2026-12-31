import 'package:flutter/material.dart';
import '../core/utils/player_image_resolver.dart';
import '../models/player.dart';

/// Unified player avatar mirroring frontend/src/components/PlayerAvatar.jsx.
/// Resolves verified overrides, tries DuckDuckGo / direct CDN / backend proxy
/// candidates in order, and falls back to a clean neutral silhouette.
class PlayerAvatar extends StatefulWidget {
  final Player? player;
  final String? imageUrl;
  final double size;
  final BorderRadius? borderRadius;
  final bool isCircle;
  final Widget? fallback;
  final BoxBorder? border;
  final Color backgroundColor;

  const PlayerAvatar({
    super.key,
    this.player,
    this.imageUrl,
    this.size = 64,
    this.borderRadius,
    this.isCircle = true,
    this.fallback,
    this.border,
    this.backgroundColor = const Color(0xFF1B1C2C),
  });

  @override
  State<PlayerAvatar> createState() => _PlayerAvatarState();
}

class _PlayerAvatarState extends State<PlayerAvatar> {
  List<String> _candidates = const [];
  int _candidateIndex = 0;
  String _resolvedKey = '';

  @override
  void initState() {
    super.initState();
    _syncCandidates();
  }

  @override
  void didUpdateWidget(covariant PlayerAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.player?.id != widget.player?.id ||
        oldWidget.player?.photoUrl != widget.player?.photoUrl ||
        oldWidget.imageUrl != widget.imageUrl) {
      _syncCandidates();
    }
  }

  void _syncCandidates() {
    final resolved = PlayerImageResolver.resolvePlayerPhoto(
      widget.player,
      overrideUrl: widget.imageUrl,
    );
    if (resolved == _resolvedKey) return;
    _resolvedKey = resolved;
    _candidates = PlayerImageResolver.getCandidateUrls(resolved);
    _candidateIndex = 0;
  }

  void _tryNextCandidate() {
    if (!mounted) return;
    if (_candidateIndex < _candidates.length) {
      setState(() => _candidateIndex++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasActiveUrl = _candidateIndex < _candidates.length;
    final activeUrl = hasActiveUrl ? _candidates[_candidateIndex] : null;
    final radius = widget.isCircle
        ? BorderRadius.circular(widget.size / 2)
        : (widget.borderRadius ?? BorderRadius.circular(12));

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: radius,
        border: widget.border,
      ),
      clipBehavior: Clip.antiAlias,
      child: activeUrl != null
          ? Image.network(
              activeUrl,
              width: widget.size,
              height: widget.size,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              filterQuality: FilterQuality.medium,
              frameBuilder: (context, child, frame, wasSyncLoaded) {
                if (wasSyncLoaded || frame != null) return child;
                return _buildFallback();
              },
              errorBuilder: (_, __, ___) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _tryNextCandidate();
                });
                return _buildFallback();
              },
            )
          : _buildFallback(),
    );
  }

  Widget _buildFallback() {
    if (widget.fallback != null) {
      return Center(child: widget.fallback);
    }
    return CustomPaint(
      size: Size(widget.size, widget.size),
      painter: _SilhouettePainter(),
    );
  }
}

class _SilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFF1B1C2C);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final fgPaint = Paint()..color = const Color(0xFF3A3D56);
    final headRadius = size.width * 0.17;
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.37),
      headRadius,
      fgPaint,
    );

    final bodyPath = Path()
      ..moveTo(size.width * 0.19, size.height * 0.92)
      ..quadraticBezierTo(
        size.width * 0.22,
        size.height * 0.61,
        size.width * 0.5,
        size.height * 0.61,
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.61,
        size.width * 0.81,
        size.height * 0.92,
      )
      ..close();
    canvas.drawPath(bodyPath, fgPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
