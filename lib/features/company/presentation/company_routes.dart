import 'package:go_router/go_router.dart';
import 'pages/company_page.dart';

const companyPath = '/company';
const companyAccessPath = '/company-access';
List<RouteBase> companyRoutes() => [
  GoRoute(path: companyPath, builder: (_, _) => const CompanyPage()),
];
