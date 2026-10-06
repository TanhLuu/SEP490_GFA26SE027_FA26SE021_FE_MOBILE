import 'package:go_router/go_router.dart';
import 'pages/payment_page.dart';

const paymentsPath = '/payments';
List<RouteBase> paymentRoutes() => [
  GoRoute(path: paymentsPath, builder: (_, _) => const PaymentsPage()),
  GoRoute(
    path: '/payments/membership/:id',
    builder: (_, s) => PaymentPage(membershipId: s.pathParameters['id']!),
  ),
];
