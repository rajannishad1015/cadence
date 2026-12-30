part of 'main.dart';

// Only controls over moving scenery and scrollable content sample the backdrop.
// Static panels get their depth from the tint, the rim and a soft shadow.
class Glass extends StatelessWidget {
  final bool dark;
  final double radius, blur, lift;
  final Color? tint;
  final Widget child;
  const Glass(
    this.child, {
    required this.dark,
    this.radius = 1000,
    this.blur = 0,
    this.lift = 1,
    this.tint,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final border = BorderRadius.circular(radius);
    final original =
        tint ?? (dark ? const Color(0xa119344b) : const Color(0x91fffaf1));
    final style = context.dependOnInheritedWidgetOfExactType<_GlassStyle>();
    final light = style?.light ?? false;
    final density = (style?.density ?? .5) + (light ? .18 : 0);
    final tintColor = style?.tint;
    // Leave solid actions and user-picked swatches untouched.
    final base = original.a >= .86
        ? original
        : (tintColor == null ? original : Color.lerp(original, tintColor, .85)!)
              .withValues(
                alpha: (original.a + (density - .5) * .54).clamp(.30, .89),
              );
    final pane = AnimatedContainer(
      duration: original.a == 1 || MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 900),
      curve: ease,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              Colors.white.withValues(alpha: dark ? .13 : .46),
              base,
            ),
            base,
            Color.alphaBlend(
              Colors.white.withValues(alpha: dark ? .045 : .18),
              base,
            ),
          ],
          stops: const [0, .57, 1],
        ),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: border,
        boxShadow: [
          if (lift > 0 && (!light || lift >= 1))
            BoxShadow(
              color: Color(dark ? 0x39000c19 : 0x20142d31),
              blurRadius: 18 * lift,
              offset: Offset(0, 7 * lift),
              spreadRadius: -3 * lift,
            ),
        ],
      ),
      child: CustomPaint(
        foregroundPainter: _Rim(radius, dark),
        child: ClipRRect(
          borderRadius: border,
          child: blur > 0 && !light
              ? BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                  child: pane,
                )
              : pane,
        ),
      ),
    );
  }
}

class _Rim extends CustomPainter {
  final double radius;
  final bool dark;
  const _Rim(this.radius, this.dark);
  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 3) return;
    final bounds = Offset.zero & size;
    final edge = RRect.fromRectAndRadius(
      bounds,
      Radius.circular(min(radius, size.shortestSide / 2)),
    );
    final highlight = Colors.white.withValues(alpha: dark ? .58 : .97);
    final shadow = Colors.white.withValues(alpha: dark ? .09 : .22);
    if (radius > 100 && size.shortestSide > 35) {
      final depth = min(5.5, size.shortestSide * .06);
      final refraction = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: dark ? .14 : .42),
          Colors.transparent,
          Colors.transparent,
          Colors.white.withValues(alpha: dark ? .09 : .33),
        ],
        stops: const [0, .19, .76, 1],
      ).createShader(bounds);
      canvas.drawRRect(
        edge.deflate(depth * .5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = depth
          ..shader = refraction,
      );
    }
    final shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [highlight, highlight, shadow, shadow, highlight],
      stops: const [0, .11, .43, .71, 1],
    ).createShader(bounds);
    canvas.drawRRect(
      edge.deflate(.75),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = shader,
    );
  }

  @override
  bool shouldRepaint(_Rim old) => old.radius != radius || old.dark != dark;
}

class Press extends StatefulWidget {
  final Widget child;
  const Press(this.child, {super.key});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool down = false;
  void update(bool v) {
    if (down != v) setState(() => down = v);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => update(true),
    onPointerCancel: (_) => update(false),
    onPointerUp: (_) => update(false),
    child: TweenAnimationBuilder<double>(
      tween: Tween(
        end: down && !MediaQuery.disableAnimationsOf(context) ? 1 : 0,
      ),
      curve: down ? Curves.easeOutCubic : Curves.easeOutBack,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : Duration(milliseconds: down ? 100 : 315),
      builder: (_, v, child) => Transform.scale(
        scaleX: 1 + .022 * v,
        scaleY: 1 - .089 * v,
        child: child,
      ),
      child: widget.child,
    ),
  );
}

extension Surfaces on Lake {
  Duration get glide => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 360);

  Widget panel(Widget child) => Padding(
    padding: EdgeInsets.fromLTRB(12 * u, 5 * u, 12 * u, 9 * u),
    child: Glass(
      Padding(
        padding: EdgeInsets.symmetric(vertical: 9 * u, horizontal: 14 * u),
        child: child,
      ),
      dark: night,
      radius: 28 * u,
      lift: .68,
    ),
  );

  Widget lens(Widget child, {double blur = 0}) => Press(
    Glass(
      child,
      dark: night,
      blur: blur,
      tint: night ? const Color(0x991c374b) : const Color(0x91fffbf4),
      lift: .65,
    ),
  );

  Widget jewel(Widget child, VoidCallback? fn, {String? label}) => Press(
    Glass(
      InkWell(
        onTap: fn == null
            ? null
            : () {
                db.haptic(firm: true);
                fn();
              },
        customBorder: const StadiumBorder(),
        child: Semantics(
          button: true,
          label: label,
          child: Center(child: child),
        ),
      ),
      dark: !night,
      tint: fn == null ? edge : primary,
      lift: 1.1,
    ),
  );

  Widget rail(
    int count,
    int selected,
    Widget content, {
    bool dock = false,
    ValueChanged<int>? change,
  }) => Glass(
    Padding(
      padding: EdgeInsets.all((dock ? 5 : 4) * u),
      child: _Selector(count, selected, night, change, content),
    ),
    dark: night,
    lift: dock ? 1 : .55,
    blur: dock ? 9 : 0,
    tint: night
        ? (dock ? const Color(0xb014293e) : const Color(0x57264254))
        : (dock ? const Color(0x92fffaf2) : const Color(0x35fff9ef)),
  );
}

Widget pageTransition(Widget child, Animation<double> progress) =>
    FadeTransition(
      opacity: progress,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .021),
          end: Offset.zero,
        ).animate(progress),
        child: child,
      ),
    );

class _Selector extends StatefulWidget {
  final int count, index;
  final bool dark;
  final ValueChanged<int>? change;
  final Widget labels;
  const _Selector(this.count, this.index, this.dark, this.change, this.labels);
  @override
  State<_Selector> createState() => _SelectorState();
}

class _SelectorState extends State<_Selector> {
  double? drag;
  void drop({bool commit = false}) {
    final target = drag?.round();
    setState(() => drag = null);
    if (commit && target != null && target != widget.index) {
      widget.change?.call(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, b) {
        final unit = b.maxWidth / widget.count;
        final draggable = widget.change != null;
        void track(double x) {
          setState(() => drag = (x / unit - .5).clamp(0.0, widget.count - 1.0));
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: draggable
              ? (d) => track(d.localPosition.dx)
              : null,
          onHorizontalDragUpdate: draggable
              ? (d) => track(d.localPosition.dx)
              : null,
          onHorizontalDragEnd: draggable ? (_) => drop(commit: true) : null,
          onHorizontalDragCancel: draggable ? () => drop() : null,
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: drag ?? widget.index.toDouble()),
                duration: reduced || drag != null
                    ? Duration.zero
                    : const Duration(milliseconds: 390),
                curve: Curves.easeOutQuart,
                builder: (_, position, child) {
                  final stretch = reduced
                      ? 0.0
                      : drag != null
                      ? 1.0
                      : sin(pi * position).abs();
                  return Align(
                    alignment: Alignment(
                      2 * position / (widget.count - 1) - 1,
                      0,
                    ),
                    child: Transform.scale(
                      scaleX: 1 + .115 * stretch,
                      scaleY: 1 + .16 * stretch,
                      child: SizedBox(
                        width: unit,
                        height: b.maxHeight,
                        child: Glass(
                          const SizedBox.expand(),
                          dark: widget.dark,
                          lift: .55,
                          tint: Color.lerp(
                            widget.dark
                                ? const Color(0xab436a81)
                                : const Color(0xd9fffdf8),
                            widget.dark
                                ? const Color(0x68436a81)
                                : const Color(0x6affffff),
                            stretch,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              widget.labels,
            ],
          ),
        );
      },
    );
  }
}
