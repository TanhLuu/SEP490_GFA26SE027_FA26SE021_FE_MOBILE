import 'package:go_router/go_router.dart';
import 'pages/company_page.dart';
import 'pages/business_registration_pages.dart';
import 'pages/verification_page.dart';

const companyPath = '/company';
const companyAccessPath = '/company-access';
const companyVerificationPath = '/company/verification';
const businessRegistrationsPath = '/business-registration';
bool isBusinessRegistrationLocation(String path) =>
    path == businessRegistrationsPath || path.startsWith('$businessRegistrationsPath/');
List<RouteBase> businessRegistrationRoutes() => [
  GoRoute(path: businessRegistrationsPath, builder: (_, _) => const BusinessRegistrationsPage()),
  GoRoute(
    path: '$businessRegistrationsPath/new',
    builder: (_, _) => const BusinessRegistrationPage(),
  ),
  GoRoute(
    path: '$businessRegistrationsPath/:id',
    builder: (_, state) => BusinessRegistrationPage(id: state.pathParameters['id']!),
  ),
];
List<RouteBase> companyRoutes() => [
  GoRoute(path: companyPath, builder: (_, _) => const CompanyPage()),
  GoRoute(path: companyVerificationPath, builder: (_, _) => const VerificationPage()),
];
