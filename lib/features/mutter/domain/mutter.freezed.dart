// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mutter.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

Mutter _$MutterFromJson(Map<String, dynamic> json) {
  return _Mutter.fromJson(json);
}

/// @nodoc
mixin _$Mutter {
  @HiveField(0)
  String get id => throw _privateConstructorUsedError;
  @HiveField(1)
  String get content => throw _privateConstructorUsedError;
  @HiveField(2)
  DateTime get createdAt => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $MutterCopyWith<Mutter> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MutterCopyWith<$Res> {
  factory $MutterCopyWith(Mutter value, $Res Function(Mutter) then) =
      _$MutterCopyWithImpl<$Res, Mutter>;
  @useResult
  $Res call(
      {@HiveField(0) String id,
      @HiveField(1) String content,
      @HiveField(2) DateTime createdAt});
}

/// @nodoc
class _$MutterCopyWithImpl<$Res, $Val extends Mutter>
    implements $MutterCopyWith<$Res> {
  _$MutterCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? content = null,
    Object? createdAt = null,
  }) {
    return _then(_value.copyWith(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      content: null == content
          ? _value.content
          : content // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: null == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$MutterImplCopyWith<$Res> implements $MutterCopyWith<$Res> {
  factory _$$MutterImplCopyWith(
          _$MutterImpl value, $Res Function(_$MutterImpl) then) =
      __$$MutterImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {@HiveField(0) String id,
      @HiveField(1) String content,
      @HiveField(2) DateTime createdAt});
}

/// @nodoc
class __$$MutterImplCopyWithImpl<$Res>
    extends _$MutterCopyWithImpl<$Res, _$MutterImpl>
    implements _$$MutterImplCopyWith<$Res> {
  __$$MutterImplCopyWithImpl(
      _$MutterImpl _value, $Res Function(_$MutterImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? content = null,
    Object? createdAt = null,
  }) {
    return _then(_$MutterImpl(
      id: null == id
          ? _value.id
          : id // ignore: cast_nullable_to_non_nullable
              as String,
      content: null == content
          ? _value.content
          : content // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: null == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
    ));
  }
}

/// @nodoc
@JsonSerializable()
@HiveType(typeId: 0, adapterName: 'MutterAdapter')
class _$MutterImpl implements _Mutter {
  const _$MutterImpl(
      {@HiveField(0) required this.id,
      @HiveField(1) required this.content,
      @HiveField(2) required this.createdAt});

  factory _$MutterImpl.fromJson(Map<String, dynamic> json) =>
      _$$MutterImplFromJson(json);

  @override
  @HiveField(0)
  final String id;
  @override
  @HiveField(1)
  final String content;
  @override
  @HiveField(2)
  final DateTime createdAt;

  @override
  String toString() {
    return 'Mutter(id: $id, content: $content, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MutterImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.content, content) || other.content == content) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, id, content, createdAt);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$MutterImplCopyWith<_$MutterImpl> get copyWith =>
      __$$MutterImplCopyWithImpl<_$MutterImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$MutterImplToJson(
      this,
    );
  }
}

abstract class _Mutter implements Mutter {
  const factory _Mutter(
      {@HiveField(0) required final String id,
      @HiveField(1) required final String content,
      @HiveField(2) required final DateTime createdAt}) = _$MutterImpl;

  factory _Mutter.fromJson(Map<String, dynamic> json) = _$MutterImpl.fromJson;

  @override
  @HiveField(0)
  String get id;
  @override
  @HiveField(1)
  String get content;
  @override
  @HiveField(2)
  DateTime get createdAt;
  @override
  @JsonKey(ignore: true)
  _$$MutterImplCopyWith<_$MutterImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
