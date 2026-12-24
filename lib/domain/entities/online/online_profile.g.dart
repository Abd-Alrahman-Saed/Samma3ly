// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'online_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OnlineProfile _$OnlineProfileFromJson(Map<String, dynamic> json) =>
    _OnlineProfile(
      id: json['id'] as String,
      displayName: json['displayName'] as String,
      phone: json['phone'] as String?,
      isTeacher: json['isTeacher'] as bool? ?? false,
      isStudent: json['isStudent'] as bool? ?? false,
      isOperator: json['isOperator'] as bool? ?? false,
      isFounder: json['isFounder'] as bool? ?? false,
      isMinorSelfDeclared: json['isMinorSelfDeclared'] as bool? ?? false,
      guardianConsentConfirmedAt: json['guardianConsentConfirmedAt'] == null
          ? null
          : DateTime.parse(json['guardianConsentConfirmedAt'] as String),
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$OnlineProfileToJson(_OnlineProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'displayName': instance.displayName,
      'phone': instance.phone,
      'isTeacher': instance.isTeacher,
      'isStudent': instance.isStudent,
      'isOperator': instance.isOperator,
      'isFounder': instance.isFounder,
      'isMinorSelfDeclared': instance.isMinorSelfDeclared,
      'guardianConsentConfirmedAt':
          instance.guardianConsentConfirmedAt?.toIso8601String(),
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };
