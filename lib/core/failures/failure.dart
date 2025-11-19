import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String errorMessage;

  const Failure(this.errorMessage);

  @override
  List<Object> get props => [errorMessage];
}

class ServerFailure extends Failure {
  const ServerFailure(super.errorMessage);
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.errorMessage);
}

class CacheFailure extends Failure {
  const CacheFailure(super.errorMessage);
}

class PermissionFailure extends Failure {
  const PermissionFailure(super.errorMessage);
}

class UnknownFailure extends Failure {
  const UnknownFailure(super.errorMessage);
}

