import 'package:flutter_project_starter_template/database_sqlite3/tables/submissions/submission_schema.dart';
import 'package:flutter_project_starter_template/database/tables/submissions/submission_schema.dart' as sqf;

/// Represents the API response model for submission data.
class TaskSubmissionHistory {
  final int? xInstanceId;
  final List<SubmissionDataItem>? submissionData;
  final dynamic submissionHistory;
  final dynamic caseSummary;
  final List<String>? tags;

  SubmissionSchema get toSchema => SubmissionSchema(
        xInstanceId: xInstanceId,
        submissionData: submissionData,
        submissionHistory: submissionHistory,
        caseSummary: caseSummary,
        tags: tags,
      );

  sqf.SubmissionSchema get toSchemaSqf => sqf.SubmissionSchema(
    xInstanceId: xInstanceId,
    submissionData: submissionData,
    submissionHistory: submissionHistory,
    caseSummary: caseSummary,
    tags: tags,
  );

  const TaskSubmissionHistory({
    this.xInstanceId,
    this.submissionData,
    this.submissionHistory,
    this.caseSummary,
    this.tags,
  });

  /// Creates an instance from JSON.
  factory TaskSubmissionHistory.fromJson(Map<String, dynamic> json) {
    try {
      return TaskSubmissionHistory(
        xInstanceId: json['instance_id'] as int?,
        submissionData: (json['submission_data'] as List<dynamic>?)
            ?.map((e) => SubmissionDataItem.fromJson((e)))
            .toList(),
        submissionHistory: json['submission_history'],
        caseSummary: json['case_summary'],
        tags:
            (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList(),
      );
    } catch (e) {
      return TaskSubmissionHistory();
    }
  }

  /// Converts the instance to a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'xInstanceId': xInstanceId,
      'submissionData': submissionData?.map((e) => e.toJson()).toList(),
      'submissionHistory': submissionHistory?.map((e) => e.toJson()).toList(),
      'caseSummary': caseSummary?.map((e) => e.toJson()).toList(),
      'tags': tags,
    };
  }
}

class SubmissionDataItem {
  final TQuestion? question; // For multilingual questions
  final String? answer;
  final String? type;
  final String? name;
  final TLabel? label;
  final Map<String, SelectedItem>? selected; // For `selected` field
  final List<SubmissionDataItem>? elements; // For nested elements in groups

  SubmissionDataItem({
    this.question,
    this.answer,
    this.type,
    this.name,
    this.label,
    this.selected,
    this.elements,
  });

  /// Factory constructor to create an instance from a JSON map.
  factory SubmissionDataItem.fromJson(Map<String, dynamic> json) {
    try {
      return SubmissionDataItem(
        question: json['question'] != null
            ? json['question'] is String
                ? TQuestion.fromJson({
                    'SQL': json['question'],
                    'English': json['question'],
                    'Bangla': json['question'],
                    'Nepali': json['question'],
                    'default': json['question'],
                  })
                : TQuestion.fromJson((json['question']))
            : null,
        answer: json['answer'] as String?,
        type: json['type'] as String?,
        name: json['name'] as String?,
        label: json['label'] != null
            ? json['label'] is String
                ? TLabel.fromJson({
                    'SQL': json['label'],
                    'English': json['label'],
                    'Bangla': json['label'],
                    'Nepali': json['label'],
                    'default': json['label'],
                  })
                : TLabel.fromJson(json['label'])
            : null,
        selected: null,
        // selected: json['selected'] != null
        //     ? (json['selected'] as Map<String, dynamic>?)?.map(
        //         (key, value) => MapEntry(
        //           key,
        //           SelectedItem.fromJson(value as Map<String, dynamic>),
        //         ),
        //       )
        //     : null,
        elements: (json['elements'] as List<dynamic>?)
            ?.map((e) => SubmissionDataItem.fromJson(e))
            .toList(),
      );
    } catch (e) {
      return SubmissionDataItem();
    }
  }

  /// Converts the instance to a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'question': question?.toJson(),
      'answer': answer,
      'type': type,
      'name': name,
      'label': label?.toJson(),
      'selected': selected?.map((key, value) => MapEntry(key, value.toJson())),
      'elements': elements?.map((e) => e.toJson()).toList(),
    };
  }

  @override
  List<Object?> get props =>
      [question, answer, type, name, label, selected, elements];
}

/// Represents the `selected` items in the JSON.
class SelectedItem {
  final String? name;
  final Map<String, String>? label;

  SelectedItem({this.name, this.label});

  factory SelectedItem.fromJson(Map<String, dynamic> json) {
    return SelectedItem(
      name: json['name'] as String?,
      label: (json['label'] as Map<String, dynamic>?)
          ?.map((key, value) => MapEntry(key, value.toString())),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'label': label,
    };
  }

  @override
  List<Object?> get props => [name, label];
}

class TQuestion {
  final String? sql;
  final String? english;
  final String? bangla;
  final String? nepali;
  final String? defaultQn;

  TQuestion({
    this.sql,
    this.english,
    this.bangla,
    this.nepali,
    this.defaultQn,
  });

  factory TQuestion.fromJson(Map<String, dynamic> json) {
    return TQuestion(
      sql: json['SQL'],
      english: json['English'] ??
          json['English (en)'] ??
          json['English (EN)'] ??
          json['Eng (Eng)'] ??
          json['english (eng)'],
      nepali: json['Nepali'] ??
          json['Nepali (NEP)'] ??
          json['Nepali (NE)'] ??
          json['Nepali (Nep)'],
      bangla: json['Bangla'] ?? json['bangladeshi (bangla)'],
      defaultQn: json['default'] ??
          json['English'] ??
          json['English (en)'] ??
          json['English (EN)'] ??
          json['Eng (Eng)'] ??
          json['english (eng)'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'SQL': sql,
      'English': english,
      'Bangla': bangla,
      'Nepali': nepali,
      'default': defaultQn,
    };
  }
}

class TLabel {
  final String? sql;
  final String? english;
  final String? bangla;
  final String? nepali;
  final String? defaultLBL;

  TLabel({
    this.sql,
    this.english,
    this.bangla,
    this.nepali,
    this.defaultLBL,
  });

  factory TLabel.fromJson(Map<String, dynamic> json) {
    return TLabel(
      sql: json['SQL'],
      english: json['English'] ??
          json['English (en)'] ??
          json['English (EN)'] ??
          json['Eng (Eng)'],
      nepali: json['Nepali'] ??
          json['Nepali (NEP)'] ??
          json['Nepali (NE)'] ??
          json['Nepali (Nep)'],
      bangla: json['Bangla'],
      defaultLBL: json['default'] ??
          json['English'] ??
          json['English (en)'] ??
          json['English (EN)'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'SQL': sql,
      'English': english,
      'Bangla': bangla,
      'Nepali': nepali,
      'default': defaultLBL,
    };
  }
}

final dummySubmissions = [
  {
    "instance_id": 555863,
    "submission_data": [
      {
        "name": "ad_location_group",
        "type": "group",
        "label": {
          "SQL": "ad_location_group",
          "Bangla": "Location",
          "English": "Location"
        },
        "elements": [
          {
            "name": "ad_site",
            "type": "select one",
            "answer": "C11",
            "question": {
              "SQL": "ad_site",
              "Bangla": "সাইট/ক্যাম্প",
              "English": "Site or Camp"
            },
            "selected": {
              "C11": {
                "name": "C11",
                "label": {
                  "SQL": "Camp 11",
                  "Bangla": "Camp 11",
                  "English": "Camp 11",
                  "default": "C11"
                }
              }
            }
          },
          {
            "name": "ad_block",
            "type": "select one",
            "answer": "C11_B",
            "question": {
              "SQL": "ad_block",
              "Bangla": "ব্লক",
              "English": "Block"
            },
            "selected": {
              "C11_B": {
                "name": "C11_B",
                "label": {
                  "SQL": "B",
                  "Bangla": "B",
                  "English": "B",
                  "default": "C11_B"
                }
              }
            }
          },
          {
            "name": "ad_sub_block",
            "type": "select one",
            "answer": "",
            "question": {
              "SQL": "ad_sub_block",
              "Bangla": "সাব্‌-ব্লক",
              "English": "Sub-block"
            }
          },
          {
            "name": "ad_location",
            "type": "calculate",
            "answer": " Sub-block ",
            "question": {
              "SQL": "ad_location",
              "Bangla": "তথ্য সংযোজন- লোকেশন",
              "English": "Add Info - Location"
            }
          }
        ]
      },
      {
        "name": "additional_info",
        "type": "group",
        "label": {
          "SQL": "additional_info",
          "Bangla": "অতিরিক্ত তথ্যাবলি",
          "English": "Additional Information"
        },
        "elements": [
          {
            "name": "ad_feedback_category",
            "type": "select one",
            "answer": "sd",
            "question": {
              "SQL": "ad_feedback_category",
              "Bangla": "ফিড্‌ব্যাকের ধরণ",
              "English": "Feedback Category"
            },
            "selected": {
              "sd": {
                "name": "sd",
                "label": {
                  "SQL": "Site Development",
                  "Bangla": "Site Development",
                  "English": "Site Development",
                  "default": "sd"
                }
              }
            }
          },
          {
            "name": "ad_feedback_about",
            "type": "select one",
            "answer": "slope",
            "question": {
              "SQL": "ad_feedback_about",
              "Bangla": "ফিড্‌ব্যাকটি কি সম্পর্কিত?",
              "English": "What is the feedback about?"
            },
            "selected": {
              "slope": {
                "name": "slope",
                "label": {
                  "SQL": "Slope Protection (erosion)",
                  "Bangla": "স্লোপ/ খাড়া স্থান সুরক্ষা ( ক্ষয়রোধ)",
                  "English": "Slope Protection (erosion)",
                  "default": "slope"
                }
              }
            }
          },
          {
            "name": "ad_feedback_issue",
            "type": "select one",
            "answer": "slope_damaged",
            "question": {
              "SQL": "ad_feedback_issue",
              "Bangla": "ইস্যূ/সমস্যাটি কি?",
              "English": "What is the issue?"
            },
            "selected": {
              "slope_damaged": {
                "name": "slope_damaged",
                "label": {
                  "SQL": "Damaged, broken, or needs improvement",
                  "Bangla": "ক্ষতিগ্রস্থ, ভাঙ্গা বা উন্নতির প্রয়োজন",
                  "English": "Damaged, broken, or needs improvement",
                  "default": "slope_damaged"
                }
              }
            }
          },
          {
            "name": "ad_agency",
            "type": "select one",
            "answer": "",
            "question": {
              "SQL": "ad_agency",
              "Bangla": "দায়িত্বরত এজেন্সি/সংস্থার নাম",
              "English": "Which agency is responsible?"
            }
          },
          {
            "name": "ad_facility_code_exist",
            "type": "select one",
            "answer": "",
            "question": {"English": "Does the facility have a code?"}
          },
          {
            "name": "ad_facility_code",
            "type": "text",
            "answer": "",
            "question": {
              "SQL": "ad_facility_code",
              "Bangla": "ফেসিলিটি/সুবিধাটির কোড",
              "English": "Facility Code"
            }
          },
          {
            "name": "ad_geopoint",
            "type": "geopoint",
            "answer": "21.1847322 92.1570151 -41.400001525878906 1.5",
            "question": {
              "SQL": "ad_geopoint",
              "Bangla": "সামঞ্জস্যপূর্ণ জিওপয়েন্ট/জিওলোকেশন",
              "English": "Relevant Geopoint"
            }
          },
          {
            "name": "ad_facility_desc",
            "type": "note",
            "answer": "",
            "question": {
              "SQL": "ad_facility_desc",
              "Bangla": "ফেসিলিটি/সুবিধাটির কোড এর বিবরণ",
              "English": "Facility Code Description"
            }
          },
          {
            "name": "ad_description",
            "type": "calculate",
            "answer":
                "Slope Protection (erosion) - Damaged, broken, or needs improvement",
            "question": {
              "SQL": "ad_description",
              "Bangla": "তথ্য সংযোজন- বিবরণ",
              "English": "Add Info - Description"
            }
          }
        ]
      },
      {
        "name": "ad_note",
        "type": "text",
        "answer": "",
        "question": {
          "SQL": "ad_note",
          "Bangla": "তথ্য সংযোজন - নোট/সংক্ষেপে ইস্যূটির বিবরণ লিখুন",
          "English": "Add Info - Note"
        }
      },
      {
        "name": "metadata",
        "type": "group",
        "label": "Form MetaData",
        "elements": [
          {
            "name": "",
            "type": "submission_time",
            "answer": "2025-03-18T09:15:51",
            "question": "Submission Time"
          },
          {
            "name": "",
            "type": "submitted_by",
            "answer": "mullah",
            "question": "Submitted by"
          },
          {
            "name": "instanceID",
            "type": "calculate",
            "answer": "uuid:18f92c7d-e16b-4dba-b982-9c1c55905374",
            "question": "instanceID"
          },
          {
            "name": "__version__",
            "type": "calculate",
            "answer": "vq6nyKmZE85GnL8x2mKNzH",
            "question": "__version__"
          },
          {
            "name": "end",
            "type": "end",
            "answer": "2025-03-18T14:49:48.596+06:00",
            "question": {"English": "Add info End"}
          },
          {
            "name": "start",
            "type": "start",
            "answer": "2025-03-18T14:48:53.788+06:00",
            "question": {"English": "Add Info Start"}
          },
          {
            "name": "add_info",
            "type": "today",
            "answer": "2025-03-18",
            "question": {"English": "Add Info Date"}
          }
        ]
      }
    ],
    "submission_history": [
      {
        "id": 599339,
        "history_type": "workflow",
        "comment":
            "We referred their problem to the service provider but there was no response within the deadline. We should apologize to the person. We can offer to try again and make a new report if they want.",
        "reason": "No Response",
        "reason_id": 1811,
        "date": "2025-05-15T01:25:19.922044Z",
        "get_new_status_display": [4, "In Progress"],
        "user_id": 3975,
        "user_name": "mayrshad",
        "type": "review",
        "user_full_name": "No Response Received from Agency",
        "user_profile_picture": "",
        "media_img": null,
        "custom_data": []
      },
      {
        "instance_id": 555863,
        "current_url": "/#/sites/24106/submission-detail/555863/",
        "previous_url": null,
        "current_form_name": "Add Info (CXB)",
        "previous_form_name": null,
        "date": "2025-03-18T09:15:55.438041Z",
        "comment": "",
        "get_new_status_display": "New Submission",
        "type": "submission",
        "user_id": 3974,
        "user_name": "mullah",
        "user_full_name": "Mohib Ullah",
        "user_profile_picture": "",
        "media_img": "",
        "can_delete": true,
        "task": {
          "id": 242549,
          "identifier": "CSM-0EC3CAD4",
          "link":
              "https://app.zitemanager.org/#/?tab=tasks&task=242549&task_id=CSM-0EC3CAD4"
        }
      },
      {
        "id": 525042,
        "history_type": "workflow",
        "comment": "Additional information required.",
        "reason": "",
        "reason_id": null,
        "date": "2025-03-16T08:36:25.581442Z",
        "get_new_status_display": [1, "Rejected"],
        "user_id": 3975,
        "user_name": "mayrshad",
        "type": "review",
        "user_full_name": "Additional Information needed for Referral",
        "user_profile_picture": "",
        "media_img": null,
        "custom_data": []
      },
      {
        "instance_id": 552889,
        "current_url": "/#/sites/24106/submission-detail/552889/",
        "previous_url": null,
        "current_form_name": "Open Ticket (CXB)",
        "previous_form_name": null,
        "date": "2025-03-16T08:35:42.521820Z",
        "comment": "",
        "get_new_status_display": "New Submission",
        "type": "submission",
        "user_id": 3975,
        "user_name": "mayrshad",
        "user_full_name": "Mohammad Ayrshad",
        "user_profile_picture": "",
        "media_img": "",
        "can_delete": true,
        "task": null
      }
    ],
    "case_summary": [
      {
        "question": "Ticket Type",
        "answer": "Feedback & Requests",
        "type": "select one"
      },
      {"question": "sector", "answer": "Site Development", "type": "calculate"},
      {
        "question": "description",
        "answer":
            "Slope Protection (erosion) - Damaged, broken, or needs improvement",
        "type": "calculate"
      },
      {"question": "Specific Information", "answer": "", "type": "calculate"},
      {
        "question": "Demographic",
        "answer": "34 year old Male ",
        "type": "calculate"
      },
      {"question": "Name", "answer": "Shah_Alam", "type": "calculate"},
      {
        "question": "ID # (Progres Indv or NID)",
        "answer": "T67-00246130",
        "type": "calculate"
      },
      {"question": "FCN #", "answer": "172078", "type": "calculate"},
      {"question": "Note", "answer": "", "type": "text"}
    ],
    "tags": []
  }
];
