import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/route_scope.dart';

/// A sheet's own navigator, which holds only the pages of that sheet.
class SheetPagesNavigator extends Navigator {
  const SheetPagesNavigator({super.key, super.onGenerateInitialRoutes});
}

bool isSheetPage(BuildContext context) =>
    Navigator.maybeOf(context)?.widget is SheetPagesNavigator;

/// A sheet opened from inside another sheet goes over it, sized by the space
/// that sheet is shown in rather than squeezed among its pages.
NavigatorState sheetNavigatorOf(BuildContext context) {
  var navigator = Navigator.of(context);
  while (navigator.widget is SheetPagesNavigator) {
    navigator = navigator.context.findAncestorStateOfType<NavigatorState>()!;
  }
  return navigator;
}

/// The route of the page [context] is on and, for a page in a sheet, the
/// routes of the sheets carrying it.
Iterable<ModalRoute<Object?>> routesCarrying(BuildContext context) sync* {
  var route = routeOf(context);
  while (route != null) {
    yield route;
    final navigator = route.navigator;
    if (navigator == null ||
        !navigator.mounted ||
        navigator.widget is! SheetPagesNavigator) {
      return;
    }
    route = routeOf(navigator.context);
  }
}

/// Runs to 1 as a sheet covers a route.
class SheetCover extends ProxyAnimation {
  SheetCover._() : super(kAlwaysDismissedAnimation);

  final _betweenDetents = ValueNotifier(false);
  final _presses = ValueNotifier(0);
  final _actionFades = ValueNotifier(0);

  bool get hasActivePress => _presses.value > 0;

  late final Listenable snapshotChanges = Listenable.merge([
    _betweenDetents,
    _presses,
    _actionFades,
  ]);

  /// A visible bar action follows this cover's presentation in both directions.
  /// Moving between detents alone leaves the action fully hidden.
  VoidCallback registerActionFade() {
    _actionFades.value++;
    return () => _actionFades.value--;
  }

  /// Keep this page live until the last button finishes springing back.
  static VoidCallback holdForPress(BuildContext context) {
    // A page inside a sheet can slide independently of the sheet carrying it.
    final covers = routesCarrying(context).map(sheetCoverOfRoute).toList();
    for (final cover in covers) {
      cover._presses.value++;
    }
    return () {
      for (final cover in covers) {
        cover._presses.value--;
      }
      covers.clear();
    };
  }

  /// Whether the sheet is dragged or settling between its detents, which its
  /// presentation animation does not show.
  ValueListenable<bool> get betweenDetents => _betweenDetents;

  bool get isMoving => status.isAnimating || _betweenDetents.value;

  /// The scrim lets a touch reach the page only while the sheet leaves, and
  /// the page then has to show what the touch does. Glass would sample the
  /// snapshot.
  bool snapshotsPage({required bool glass, required bool touched}) =>
      !glass &&
      !touched &&
      isMoving &&
      !hasActivePress &&
      !(status.isAnimating && _actionFades.value > 0);
}

final _covers = Expando<SheetCover>();
final _noCover = SheetCover._();

SheetCover sheetCoverOfRoute(Route<dynamic> route) =>
    _covers[route] ??= SheetCover._();

/// Hands the route below the sheet's entrance, for it to step back behind.
mixin SheetCoverRouteMixin<T> on TransitionRoute<T> {
  SheetCover? _covered;

  @override
  void didChangePrevious(Route<dynamic>? previousRoute) {
    super.didChangePrevious(previousRoute);
    _uncover();
    if (previousRoute != null) {
      _covered = sheetCoverOfRoute(previousRoute)..parent = animation;
    }
  }

  set coverMoves(bool value) => _covered?._betweenDetents.value = value;

  void _uncover() {
    final covered = _covered;
    if (covered != null && covered.parent == animation) {
      covered.parent = kAlwaysDismissedAnimation;
    }
    covered?._betweenDetents.value = false;
    _covered = null;
  }

  @override
  void dispose() {
    _uncover();
    super.dispose();
  }
}

/// Runs to 1 as a sheet covers the page or sheet that [context] is on.
SheetCover sheetCoverOf(BuildContext context) {
  final route = routesCarrying(context).lastOrNull;
  return route == null ? _noCover : sheetCoverOfRoute(route);
}
