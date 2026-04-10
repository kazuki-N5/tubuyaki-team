// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_message.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

ChatMessage _$ChatMessageFromJson(Map<String, dynamic> json) {
  return _ChatMessage.fromJson(json);
}

/// @nodoc
mixin _$ChatMessage {
  @HiveField(0)
  String get text => throw _privateConstructorUsedError;
  @HiveField(1)
  DateTime get createdAt => throw _privateConstructorUsedError;
  @HiveField(2)
  bool get isFromUser => throw _privateConstructorUsedError;
  @HiveField(3)
  String? get characterId => throw _privateConstructorUsedError;
  @HiveField(4)
  int? get promptTokens => throw _privateConstructorUsedError;
  @HiveField(5)
  int? get responseTokens => throw _privateConstructorUsedError;
  @HiveField(6)
  int? get totalTokens => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $ChatMessageCopyWith<ChatMessage> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ChatMessageCopyWith<$Res> {
  factory $ChatMessageCopyWith(
          ChatMessage value, $Res Function(ChatMessage) then) =
      _$ChatMessageCopyWithImpl<$Res, ChatMessage>;
  @useResult
  $Res call(
      {@HiveField(0) String text,
      @HiveField(1) DateTime createdAt,
      @HiveField(2) bool isFromUser,
      @HiveField(3) String? characterId,
      @HiveField(4) int? promptTokens,
      @HiveField(5) int? responseTokens,
      @HiveField(6) int? totalTokens});
}

/// @nodoc
class _$ChatMessageCopyWithImpl<$Res, $Val extends ChatMessage>
    implements $ChatMessageCopyWith<$Res> {
  _$ChatMessageCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? text = null,
    Object? createdAt = null,
    Object? isFromUser = null,
    Object? characterId = freezed,
    Object? promptTokens = freezed,
    Object? responseTokens = freezed,
    Object? totalTokens = freezed,
  }) {
    return _then(_value.copyWith(
      text: null == text
          ? _value.text
          : text // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: null == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      isFromUser: null == isFromUser
          ? _value.isFromUser
          : isFromUser // ignore: cast_nullable_to_non_nullable
              as bool,
      characterId: freezed == characterId
          ? _value.characterId
          : characterId // ignore: cast_nullable_to_non_nullable
              as String?,
      promptTokens: freezed == promptTokens
          ? _value.promptTokens
          : promptTokens // ignore: cast_nullable_to_non_nullable
              as int?,
      responseTokens: freezed == responseTokens
          ? _value.responseTokens
          : responseTokens // ignore: cast_nullable_to_non_nullable
              as int?,
      totalTokens: freezed == totalTokens
          ? _value.totalTokens
          : totalTokens // ignore: cast_nullable_to_non_nullable
              as int?,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$ChatMessageImplCopyWith<$Res>
    implements $ChatMessageCopyWith<$Res> {
  factory _$$ChatMessageImplCopyWith(
          _$ChatMessageImpl value, $Res Function(_$ChatMessageImpl) then) =
      __$$ChatMessageImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {@HiveField(0) String text,
      @HiveField(1) DateTime createdAt,
      @HiveField(2) bool isFromUser,
      @HiveField(3) String? characterId,
      @HiveField(4) int? promptTokens,
      @HiveField(5) int? responseTokens,
      @HiveField(6) int? totalTokens});
}

/// @nodoc
class __$$ChatMessageImplCopyWithImpl<$Res>
    extends _$ChatMessageCopyWithImpl<$Res, _$ChatMessageImpl>
    implements _$$ChatMessageImplCopyWith<$Res> {
  __$$ChatMessageImplCopyWithImpl(
      _$ChatMessageImpl _value, $Res Function(_$ChatMessageImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? text = null,
    Object? createdAt = null,
    Object? isFromUser = null,
    Object? characterId = freezed,
    Object? promptTokens = freezed,
    Object? responseTokens = freezed,
    Object? totalTokens = freezed,
  }) {
    return _then(_$ChatMessageImpl(
      text: null == text
          ? _value.text
          : text // ignore: cast_nullable_to_non_nullable
              as String,
      createdAt: null == createdAt
          ? _value.createdAt
          : createdAt // ignore: cast_nullable_to_non_nullable
              as DateTime,
      isFromUser: null == isFromUser
          ? _value.isFromUser
          : isFromUser // ignore: cast_nullable_to_non_nullable
              as bool,
      characterId: freezed == characterId
          ? _value.characterId
          : characterId // ignore: cast_nullable_to_non_nullable
              as String?,
      promptTokens: freezed == promptTokens
          ? _value.promptTokens
          : promptTokens // ignore: cast_nullable_to_non_nullable
              as int?,
      responseTokens: freezed == responseTokens
          ? _value.responseTokens
          : responseTokens // ignore: cast_nullable_to_non_nullable
              as int?,
      totalTokens: freezed == totalTokens
          ? _value.totalTokens
          : totalTokens // ignore: cast_nullable_to_non_nullable
              as int?,
    ));
  }
}

/// @nodoc
@JsonSerializable()
@HiveType(typeId: 1, adapterName: 'ChatMessageAdapter')
class _$ChatMessageImpl implements _ChatMessage {
  const _$ChatMessageImpl(
      {@HiveField(0) required this.text,
      @HiveField(1) required this.createdAt,
      @HiveField(2) this.isFromUser = true,
      @HiveField(3) this.characterId,
      @HiveField(4) this.promptTokens,
      @HiveField(5) this.responseTokens,
      @HiveField(6) this.totalTokens});

  factory _$ChatMessageImpl.fromJson(Map<String, dynamic> json) =>
      _$$ChatMessageImplFromJson(json);

  @override
  @HiveField(0)
  final String text;
  @override
  @HiveField(1)
  final DateTime createdAt;
  @override
  @JsonKey()
  @HiveField(2)
  final bool isFromUser;
  @override
  @HiveField(3)
  final String? characterId;
  @override
  @HiveField(4)
  final int? promptTokens;
  @override
  @HiveField(5)
  final int? responseTokens;
  @override
  @HiveField(6)
  final int? totalTokens;

  @override
  String toString() {
    return 'ChatMessage(text: $text, createdAt: $createdAt, isFromUser: $isFromUser, characterId: $characterId, promptTokens: $promptTokens, responseTokens: $responseTokens, totalTokens: $totalTokens)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ChatMessageImpl &&
            (identical(other.text, text) || other.text == text) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.isFromUser, isFromUser) ||
                other.isFromUser == isFromUser) &&
            (identical(other.characterId, characterId) ||
                other.characterId == characterId) &&
            (identical(other.promptTokens, promptTokens) ||
                other.promptTokens == promptTokens) &&
            (identical(other.responseTokens, responseTokens) ||
                other.responseTokens == responseTokens) &&
            (identical(other.totalTokens, totalTokens) ||
                other.totalTokens == totalTokens));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, text, createdAt, isFromUser,
      characterId, promptTokens, responseTokens, totalTokens);

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$ChatMessageImplCopyWith<_$ChatMessageImpl> get copyWith =>
      __$$ChatMessageImplCopyWithImpl<_$ChatMessageImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ChatMessageImplToJson(
      this,
    );
  }
}

abstract class _ChatMessage implements ChatMessage {
  const factory _ChatMessage(
      {@HiveField(0) required final String text,
      @HiveField(1) required final DateTime createdAt,
      @HiveField(2) final bool isFromUser,
      @HiveField(3) final String? characterId,
      @HiveField(4) final int? promptTokens,
      @HiveField(5) final int? responseTokens,
      @HiveField(6) final int? totalTokens}) = _$ChatMessageImpl;

  factory _ChatMessage.fromJson(Map<String, dynamic> json) =
      _$ChatMessageImpl.fromJson;

  @override
  @HiveField(0)
  String get text;
  @override
  @HiveField(1)
  DateTime get createdAt;
  @override
  @HiveField(2)
  bool get isFromUser;
  @override
  @HiveField(3)
  String? get characterId;
  @override
  @HiveField(4)
  int? get promptTokens;
  @override
  @HiveField(5)
  int? get responseTokens;
  @override
  @HiveField(6)
  int? get totalTokens;
  @override
  @JsonKey(ignore: true)
  _$$ChatMessageImplCopyWith<_$ChatMessageImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
