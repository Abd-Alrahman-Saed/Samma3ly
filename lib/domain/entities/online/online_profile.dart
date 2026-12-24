import 'package:freezed_annotation/freezed_annotation.dart';

part 'online_profile.freezed.dart';
part 'online_profile.g.dart';

@freezed
abstract class OnlineProfile with _$OnlineProfile {
  const factory OnlineProfile({
    required String id,
    required String displayName,
    String? phone,
    @Default(false) bool isTeacher,
    @Default(false) bool isStudent,
    @Default(false) bool isOperator,
    @Default(false) bool isFounder,
    @Default(false) bool isMinorSelfDeclared,
    DateTime? guardianConsentConfirmedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _OnlineProfile;

  const OnlineProfile._();

  bool get hasDualRole => isTeacher && isStudent;
  bool get hasAnyRole => isTeacher || isStudent;

  factory OnlineProfile.fromJson(Map<String, dynamic> json) =>
      _$OnlineProfileFromJson(json);
}
