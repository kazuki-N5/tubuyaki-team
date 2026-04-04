// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'daily_summary.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
    'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models');

DailySummary _$DailySummaryFromJson(Map<String, dynamic> json) {
  return _DailySummary.fromJson(json);
}

/// @nodoc
mixin _$DailySummary {
  @HiveField(0)
  String get content => throw _privateConstructorUsedError;
  @HiveField(1)
  DateTime get date => throw _privateConstructorUsedError;
  @HiveField(2)
  Map<String, double> get emotionScores => throw _privateConstructorUsedError;

  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;
  @JsonKey(ignore: true)
  $DailySummaryCopyWith<DailySummary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $DailySummaryCopyWith<$Res> {
  factory $DailySummaryCopyWith(
          DailySummary value, $Res Function(DailySummary) then) =
      _$DailySummaryCopyWithImpl<$Res, DailySummary>;
  @useResult
  $Res call(
      {@HiveField(0) String content,
      @HiveField(1) DateTime date,
      @HiveField(2) Map<String, double> emotionScores});
}

/// @nodoc
class _$DailySummaryCopyWithImpl<$Res, $Val extends DailySummary>
    implements $DailySummaryCopyWith<$Res> {
  _$DailySummaryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? content = null,
    Object? date = null,
    Object? emotionScores = null,
  }) {
    return _then(_value.copyWith(
      content: null == content
          ? _value.content
          : content // ignore: cast_nullable_to_non_nullable
              as String,
      date: null == date
          ? _value.date
          : date // ignore: cast_nullable_to_non_nullable
              as DateTime,
      emotionScores: null == emotionScores
          ? _value.emotionScores
          : emotionScores // ignore: cast_nullable_to_non_nullable
              as Map<String, double>,
    ) as $Val);
  }
}

/// @nodoc
abstract class _$$DailySummaryImplCopyWith<$Res>
    implements $DailySummaryCopyWith<$Res> {
  factory _$$DailySummaryImplCopyWith(
          _$DailySummaryImpl value, $Res Function(_$DailySummaryImpl) then) =
      __$$DailySummaryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call(
      {@HiveField(0) String content,
      @HiveField(1) DateTime date,
      @HiveField(2) Map<String, double> emotionScores});
}

/// @nodoc
class __$$DailySummaryImplCopyWithImpl<$Res>
    extends _$DailySummaryCopyWithImpl<$Res, _$DailySummaryImpl>
    implements _$$DailySummaryImplCopyWith<$Res> {
  __$$DailySummaryImplCopyWithImpl(
      _$DailySummaryImpl _value, $Res Function(_$DailySummaryImpl) _then)
      : super(_value, _then);

  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? content = null,
    Object? date = null,
    Object? emotionScores = null,
  }) {
    return _then(_$DailySummaryImpl(
      content: null == content
          ? _value.content
          : content // ignore: cast_nullable_to_non_nullable
              as String,
      date: null == date
          ? _value.date
          : date // ignore: cast_nullable_to_non_nullable
              as DateTime,
      emotionScores: null == emotionScores
          ? _value._emotionScores
          : emotionScores // ignore: cast_nullable_to_non_nullable
              as Map<String, double>,
    ));
  }
}

/// @nodoc
@JsonSerializable()
@HiveType(typeId: 3, adapterName: 'DailySummaryAdapter')
class _$DailySummaryImpl implements _DailySummary {
  const _$DailySummaryImpl(
      {@HiveField(0) required this.content,
      @HiveField(1) required this.date,
      @HiveField(2) final Map<String, double> emotionScores = const {}})
      : _emotionScores = emotionScores;

  factory _$DailySummaryImpl.fromJson(Map<String, dynamic> json) =>
      _$$DailySummaryImplFromJson(json);

  @override
  @HiveField(0)
  final String content;
  @override
  @HiveField(1)
  final DateTime date;
  final Map<String, double> _emotionScores;
  @override
  @JsonKey()
  @HiveField(2)
  Map<String, double> get emotionScores {
    if (_emotionScores is EqualUnmodifiableMapView) return _emotionScores;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_emotionScores);
  }

  @override
  String toString() {
    return 'DailySummary(content: $content, date: $date, emotionScores: $emotionScores)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$DailySummaryImpl &&
            (identical(other.content, content) || other.content == content) &&
            (identical(other.date, date) || other.date == date) &&
            const DeepCollectionEquality()
                .equals(other._emotionScores, _emotionScores));
  }

  @JsonKey(ignore: true)
  @override
  int get hashCode => Object.hash(runtimeType, content, date,
      const DeepCollectionEquality().hash(_emotionScores));

  @JsonKey(ignore: true)
  @override
  @pragma('vm:prefer-inline')
  _$$DailySummaryImplCopyWith<_$DailySummaryImpl> get copyWith =>
      __$$DailySummaryImplCopyWithImpl<_$DailySummaryImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$DailySummaryImplToJson(
      this,
    );
  }
}

abstract class _DailySummary implements DailySummary {
  const factory _DailySummary(
          {@HiveField(0) required final String content,
          @HiveField(1) required final DateTime date,
          @HiveField(2) final Map<String, double> emotionScores}) =
      _$DailySummaryImpl;

  factory _DailySummary.fromJson(Map<String, dynamic> json) =
      _$DailySummaryImpl.fromJson;

  @override
  @HiveField(0)
  String get content;
  @override
  @HiveField(1)
  DateTime get date;
  @override
  @HiveField(2)
  Map<String, double> get emotionScores;
  @override
  @JsonKey(ignore: true)
  _$$DailySummaryImplCopyWith<_$DailySummaryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
