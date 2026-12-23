import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'banks.dart';

/// Susun: saturated cards on a ground tinted by whichever card is on top.
const night = Color(0xff17171c);

ThemeData susun(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final ink = dark ? const Color(0xfff4f4f7) : night;
  final ground = dark ? const Color(0xff141418) : Colors.white;
  final panel = dark ? const Color(0xff27272e) : const Color(0xfff0f0f4);
  final line = dark ? const Color(0xff45454f) : const Color(0xffdcdce3);
  final quiet = dark ? const Color(0xffb8b8c4) : const Color(0xff5c5c68);
  final scheme = ColorScheme.fromSeed(
    seedColor: pink,
    brightness: brightness,
  ).copyWith(
    primary: ink,
    onPrimary: ground,
    secondaryContainer: panel,
    onSecondaryContainer: ink,
    surface: ground,
    onSurface: ink,
    onSurfaceVariant: quiet,
    surfaceContainerLow: ground,
    surfaceContainer: panel,
    surfaceContainerHigh: ground,
    surfaceContainerHighest: panel,
    outline: line,
    outlineVariant: line,
    error: dark ? const Color(0xffffb4ab) : const Color(0xffb3202c),
    surfaceTint: Colors.transparent,
  );
  OutlineInputBorder edge(Color color, [double width = 1.5]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );
  const strong = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: ground,
    appBarTheme: AppBarTheme(
      centerTitle: true,
      backgroundColor: ground,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        color: ink,
        fontSize: 21,
        fontWeight: FontWeight.w700,
      ),
      systemOverlayStyle: bars(dark),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        textStyle: strong,
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: strong,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      enabledBorder: edge(line),
      focusedBorder: edge(ink, 2),
      border: edge(line),
      helperMaxLines: 4,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: ground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: ground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: DividerThemeData(color: line, space: 1, thickness: 1),
  );
}

/// The color behind the stack, tinted by the card on top.
Color wash(BankStyle style, Brightness brightness) =>
    brightness == Brightness.dark
        ? Color.lerp(style.end, const Color(0xff0e0e12), .72)!
        : Color.lerp(style.start, Colors.white, .8)!;

SystemUiOverlayStyle bars(bool darkGround) =>
    (darkGround ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
        .copyWith(statusBarColor: Colors.transparent);

bool calm(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// A row of choices in one rounded track. Used for sections and themes.
class Track extends StatelessWidget {
  const Track(this.children, {super.key, this.scroll = false});
  final List<Widget> children;

  /// Gives each choice its own width and scrolls, for longer lists.
  final bool scroll;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(28),
    ),
    clipBehavior: scroll ? Clip.antiAlias : Clip.none,
    child:
        scroll
            ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: children),
            )
            : Row(children: [for (final c in children) Expanded(child: c)]),
  );
}

class Pill extends StatelessWidget {
  const Pill(this.text, this.selected, this.onTap, {super.key});
  final String text;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // One node, so the state is read with the name.
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            backgroundColor: selected ? scheme.primary : Colors.transparent,
            foregroundColor: selected ? scheme.onPrimary : scheme.onSurface,
            minimumSize: const Size(48, 44),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: const StadiumBorder(),
            textStyle: TextStyle(
              fontSize: 15,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}

/// Scrolls to its child when that becomes the selected one.
class Reveal extends StatefulWidget {
  const Reveal(this.selected, this.child, {super.key});
  final bool selected;
  final Widget child;
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  void go() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !widget.selected) return;
    final view = Scrollable.maybeOf(context, axis: Axis.horizontal);
    final box = context.findRenderObject();
    // Only this row moves, never the page around it.
    if (view != null && box != null)
      view.position.ensureVisible(box, alignment: .5);
  });

  @override
  void initState() {
    super.initState();
    go();
  }

  @override
  void didUpdateWidget(Reveal old) {
    super.didUpdateWidget(old);
    if (!old.selected) go();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Three blank cards. Shown while locked or empty, so it carries no user data.
class Emblem extends StatelessWidget {
  const Emblem({super.key, this.width = 190});
  final double width;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: width,
      height: width * 1.12,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          for (var i = 2; i >= 0; i--)
            Positioned(
              top: width * .14 * (2 - i),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(width * .1),
                child: CustomPaint(
                  painter: Backdrop(
                    BankStyle(
                      '',
                      inks[const [2, 1, 0][i]],
                      [
                        const Color(0xff4a0d29),
                        const Color(0xff10235e),
                        const Color(0xff032d2a),
                      ][i],
                    ),
                  ),
                  child: SizedBox(
                    width: width * (1 - i * .1),
                    height: width * .84,
                    child:
                        i == 0
                            ? Center(
                              child: Container(
                                padding: EdgeInsets.all(width * .04),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(
                                    width * .06,
                                  ),
                                ),
                                child: Icon(
                                  Icons.qr_code_2_rounded,
                                  color: pink,
                                  size: width * .44,
                                ),
                              ),
                            )
                            : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
