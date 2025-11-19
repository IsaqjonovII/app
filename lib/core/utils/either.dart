import 'dart:async';

abstract class Either<L, R> {
  const Either();

  B fold<B>(B Function(L left) ifLeft, B Function(R right) ifRight);

  bool isLeft() => fold((_) => true, (_) => false);
  bool isRight() => fold((_) => false, (_) => true);

  Either<L, B> map<B>(B Function(R right) f);
  Future<Either<L, B>> mapAsync<B>(Future<B> Function(R right) f);
  Either<B, R> mapLeft<B>(B Function(L left) f);

  Either<L, B> flatMap<B>(Either<L, B> Function(R right) f);
  Future<Either<L, B>> flatMapAsync<B>(Future<Either<L, B>> Function(R right) f);

  R? get right;
  L? get left;
}

class Left<L, R> extends Either<L, R> {
  final L _value;

  const Left(this._value);

  @override
  B fold<B>(B Function(L left) ifLeft, B Function(R right) ifRight) => ifLeft(_value);

  @override
  Either<L, B> map<B>(B Function(R right) f) => Left<L, B>(_value);

  @override
  Future<Either<L, B>> mapAsync<B>(Future<B> Function(R right) f) async => Left<L, B>(_value);

  @override
  Either<B, R> mapLeft<B>(B Function(L left) f) => Left<B, R>(f(_value));

  @override
  Either<L, B> flatMap<B>(Either<L, B> Function(R right) f) => Left<L, B>(_value);

  @override
  Future<Either<L, B>> flatMapAsync<B>(Future<Either<L, B>> Function(R right) f) async => Left<L, B>(_value);

  @override
  L? get left => _value;

  @override
  R? get right => null;
}

class Right<L, R> extends Either<L, R> {
  final R _value;

  const Right(this._value);

  @override
  B fold<B>(B Function(L left) ifLeft, B Function(R right) ifRight) => ifRight(_value);

  @override
  Either<L, B> map<B>(B Function(R right) f) => Right<L, B>(f(_value));

  @override
  Future<Either<L, B>> mapAsync<B>(Future<B> Function(R right) f) async => Right<L, B>(await f(_value));

  @override
  Either<B, R> mapLeft<B>(B Function(L left) f) => Right<B, R>(_value);

  @override
  Either<L, B> flatMap<B>(Either<L, B> Function(R right) f) => f(_value);

  @override
  Future<Either<L, B>> flatMapAsync<B>(Future<Either<L, B>> Function(R right) f) async => await f(_value);

  @override
  L? get left => null;

  @override
  R? get right => _value;
}

extension EitherExtension<L, R> on Either<L, R> {
  void either(void Function(L left) ifLeft, void Function(R right) ifRight) {
    fold(ifLeft, ifRight);
  }
}

