import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/order_receipt.dart';

export '../../domain/entities/order_receipt.dart' show ReceiptItemData;

/// Receipt Printer design (same as the website, 21st.dev/@emiralbayrak038),
/// fed with the real order data: green printer, receipt prints out with a
/// stepped feed animation, customer pulls/tears it (drag down or the
/// «اقطع الإيصال» button).
enum _Phase { idle, printing, printed, torn }

class ReceiptPrinter extends StatefulWidget {
  const ReceiptPrinter({
    super.key,
    required this.orderNumber,
    required this.date,
    required this.items,
    required this.shipping,
    required this.customerLines,
    this.walletDiscount = 0,
    this.subtotalOverride,
    this.totalOverride,
    this.store = 'One Zero Three',
    this.address = '',
    this.phone = '',
    this.message = '',
    this.isArabic = true,
    this.onTear,
  });

  final String store;
  final String address;
  final String date;
  final String orderNumber;
  final String phone;
  final String message;
  final List<ReceiptItemData> items;
  final int shipping;

  /// خصم المحفظة من السيرفر؛ بيظهر سطرًا وبيتخصم من الإجمالي.
  final int walletDiscount;

  /// أرقام السيرفر الحقيقية لو موجودة (طلب المحفظة) بدل الحساب المحلي.
  final int? subtotalOverride;
  final int? totalOverride;
  final List<String> customerLines;
  final bool isArabic;
  final VoidCallback? onTear;

  @override
  State<ReceiptPrinter> createState() => _ReceiptPrinterState();
}

class _ReceiptPrinterState extends State<ReceiptPrinter>
    with TickerProviderStateMixin {
  static const double _tearDistance = 74;

  _Phase _phase = _Phase.idle;
  late final AnimationController _feed;
  late final AnimationController _settle;
  Timer? _startTimer;
  double _dragDy = 0;
  double _dragDx = 0;
  bool _tornNotified = false;

  int get _subtotal =>
      widget.subtotalOverride ??
      widget.items.fold(0, (sum, i) => sum + i.price * i.quantity);
  int get _total =>
      widget.totalOverride ??
      _subtotal + widget.shipping - widget.walletDiscount;
  bool get _ar => widget.isArabic;
  String _t(String ar, String en) => _ar ? ar : en;
  String _money(int v) => _ar ? '$v ج.م.' : 'EGP $v';
  String _plain(int v) => v.toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    _feed =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2300),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() => _phase = _Phase.printed);
          }
        });
    _settle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _startTimer = Timer(const Duration(milliseconds: 350), _print);
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _feed.dispose();
    _settle.dispose();
    super.dispose();
  }

  void _print() {
    if (!mounted || _phase != _Phase.idle) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _feed.value = 1;
      setState(() => _phase = _Phase.printed);
      return;
    }
    setState(() => _phase = _Phase.printing);
    _feed.forward();
  }

  void _tear() {
    if (_phase == _Phase.torn) return;
    HapticFeedback.vibrate();
    setState(() => _phase = _Phase.torn);
    _settle.forward(from: 0);
    if (!_tornNotified) {
      _tornNotified = true;
      widget.onTear?.call();
    }
  }

  void _press() {
    if (_phase == _Phase.idle) {
      _print();
    } else if (_phase == _Phase.printed) {
      _tear();
    }
  }

  String get _action => switch (_phase) {
    _Phase.idle => _t('اطبع الإيصال', 'Print receipt'),
    _Phase.printing => _t('بيطبع', 'Printing'),
    _Phase.printed => _t('اقطع الإيصال', 'Tear off'),
    _Phase.torn => _t('تم تأكيد الأوردر', 'Order confirmed'),
  };

  String get _status => switch (_phase) {
    _Phase.idle => _t('جاهز', 'Ready'),
    _Phase.printing => _t('بيطبع', 'Printing'),
    _Phase.printed => _t('اسحب واقطع', 'Pull to tear'),
    _Phase.torn => _t('شكرًا ليك', 'Thank you'),
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 340,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _feed,
            builder: (context, child) {
              final shake = _phase == _Phase.printing
                  ? math.sin(_feed.value * math.pi * 40) * 0.6
                  : 0.0;
              return Transform.translate(
                offset: Offset(0, shake),
                child: child,
              );
            },
            child: _printerBody(),
          ),
          _paper(),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _printerBody() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2F6B52), Color(0xFF1D4A38), Color(0xFF143427)],
          stops: [0, 0.46, 1],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xD90C2C20),
            blurRadius: 44,
            offset: Offset(0, 30),
            spreadRadius: -24,
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            children: [
              Container(
                height: 74,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF0C1712),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _t('الإجمالي', 'Total'),
                              style: const TextStyle(
                                color: Color(0xFFA9CDB8),
                                fontSize: 12.5,
                              ),
                            ),
                            Text(
                              _money(_total),
                              style: const TextStyle(
                                color: Color(0xFFD6FBE4),
                                fontSize: 27,
                                fontWeight: FontWeight.w600,
                                height: 1.05,
                                letterSpacing: -0.9,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _status,
                            style: const TextStyle(
                              color: Color(0xFFA9CDB8),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _phase == _Phase.printing
                                  ? const Color(0xFFFFC14D)
                                  : const Color(0xFF53E08D),
                              boxShadow: [
                                BoxShadow(
                                  color: _phase == _Phase.printing
                                      ? const Color(0xFFFFC14D)
                                      : const Color(0xFF53E08D),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _phase == _Phase.printing || _phase == _Phase.torn
                      ? null
                      : _press,
                  borderRadius: BorderRadius.circular(15),
                  child: Ink(
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFFFF8E8), Color(0xFFEFE2C4)],
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFF0E271C),
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Text(
                          _action,
                          key: ValueKey(_action),
                          style: TextStyle(
                            color: _phase == _Phase.printing
                                ? const Color(0xA61D3A2D)
                                : const Color(0xFF1D3A2D),
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: -23,
            child: Container(
              height: 11,
              decoration: BoxDecoration(
                color: const Color(0xFF050B08),
                borderRadius: BorderRadius.circular(999),
              ),
              child: _phase == _Phase.torn
                  ? const Padding(
                      padding: EdgeInsets.fromLTRB(15, 5, 15, 0),
                      child: CustomPaint(painter: _TeethPainter(down: true)),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _paper() {
    final torn = _phase == _Phase.torn;
    return Transform.translate(
      offset: const Offset(0, -19),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 39),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (_) {
            _dragDy = 0;
            _dragDx = 0;
          },
          onPanUpdate: (details) {
            if (_phase != _Phase.printed && _phase != _Phase.torn) return;
            _dragDy += details.delta.dy;
            _dragDx += details.delta.dx;
            if (_phase == _Phase.printed && _dragDy > _tearDistance) {
              _tear();
            } else {
              setState(() {});
            }
          },
          onPanEnd: (_) {
            _dragDy = 0;
            _dragDx = 0;
            if (mounted) setState(() {});
          },
          child: AnimatedBuilder(
            animation: Listenable.merge([_feed, _settle]),
            builder: (context, child) {
              // Stepped feed: 21 lines, each fed then held briefly.
              final t = _feed.value;
              final line = (t * 21).floor();
              final frac = (t * 21) - line;
              final fed = t >= 1
                  ? 1.0
                  : (line + (frac < 0.62 ? frac / 0.62 : 1)) / 21;
              final pull = _phase == _Phase.printed
                  ? (_dragDy < 0 ? _dragDy * 0.06 : _dragDy * 0.24)
                  : 0.0;
              final settleCurve = Curves.easeOutBack.transform(_settle.value);
              final dy = torn ? 30 * settleCurve : pull;
              final rot = torn
                  ? -2.2 * settleCurve
                  : (_dragDx * -0.014).clamp(-2.4, 2.4) *
                        (_dragDy / _tearDistance).clamp(0, 1);
              return ClipRect(
                clipper: _FeedClipper(fed),
                child: Transform.translate(
                  offset: Offset(torn ? 0 : _dragDx * 0.03, dy),
                  child: Transform.rotate(
                    angle: rot * math.pi / 180,
                    alignment: Alignment.topCenter,
                    child: child,
                  ),
                ),
              );
            },
            child: _receiptContent(torn: torn),
          ),
        ),
      ),
    );
  }

  Widget _receiptContent({required bool torn}) {
    const ink = Color(0xFF2A2926);
    const base = TextStyle(
      color: ink,
      fontSize: 12,
      height: 19 / 12,
      fontFamily: 'IBM Plex Sans Arabic',
      fontFamilyFallback: ['monospace'],
    );
    Widget rule() => const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: CustomPaint(
        size: Size(double.infinity, 1),
        painter: _DashedRulePainter(),
      ),
    );
    Widget line(String start, String end, {TextStyle? style}) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(start, style: style ?? base)),
        const SizedBox(width: 16),
        Text(end, style: style ?? base, textDirection: TextDirection.ltr),
      ],
    );

    return Container(
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color(0x33281E0A),
            blurRadius: 16,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: ClipPath(
        clipper: _ReceiptEdgeClipper(torn: torn),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF3EEE2), Color(0xFFFFFDF8), Color(0xFFF7F3E8)],
              stops: [0, 0.4, 1],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.store,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: ink,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  height: 24 / 19,
                  letterSpacing: -0.57,
                ),
              ),
              if (widget.address.isNotEmpty)
                Text(widget.address, textAlign: TextAlign.center, style: base),
              rule(),
              Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: base,
                        children: [
                          TextSpan(text: '${_t('طلب', 'Order')} '),
                          TextSpan(text: widget.orderNumber),
                        ],
                      ),
                    ),
                  ),
                  if (widget.phone.isNotEmpty)
                    Text(
                      widget.phone,
                      style: base,
                      textDirection: TextDirection.ltr,
                    ),
                ],
              ),
              Text(widget.date, style: base),
              rule(),
              for (final item in widget.items)
                line(
                  '${item.quantity} ${item.name}',
                  _plain(item.price * item.quantity),
                ),
              rule(),
              line(_t('المنتجات', 'Subtotal'), _plain(_subtotal)),
              line(_t('الشحن', 'Shipping'), _plain(widget.shipping)),
              if (widget.walletDiscount > 0)
                line(
                  _t('خصم المحفظة', 'Wallet discount'),
                  '-${_plain(widget.walletDiscount)}',
                ),
              const SizedBox(height: 6),
              line(
                _t('الإجمالي', 'Total'),
                _money(_total),
                style: base.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  height: 24 / 17,
                ),
              ),
              if (widget.customerLines.isNotEmpty) ...[
                rule(),
                for (final customerLine in widget.customerLines)
                  Text(customerLine, style: base),
              ],
              const SizedBox(height: 16),
              CustomPaint(
                size: const Size(double.infinity, 34),
                painter: _BarcodePainter(widget.orderNumber),
              ),
              const SizedBox(height: 8),
              Text(widget.message, textAlign: TextAlign.center, style: base),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedClipper extends CustomClipper<Rect> {
  const _FeedClipper(this.fed);
  final double fed;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(-80, 0, size.width + 160, size.height * fed + 80);

  @override
  bool shouldReclip(_FeedClipper oldClipper) => oldClipper.fed != fed;
}

class _ReceiptEdgeClipper extends CustomClipper<Path> {
  const _ReceiptEdgeClipper({required this.torn});
  final bool torn;

  @override
  Path getClip(Size size) {
    const tooth = 9.0;
    const depth = 5.0;
    final path = Path();
    if (torn) {
      path.moveTo(0, depth);
      for (var x = 0.0; x < size.width; x += tooth) {
        path.lineTo(x + tooth / 2, 0);
        path.lineTo(math.min(x + tooth, size.width), depth);
      }
    } else {
      path.moveTo(0, 0);
      path.lineTo(size.width, 0);
    }
    path.lineTo(size.width, size.height - depth);
    for (var x = size.width; x > 0; x -= tooth) {
      path.lineTo(x - tooth / 2, size.height);
      path.lineTo(math.max(x - tooth, 0), size.height - depth);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(_ReceiptEdgeClipper oldClipper) => oldClipper.torn != torn;
}

class _TeethPainter extends CustomPainter {
  const _TeethPainter({required this.down});
  final bool down;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFE9E3D4);
    const tooth = 9.0;
    final path = Path()..moveTo(0, 0);
    for (var x = 0.0; x < size.width; x += tooth) {
      path.lineTo(x + tooth / 2, size.height);
      path.lineTo(math.min(x + tooth, size.width), 0);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_TeethPainter oldDelegate) => false;
}

class _DashedRulePainter extends CustomPainter {
  const _DashedRulePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x592A2926)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + 4, size.width), 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedRulePainter oldDelegate) => false;
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter(this.seedText);
  final String seedText;

  @override
  void paint(Canvas canvas, Size size) {
    final seed = seedText.codeUnits.fold(7, (h, c) => (h * 31 + c) % 9973);
    final paint = Paint()..color = const Color(0xFF2A2926);
    const widths = [1.3, 2.6, 1.3, 3.2, 0.0, 2.0];
    final unit = size.width / 220;
    for (var i = 0; i < 55; i++) {
      final w = widths[(i * 13 + seed + ((i * i) % 7)) % 6];
      if (w == 0) continue;
      canvas.drawRect(
        Rect.fromLTWH(i * 4 * unit, 0, w * unit, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter oldDelegate) =>
      oldDelegate.seedText != seedText;
}
