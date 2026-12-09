import 'package:go_router/go_router.dart';
import 'package:notice_board/features/notices/presentation/notices_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

/// One route: the brief has a single screen and no detail page.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const NoticesScreen(),
      ),
    ],
  );
}
