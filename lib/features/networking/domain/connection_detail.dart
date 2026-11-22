import 'connection.dart';
import 'connection_context.dart';

final class ConnectionDetail {
  const ConnectionDetail(this.connection, {this.contexts = const []});
  final Connection connection;
  final List<ConnectionContext> contexts;
}
