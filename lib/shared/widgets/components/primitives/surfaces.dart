import 'package:flutter/material.dart';

import '../../../../core/theme/design_theme.dart';
import '../desktop.dart' show rdSidebarBreakpoint;

/// Design-system surface and container primitives: cards, grouped lists,
/// list rows, switches, hint boxes, and the standard [RdPage] frame.

/// White (dark: surface) card with the Farbwelt radius and shadow.
class RdCard extends StatelessWidget {
  const RdCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final radius = BorderRadius.circular(p.cardRadius);
    final content = Padding(padding: padding, child: child);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? p.surface,
        borderRadius: radius,
        boxShadow: p.cardShadow,
        border: border,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// Grouped list (rows separated by hairlines).
class RdGroupedList extends StatelessWidget {
  const RdGroupedList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i < children.length - 1) {
        rows.add(Divider(height: 1, thickness: 1, color: p.line));
      }
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(p.listRadius),
        boxShadow: p.cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(p.listRadius),
        clipBehavior: Clip.antiAlias,
        child: Column(mainAxisSize: MainAxisSize.min, children: rows),
      ),
    );
  }
}

/// [RdGroupedList] as a sliver for long lists (some thousand Werke): only
/// the rows on screen are built, so opening, scrolling and every tap stay
/// fast however long the list is. Same look as [RdGroupedList].
class RdSliverGroupedList extends StatelessWidget {
  const RdSliverGroupedList({super.key, required this.itemCount, required this.itemBuilder});

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    if (itemCount == 0) return const SliverToBoxAdapter(child: SizedBox.shrink());
    final p = context.rd;
    final r = Radius.circular(p.listRadius);
    return DecoratedSliver(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.all(r),
        boxShadow: p.cardShadow,
      ),
      sliver: SliverList.separated(
        itemCount: itemCount,
        separatorBuilder: (_, _) => Divider(height: 1, thickness: 1, color: p.line),
        itemBuilder: (context, i) {
          final first = i == 0;
          final last = i == itemCount - 1;
          // Only the outer rows are clipped (ink splash in the corners).
          return Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.vertical(top: first ? r : Radius.zero, bottom: last ? r : Radius.zero),
            clipBehavior: first || last ? Clip.antiAlias : Clip.none,
            child: itemBuilder(context, i),
          );
        },
      ),
    );
  }
}

/// One row of a [RdGroupedList]: at least 44 px high.
class RdListRow extends StatelessWidget {
  const RdListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.leading,
    this.trailing,
    this.value,
    this.onTap,
    this.onLongPress,
    this.showChevron = true,
    this.titleColor,
    this.selected = false,
    this.footer,
  });

  final String title;
  final String? subtitle;

  /// Color of [subtitle] (default grey), e.g. a Werk whose Dirigent differs.
  final Color? subtitleColor;
  final Widget? leading;
  final Widget? trailing;

  /// Below the subtitle (e.g. the pills of a Werk in "Noten importieren").
  final Widget? footer;

  /// Grey value at the end ("Petrol · Automatisch").
  final String? value;
  final VoidCallback? onTap;

  /// E.g. starts selecting several files of a Werk.
  final VoidCallback? onLongPress;
  final bool showChevron;
  final Color? titleColor;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Material(
      color: selected ? p.soft : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 12)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: titleColor ?? p.text,
                          ),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              subtitle!,
                              style: RdType.meta(p, size: 13).copyWith(color: subtitleColor),
                            ),
                          ),
                        if (footer != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: footer!,
                          ),
                      ],
                    ),
                  ),
                  if (value != null) ...[
                    const SizedBox(width: 8),
                    // Right-aligned next to the chevron; the title keeps at
                    // least 40 % of the row.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth.isFinite
                            ? constraints.maxWidth * 0.6
                            : 240,
                      ),
                      child: Text(
                        value!,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: RdType.meta(p, size: 15),
                      ),
                    ),
                  ],
                  if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                  if (showChevron && onTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, size: 20, color: p.text2),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded icon tile in front of a list row.
class RdRowIcon extends StatelessWidget {
  const RdRowIcon(this.icon, {super.key, this.color, this.background});

  final IconData icon;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: background ?? p.soft,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: color ?? p.softText),
    );
  }
}

/// A list row with a switch (Benachrichtigungen, "Noten importieren"): the
/// whole row toggles, the switch keeps the theme's white knob.
class RdSwitchRow extends StatelessWidget {
  const RdSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final onChanged = this.onChanged;
    return RdListRow(
      title: title,
      subtitle: subtitle,
      showChevron: false,
      trailing: Switch.adaptive(value: value, activeTrackColor: p.primary, onChanged: onChanged),
      onTap: onChanged == null ? null : () => onChanged(!value),
    );
  }
}

/// Soft box with a short note ("Lass diese Seite offen …", the summary of
/// "Neuer Termin").
class RdHintBox extends StatelessWidget {
  const RdHintBox(this.text, {super.key, this.liveRegion = false});

  final String text;

  /// Read out again when the text changes.
  final bool liveRegion;

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    return Semantics(
      liveRegion: liveRegion,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: p.soft, borderRadius: BorderRadius.circular(14)),
        child: Text(text, style: TextStyle(fontSize: 14, color: p.softText, height: 1.35)),
      ),
    );
  }
}

/// Page frame of the new design: page background, safe area, pull to
/// refresh and a scrolling column with the large title.
///
/// [head] sits above [children] (the group chip of the main tabs). On phones
/// the page opens scrolled just past it, so the title is on top as before;
/// a short swipe down brings it into view. With the sidebar it simply shows.
class RdPage extends StatefulWidget {
  const RdPage({
    super.key,
    required this.children,
    this.head,
    this.onRefresh,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 32),
    this.maxWidth = 720,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.bottomNavigationBar,
    this.controller,
  });

  final List<Widget> children;

  /// Tucked away above the title on narrow screens until the user pulls down.
  final Widget? head;

  final Future<void> Function()? onRefresh;
  final EdgeInsets padding;

  /// Scroll position kept elsewhere (the Verwaltung list on wide screens).
  final ScrollController? controller;

  /// "Neuer Termin" etc.
  final Widget? floatingActionButton;

  /// E.g. `centerFloat` for a wide step button ("Weiter", "Übergeben").
  final FloatingActionButtonLocation? floatingActionButtonLocation;

  /// Docked footer bar below the scrollable page body.
  final Widget? bottomNavigationBar;

  /// Content width on tablets and desktops.
  final double maxWidth;

  @override
  State<RdPage> createState() => _RdPageState();
}

/// [RdPage] for a long list: [header] on top like the children of
/// [RdPage], then [slivers] (e.g. a [RdSliverGroupedList]) that are only
/// built where they are on screen.
class RdSliverPage extends StatelessWidget {
  const RdSliverPage({
    super.key,
    required this.header,
    required this.slivers,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 32),
    this.maxWidth = 720,
  });

  final List<Widget> header;
  final List<Widget> slivers;
  final EdgeInsets padding;

  /// Content width on tablets and desktops.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.rd.bg,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Centered at [maxWidth] like [RdPage].
            final inner = constraints.maxWidth - padding.horizontal;
            final extra = inner > maxWidth ? (inner - maxWidth) / 2 : 0.0;
            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: padding.copyWith(left: padding.left + extra, right: padding.right + extra),
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: header),
                      ),
                      ...slivers,
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RdPageState extends State<RdPage> {
  final _headKey = GlobalKey();
  ScrollController? _own;

  /// Height the page starts scrolled by (the head and its gap); 0 when the
  /// head shows from the start.
  double _tucked = 0;

  bool get _tucks =>
      widget.head != null && widget.controller == null && MediaQuery.sizeOf(context).width < rdSidebarBreakpoint;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_own != null || !_tucks) return;
    // First guess before layout (chip 40 + gap 14, more with large text);
    // corrected to the measured height right after the first frame.
    final chip = 16 + MediaQuery.textScalerOf(context).scale(14) * 1.3;
    _tucked = (chip < 40 ? 40.0 : chip) + 14;
    _own = ScrollController(initialScrollOffset: _tucked);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    if (!mounted) return;
    final box = _headKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final height = box.size.height;
    if ((height - _tucked).abs() < 0.5) return;
    final c = _own!;
    final untouched = c.hasClients && (c.offset - _tucked).abs() < 0.5;
    setState(() => _tucked = height);
    if (untouched) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && c.hasClients) c.jumpTo(height.clamp(0, c.position.maxScrollExtent));
      });
    }
  }

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rd;
    final tucks = _own != null && _tucks;
    Widget content(double minHeight) => Center(
      child: ConstrainedBox(
        // Enough room to scroll the head away even on a short page.
        constraints: BoxConstraints(maxWidth: widget.maxWidth, minHeight: minHeight),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.head != null) KeyedSubtree(key: _headKey, child: widget.head!),
            ...widget.children,
          ],
        ),
      ),
    );
    Widget list = LayoutBuilder(
      builder: (context, constraints) => ListView(
        controller: widget.controller ?? (tucks ? _own : null),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: widget.padding,
        children: [
          content(
            tucks && constraints.hasBoundedHeight
                ? (constraints.maxHeight - widget.padding.vertical + _tucked).clamp(0, double.infinity)
                : 0,
          ),
        ],
      ),
    );
    if (widget.onRefresh != null) {
      list = RefreshIndicator(
        color: p.primary,
        backgroundColor: p.surface,
        onRefresh: widget.onRefresh!,
        child: list,
      );
    }
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(bottom: false, child: list),
      floatingActionButton: widget.floatingActionButton,
      floatingActionButtonLocation: widget.floatingActionButtonLocation,
      bottomNavigationBar: widget.bottomNavigationBar,
    );
  }
}
