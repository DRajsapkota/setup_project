import 'dart:convert';

import 'package:flutter_project_starter_template/ui/features/todos/models/sumission_data.dart';

import '../../core/base_schema.dart';
import 'submissions_table.dart';

class SubmissionSchema extends BaseSchema<TaskSubmissionHistory> {
  SubmissionSchema({
    super.id,
    this.xInstanceId,
    this.submissionData,
    this.submissionHistory,
    this.caseSummary,
    this.tags,
  });

  final int? xInstanceId;
  final List<SubmissionDataItem>? submissionData;
  final dynamic submissionHistory;
  final dynamic caseSummary;
  final List<String>? tags;

  @override
  SubmissionSchema copy(
      {int? id,
      int? xInstanceId,
      List<SubmissionDataItem>? submissionData,
      dynamic submissionHistory,
      dynamic caseSummary,
      List<String>? tags}) {
    return SubmissionSchema(
      id: id ?? this.id,
      xInstanceId: xInstanceId ?? this.xInstanceId,
      submissionData: submissionData ?? this.submissionData,
      submissionHistory: submissionHistory ?? this.submissionHistory,
      caseSummary: caseSummary ?? this.caseSummary,
      tags: tags ?? this.tags,
    );
  }

  factory SubmissionSchema.fromJson(dynamic json) {
    if (json == null) return SubmissionSchema();
    return SubmissionSchema(
      id: json[SubmissionsTable.columnId],
      xInstanceId: json[SubmissionsTable.columnInstanceId],
      submissionData: json[SubmissionsTable.columnSubmissionData],
      submissionHistory: json[SubmissionsTable.columnHistory],
      caseSummary: json[SubmissionsTable.columnCaseSummary],
      tags: json[SubmissionsTable.columnTags],
    );
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      if (id != null) SubmissionsTable.columnId: id,
      if (xInstanceId != null) SubmissionsTable.columnInstanceId: xInstanceId,
      if (submissionData != null)
        SubmissionsTable.columnSubmissionData:
            jsonEncode(submissionData!.map((e) => e.toJson()).toList()),
      if (submissionHistory != null)
        SubmissionsTable.columnSubmissionData: jsonEncode(submissionHistory),
      if (caseSummary != null)
        SubmissionsTable.columnCaseSummary: jsonEncode(caseSummary),
      if (tags != null) SubmissionsTable.columnTags: jsonEncode(tags),
    };
  }

  @override
  TaskSubmissionHistory get toModel => TaskSubmissionHistory(
        xInstanceId: xInstanceId,
        submissionData: submissionData,
        submissionHistory: submissionHistory,
        caseSummary: caseSummary,
        tags: tags,
      );
}
