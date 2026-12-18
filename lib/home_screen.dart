import 'package:flutter/material.dart';

import 'board.dart';
import 'campaign_progress.dart';
import 'station.dart';
import 'station_scene.dart';
import 'station_style.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _lockedPreviewCount = 3;
  final _progress = CampaignProgress();
  late final _loaded = _progress.load();
  ScrollController? _mapScroll;

  @override
  void dispose() {
    _mapScroll?.dispose();
    _progress.dispose();
    super.dispose();
  }

  Future<void> _openSector(int index) async {
    final wasComplete = _progress.isComplete;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => Station(initialSector: index, progress: _progress),
      ),
    );
    if (!mounted || wasComplete || !_progress.isComplete) return;
    final scroll = _mapScroll;
    if (scroll == null || !scroll.hasClients) return;
    await scroll.animateTo(
      scroll.position.maxScrollExtent,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: stationBackdrop,
      child: CustomPaint(
        painter: const _StationGrid(),
        child: SafeArea(
          child: FutureBuilder<void>(
            future: _loaded,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              return ListenableBuilder(
                listenable: _progress,
                builder: (context, _) => _buildMap(context),
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _buildMap(BuildContext context) {
    final available = _progress.releasedSectorCount;
    final cleared = _progress.clearedCount.clamp(0, available).toInt();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Neon Underflow',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$cleared / $available sectors cleared',
                    style: const TextStyle(color: muted),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: cleared / available,
                    color: mint,
                    backgroundColor: line,
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
            ),
            Expanded(child: LayoutBuilder(builder: _buildRoute)),
          ],
        ),
      ),
    );
  }

  Widget _buildRoute(BuildContext context, BoxConstraints constraints) {
    const padding = EdgeInsets.fromLTRB(16, 12, 16, 20);
    final complete = _progress.isComplete;
    final latest = List.generate(
      sectors.length,
      (index) => index,
    ).lastWhere(_progress.isUnlocked);
    final visibleCount = (latest + 1 + _lockedPreviewCount).clamp(
      0,
      _progress.releasedSectorCount,
    ).toInt();
    final showGate = complete ||
        (_progress.releasedSectorCount < sectors.length &&
            _progress.clearedCount >= _progress.releasedSectorCount);
    final itemCount = visibleCount + (showGate ? 1 : 0);
    final scaledTitleSize = MediaQuery.textScalerOf(context).scale(16);
    final stopHeight =
        156.0 * (scaledTitleSize / 16).clamp(1.0, double.infinity);
    final viewport = constraints.maxHeight;
    final maxOffset = (padding.vertical + stopHeight * itemCount - viewport)
        .clamp(0.0, double.infinity);
    _mapScroll ??= ScrollController(
      initialScrollOffset: complete
          ? maxOffset
          : (padding.top + (latest + .5) * stopHeight - viewport / 2).clamp(
              0.0,
              maxOffset,
            ),
    );

    return ListView.builder(
      controller: _mapScroll,
      padding: padding,
      itemExtent: stopHeight,
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index == visibleCount) {
          return _ComingSoonGate(
            subtitle: complete
                ? 'Campaign complete'
                : 'More sectors will open later',
          );
        }
        final best = _progress.bestTurns(index);
        final unlocked = _progress.isUnlocked(index);
        return _MapStop(
          index: index,
          best: best,
          isNext: unlocked && best == null,
          hasNext: index + 1 < itemCount,
          incomingActive: unlocked,
          outgoingActive:
              (index + 1 < visibleCount && _progress.isUnlocked(index + 1)) ||
              (showGate && index + 1 == visibleCount),
          onTap: unlocked ? () => _openSector(index) : null,
        );
      },
    );
  }
}

class _ComingSoonGate extends StatelessWidget {
  const _ComingSoonGate({required this.subtitle});

  final String subtitle;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Positioned(top: 0, height: 32, child: Container(width: 3, color: water)),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
        child: Container(
          width: 320,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: violet),
            gradient: const RadialGradient(
              colors: [Color(0xff33254f), background],
              radius: 1.3,
            ),
            boxShadow: [
              BoxShadow(color: violet.withValues(alpha: .24), blurRadius: 20),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.sensor_door_outlined, color: violet),
              const SizedBox(height: 5),
              Text(
                'Coming soon',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: mint),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _MapStop extends StatelessWidget {
  const _MapStop({
    required this.index,
    required this.best,
    required this.isNext,
    required this.hasNext,
    required this.incomingActive,
    required this.outgoingActive,
    this.onTap,
  });

  final int index;
  final int? best;
  final bool isNext;
  final bool hasNext;
  final bool incomingActive;
  final bool outgoingActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final unlocked = onTap != null;
    final left = index.isEven;
    final accent = !unlocked
        ? muted
        : best == null
        ? water
        : mint;
    final number = (index + 1).toString().padLeft(2, '0');
    final status = switch ((unlocked, best)) {
      (_, final turns?) => 'Best: $turns turns',
      (true, null) => 'Ready to play',
      (false, null) => 'Locked',
    };
    final zone = StationZone.forSector(index);
    final marker = Container(
      width: isNext ? 78 : 66,
      height: isNext ? 78 : 66,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            accent.withValues(alpha: unlocked ? .28 : .12),
            background,
          ],
        ),
        border: Border.all(
          color: unlocked ? accent : line,
          width: isNext ? 4 : 2,
        ),
        boxShadow: unlocked
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: isNext ? .55 : .25),
                  blurRadius: isNext ? 26 : 16,
                ),
              ]
            : null,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: accent.withValues(alpha: .35)),
        ),
        child: SizedBox.square(
          dimension: 52,
          child: Center(
            child: unlocked
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        best == null
                            ? Icons.play_arrow_rounded
                            : Icons.check_rounded,
                        size: 15,
                        color: accent,
                      ),
                      Text(
                        number,
                        style: TextStyle(
                          color: accent,
                          height: 1,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  )
                : const Icon(Icons.lock_outline, color: muted, size: 20),
          ),
        ),
      ),
    );
    final label = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: stationFrame(background),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: left
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          Text(
            sectors[index].name,
            style: const TextStyle(
              color: ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (index.isEven)
            Text(zone.label, style: TextStyle(color: zone.light, fontSize: 11)),
          Text(status, style: TextStyle(color: accent, fontSize: 13)),
        ],
      ),
    );

    return CustomPaint(
      painter: _MapPath(
        index: index,
        left: left,
        hasPrevious: index > 0,
        hasNext: hasNext,
        incomingActive: incomingActive,
        outgoingActive: outgoingActive,
      ),
      child: Semantics(
        button: true,
        enabled: unlocked,
        onTap: onTap,
        label: 'Sector $number, ${sectors[index].name}, $status',
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                textDirection: left ? TextDirection.ltr : TextDirection.rtl,
                children: [
                  Expanded(child: Center(child: marker)),
                  Expanded(
                    flex: 2,
                    child: Align(
                      alignment: left
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      child: label,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapPath extends CustomPainter {
  const _MapPath({
    required this.index,
    required this.left,
    required this.hasPrevious,
    required this.hasNext,
    required this.incomingActive,
    required this.outgoingActive,
  });

  final int index;
  final bool left;
  final bool hasPrevious;
  final bool hasNext;
  final bool incomingActive;
  final bool outgoingActive;

  @override
  void paint(Canvas canvas, Size size) {
    StationScene(index).paint(canvas, size);
    final x = size.width * (left ? 1 / 6 : 5 / 6);
    final y = size.height / 2;
    final middle = size.width / 2;
    if (hasPrevious) {
      _drawPipe(
        canvas,
        Path()
          ..moveTo(middle, 0)
          ..cubicTo(x, 0, x, y * .55, x, y),
        incomingActive,
      );
    }
    if (hasNext) {
      _drawPipe(
        canvas,
        Path()
          ..moveTo(x, y)
          ..cubicTo(x, y * 1.45, x, size.height, middle, size.height),
        outgoingActive,
      );
    }
  }

  void _drawPipe(Canvas canvas, Path path, bool active) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..color = background;
    canvas.drawPath(path, paint);
    paint
      ..strokeWidth = 8
      ..color = active ? const Color(0xff22535b) : panel;
    canvas.drawPath(path, paint);
    paint
      ..strokeWidth = 2
      ..color = active ? water : line;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_MapPath oldDelegate) =>
      index != oldDelegate.index ||
      left != oldDelegate.left ||
      hasPrevious != oldDelegate.hasPrevious ||
      hasNext != oldDelegate.hasNext ||
      incomingActive != oldDelegate.incomingActive ||
      outgoingActive != oldDelegate.outgoingActive;
}

class _StationGrid extends CustomPainter {
  const _StationGrid();

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = water.withValues(alpha: .07);
    const step = 24.0;
    for (var x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final rail = Paint()
      ..color = water.withValues(alpha: .16)
      ..strokeWidth = 2;
    for (final x in [8.0, size.width - 8]) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), rail);
      for (var y = step; y < size.height; y += step * 2) {
        canvas.drawCircle(Offset(x, y), 2, rail);
      }
    }
  }

  @override
  bool shouldRepaint(_StationGrid oldDelegate) => false;
}
