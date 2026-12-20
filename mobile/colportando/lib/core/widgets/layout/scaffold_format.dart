import 'dart:ui';
import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_breakpoint.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_safe.dart';
import 'package:colportando/core/widgets/layout/responsive_grid.dart';
import 'package:colportando/core/widgets/display/skeleton_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

// Scaffold base y reutilizable para cualquier pantalla de la app.
class ScaffoldFormat extends StatefulWidget {
  final List<Widget> children;
  final String? titleAppBar;
  final Widget? leading;
  // Llave global para el formulario.
  final GlobalKey<FormState>? formKey;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Widget? bottomNavigationBar;
  final Future<void> Function()? onRefresh;
  final bool extendBody;
  // Activa la cuadrícula responsiva (ResponsiveGrid) para distribuir los elementos.
  final bool isResponsive;
  final bool isLoading;
  final Widget? skeletonItem;
  final int? skeletonCount;
  final MainAxisAlignment? mainAxisAlignment;

  const ScaffoldFormat({
    super.key,
    this.children = const [],
    this.titleAppBar,
    this.leading,
    this.formKey,
    this.actions,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.bottomNavigationBar,
    this.onRefresh,
    this.extendBody = false,
    this.isResponsive = false,
    this.isLoading = false,
    this.skeletonItem,
    this.skeletonCount,
    this.mainAxisAlignment,
  });

  @override
  State<ScaffoldFormat> createState() => _ScaffoldFormatState();
}

class _ScaffoldFormatState extends State<ScaffoldFormat> {
  bool _isFabVisible = true;

  bool _handleScrollNotification(UserScrollNotification notification) {
    final direction = notification.direction;
    if (direction == ScrollDirection.reverse && _isFabVisible) {
      setState(() => _isFabVisible = false);
    } else if (direction == ScrollDirection.forward && !_isFabVisible) {
      setState(() => _isFabVisible = true);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // Determina el contenido principal según si es cuadrícula responsiva o lista vertical estándar.
    final Widget columnContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: widget.mainAxisAlignment ?? MainAxisAlignment.start,
      children: widget.children,
    );
    final Widget mainContent =
        (widget.isResponsive && widget.children.isNotEmpty)
        ? ResponsiveGrid(
            items: widget.children,
            isLoading: widget.isLoading,
            skeletonItem: widget.skeletonItem,
            skeletonCount: widget.skeletonCount,
          )
        : (widget.isLoading
              ? SkeletonFormat(
                  isLoading: true,
                  child: widget.skeletonItem ?? columnContent,
                )
              : columnContent);

    // Ancho máximo: expande a desktopMaxWidth en escritorio o vista responsiva.
    final double effectiveMaxWidth =
        (AppBreakpoint.isDesktop(context) || widget.isResponsive)
        ? AppBreakpoint.desktopMaxWidth
        : AppBreakpoint.contentMaxWidth;

    // Muestra el botón de menú si el Scaffold padre (ej. MainNavigationScreen) tiene Drawer.
    final hasAncestorDrawer = Scaffold.maybeOf(context)?.hasDrawer ?? false;
    final menuColor = context.colorScheme.onSurface;
    final effectiveLeading =
        widget.leading ??
        (hasAncestorDrawer
            ? Center(
                child: ClipOval(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: AppColor.glassBlur,
                      sigmaY: AppColor.glassBlur,
                    ),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: AppColor.glassDecoration(
                        context,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: AppIcon.menu(color: menuColor),
                        onPressed: () => Scaffold.of(context).openDrawer(),
                      ),
                    ),
                  ),
                ),
              )
            : null);

    final hasAppBar =
        widget.titleAppBar != null ||
        effectiveLeading != null ||
        widget.actions != null;

    // Aplica SafeArea, padding estándar y scroll mediante AppSafe.
    final Widget rawContent = AppSafe(
      onRefresh: widget.onRefresh,
      maxWidth: effectiveMaxWidth,
      child: mainContent,
    );

    final Widget content = (hasAppBar || widget.floatingActionButton != null)
        ? NotificationListener<UserScrollNotification>(
            onNotification: _handleScrollNotification,
            child: rawContent,
          )
        : rawContent;

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final Widget? animatedFab = widget.floatingActionButton == null
        ? null
        : Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: IgnorePointer(
              ignoring: !_isFabVisible,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                offset: _isFabVisible ? Offset.zero : const Offset(0, 1.5),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: _isFabVisible ? 1 : 0,
                  child: widget.floatingActionButton!,
                ),
              ),
            ),
          );

    final Widget bodyContent = widget.formKey != null
        ? Form(key: widget.formKey, child: content)
        : content;

    final Widget effectiveBody = hasAppBar
        ? SafeArea(
            bottom: false,
            child: Column(
              children: [
                ClipRect(
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.bottomCenter,
                    heightFactor: _isFabVisible ? 1.0 : 0.0,
                    child: IgnorePointer(
                      ignoring: !_isFabVisible,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: _isFabVisible ? 1 : 0,
                        child: AppBar(
                          primary: false,
                          backgroundColor: Colors.transparent,
                          title: widget.titleAppBar != null
                              ? Text(widget.titleAppBar!)
                              : null,
                          actions: widget.actions,
                          leading: effectiveLeading,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: bodyContent,
                  ),
                ),
              ],
            ),
          )
        : bodyContent;

    final scaffold = Scaffold(
      backgroundColor: Colors.transparent,
      body: effectiveBody,
      floatingActionButton: animatedFab,
      floatingActionButtonLocation: widget.floatingActionButtonLocation,
      // Extiende el cuerpo para que el contenido se muestre detrás de la barra de navegación si se requiere.
      extendBody: widget.extendBody,
      // Barra de navegación inferior para navegar entre páginas.
      bottomNavigationBar: widget.bottomNavigationBar,
    );

    // En rutas apiladas pinta el degradado opaco para que CupertinoPageTransitionsBuilder deslice sin transparencias.
    if (Scaffold.maybeOf(context) != null) return scaffold;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppColor.backgroundGradient(context)),
      child: scaffold,
    );
  }
}
