import '../../features/auth/data/repositories/mock_auth_repository_impl.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';

class AppDependencies {
  AppDependencies._({required this.authUseCases});

  final AuthUseCases authUseCases;

  factory AppDependencies.bootstrap() {
    final repository = MockAuthRepositoryImpl();
    return AppDependencies._(
      authUseCases: AuthUseCases.fromRepository(repository),
    );
  }
}
