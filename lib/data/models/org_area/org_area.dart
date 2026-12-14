import '../plan/plan.dart';

/// Bereich „Organisation“ (plain models, no codegen): rows returned by the
/// `my_admin_orgs`, `get_org_groups`, `get_org_events`, `get_org_members`
/// and `get_org_admins` RPCs (supabase/sql/org_area.sql).

int? _int(Object? v) => v is int ? v : (v is num ? v.toInt() : int.tryParse('${v ?? ''}'));

String _str(Object? v) => v == null ? '' : '$v'.trim();

/// An organisation the signed-in user is an organisation lead of.
class OrgAreaOrg {
  const OrgAreaOrg({
    required this.id,
    required this.name,
    this.logoUrl,
    this.brandingText,
    this.groupCount = 0,
  });

  final int id;
  final String name;
  final String? logoUrl;
  final String? brandingText;
  final int groupCount;

  static OrgAreaOrg? fromJson(Map<String, dynamic> json) {
    final id = _int(json['id']);
    if (id == null) return null;
    return OrgAreaOrg(
      id: id,
      name: _str(json['name']),
      logoUrl: json['logo_url'] as String?,
      brandingText: json['branding_text'] as String?,
      groupCount: _int(json['group_count']) ?? 0,
    );
  }
}

/// A group (instance) of the organisation.
class OrgAreaGroup {
  const OrgAreaGroup({
    required this.id,
    required this.shortName,
    required this.longName,
    this.shares = true,
    this.memberCount,
    this.colorIndex = 0,
  });

  final int id;
  final String shortName;
  final String longName;

  /// The group shows its Termine and members in the organisation.
  final bool shares;

  /// Active members (null when the group does not share).
  final int? memberCount;

  /// Position in the organisation (stable colour per group).
  final int colorIndex;

  String get name => longName.isNotEmpty ? longName : shortName;

  /// Short label for dense views (PDF, calendar): the short name, else the
  /// first letters of the name.
  String get abbreviation {
    if (shortName.isNotEmpty && shortName.length <= 4) return shortName.toUpperCase();
    final words = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length >= 2) return (words[0][0] + words[1][0]).toUpperCase();
    return name.length <= 2 ? name.toUpperCase() : name.substring(0, 2).toUpperCase();
  }

  static List<OrgAreaGroup> listFromJson(Object? data) {
    if (data is! List) return const [];
    final result = <OrgAreaGroup>[];
    for (final row in data.whereType<Map>()) {
      final id = _int(row['id']);
      if (id == null) continue;
      result.add(OrgAreaGroup(
        id: id,
        shortName: _str(row['short_name']),
        longName: _str(row['long_name']),
        shares: row['shares'] != false,
        memberCount: _int(row['member_count']),
        colorIndex: result.length,
      ));
    }
    return result;
  }
}

/// A Termin of a group of the organisation (read only).
class OrgAreaEvent {
  const OrgAreaEvent({
    required this.id,
    required this.tenantId,
    required this.date,
    required this.title,
    this.typeName,
    this.startTime,
    this.endTime,
    this.allDay = false,
    this.durationDays,
    this.place,
    this.plan,
    this.extraPlans,
    this.typeId,
  });

  final int id;
  final int tenantId;

  /// Local start day/time (from `attendance.date`).
  final DateTime date;
  final String title;
  final String? typeName;
  final String? typeId;
  final String? startTime;
  final String? endTime;
  final bool allDay;
  final int? durationDays;
  final String? place;
  final Plan? plan;
  final List<Plan>? extraPlans;

  DateTime get day => DateTime(date.year, date.month, date.day);

  /// Last day of a multi-day Termin (the start day otherwise).
  DateTime get lastDay {
    final days = durationDays ?? 1;
    return days > 1 ? day.add(Duration(days: days - 1)) : day;
  }

  bool get hasPlan => (plan?.fields.isNotEmpty ?? false) || (extraPlans?.any((p) => p.fields.isNotEmpty) ?? false);

  int get planPoints => plan?.fields.length ?? 0;

  /// "09:30–11:30", "09:30" or "" (all-day).
  String get timeRange {
    if (allDay) return '';
    final s = _hhmm(startTime);
    final e = _hhmm(endTime);
    if (s.isEmpty) return '';
    return e.isEmpty ? s : '$s–$e';
  }

  static String _hhmm(String? t) {
    final v = (t ?? '').trim();
    if (v.isEmpty) return '';
    return v.length >= 5 ? v.substring(0, 5) : v;
  }

  /// Covers [d] (multi-day Termine cover each of their days).
  bool coversDay(DateTime d) {
    final x = DateTime(d.year, d.month, d.day);
    return !x.isBefore(day) && !x.isAfter(lastDay);
  }

  /// The Termin as [PlanAttendance] for the plan viewer.
  PlanAttendance toPlanAttendance({String? tenantName}) => PlanAttendance(
        id: id,
        tenantId: tenantId,
        date: date.toIso8601String(),
        durationDays: durationDays,
        plan: plan,
        extraPlans: extraPlans,
        typeId: typeId,
        typeInfo: title,
        startTime: startTime,
        tenantName: tenantName,
      );

  static OrgAreaEvent? fromJson(Map<String, dynamic> json) {
    final id = _int(json['id']);
    final tenantId = _int(json['tenant_id']);
    final date = DateTime.tryParse(_str(json['date']))?.toLocal();
    if (id == null || tenantId == null || date == null) return null;
    Plan? plan;
    final rawPlan = json['plan'];
    if (rawPlan is Map) {
      try {
        plan = Plan.fromJson(Map<String, dynamic>.from(rawPlan));
      } catch (_) {
        plan = null;
      }
    }
    List<Plan>? extra;
    final rawExtra = json['extra_plans'];
    if (rawExtra is List) {
      extra = [
        for (final e in rawExtra.whereType<Map>())
          if (_tryPlan(e) case final p?) p,
      ];
    }
    final typeName = _str(json['type_name']);
    final title = _str(json['title']);
    return OrgAreaEvent(
      id: id,
      tenantId: tenantId,
      date: date,
      title: title.isNotEmpty ? title : typeName,
      typeName: typeName.isEmpty ? null : typeName,
      typeId: json['type_id']?.toString(),
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      allDay: json['all_day'] == true,
      durationDays: _int(json['duration_days']),
      place: _str(json['place']).isEmpty ? null : _str(json['place']),
      plan: plan,
      extraPlans: extra,
    );
  }

  static Plan? _tryPlan(Map e) {
    try {
      return Plan.fromJson(Map<String, dynamic>.from(e));
    } catch (_) {
      return null;
    }
  }

  static List<OrgAreaEvent> listFromJson(Object? data) {
    if (data is! List) return const [];
    final list = [
      for (final row in data.whereType<Map>())
        if (fromJson(Map<String, dynamic>.from(row)) case final e?) e,
    ];
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }
}

/// One person of a group of the organisation (no contact data).
class OrgAreaMember {
  const OrgAreaMember({
    required this.id,
    required this.tenantId,
    required this.firstName,
    required this.lastName,
    this.instrument,
    this.globalPersonId,
    this.appId,
    this.role,
  });

  final int id;
  final int tenantId;
  final String firstName;
  final String lastName;
  final String? instrument;
  final String? globalPersonId;
  final String? appId;

  /// Role value of the linked account in this group (null = no account).
  final int? role;

  String get fullName => '$firstName $lastName'.trim();

  static List<OrgAreaMember> listFromJson(Object? data) {
    if (data is! List) return const [];
    return [
      for (final row in data.whereType<Map>())
        if (_int(row['id']) case final id?)
          if (_int(row['tenant_id']) case final tenantId?)
            OrgAreaMember(
              id: id,
              tenantId: tenantId,
              firstName: _str(row['first_name']),
              lastName: _str(row['last_name']),
              instrument: _str(row['instrument']).isEmpty ? null : _str(row['instrument']),
              globalPersonId: _str(row['global_person_id']).isEmpty ? null : _str(row['global_person_id']),
              appId: _str(row['app_id']).isEmpty ? null : _str(row['app_id']),
              role: _int(row['role']),
            ),
    ];
  }
}

/// A person merged across groups: same linked person (global id) or same
/// account appears once, with one entry per group.
class OrgAreaPerson {
  const OrgAreaPerson({required this.name, required this.memberships});

  final String name;
  final List<OrgAreaMember> memberships;

  /// Groups the person belongs to.
  Set<int> get tenantIds => {for (final m in memberships) m.tenantId};

  /// Merges [members] into persons, sorted by last name, then first name.
  static List<OrgAreaPerson> merge(List<OrgAreaMember> members) {
    final byKey = <String, List<OrgAreaMember>>{};
    for (final m in members) {
      final key = m.globalPersonId != null
          ? 'g:${m.globalPersonId}'
          : m.appId != null
              ? 'u:${m.appId}'
              : 'p:${m.tenantId}:${m.id}';
      byKey.putIfAbsent(key, () => []).add(m);
    }
    final persons = [
      for (final list in byKey.values) OrgAreaPerson(name: list.first.fullName, memberships: list),
    ];
    String sortKey(OrgAreaPerson p) =>
        '${p.memberships.first.lastName.toLowerCase()} ${p.memberships.first.firstName.toLowerCase()}';
    persons.sort((a, b) => sortKey(a).compareTo(sortKey(b)));
    return persons;
  }
}

/// Details of one membership: attendance of the last 12 months.
class OrgAreaMemberDetail {
  const OrgAreaMemberDetail({
    required this.id,
    required this.tenantId,
    this.instrument,
    this.role,
    this.joined,
    this.paused = false,
    this.total = 0,
    this.attended = 0,
    this.excused = 0,
    this.absent = 0,
    this.lastAttended,
  });

  final int id;
  final int tenantId;
  final String? instrument;
  final int? role;
  final DateTime? joined;
  final bool paused;

  /// Counted past Termine of the last 12 months.
  final int total;
  final int attended;
  final int excused;
  final int absent;
  final DateTime? lastAttended;

  /// Rounded percentage, null without counted Termine.
  int? get rate => total == 0 ? null : (attended / total * 100).round();

  static List<OrgAreaMemberDetail> listFromJson(Object? data) {
    if (data is! List) return const [];
    return [
      for (final row in data.whereType<Map>())
        if (_int(row['id']) case final id?)
          if (_int(row['tenant_id']) case final tenantId?)
            OrgAreaMemberDetail(
              id: id,
              tenantId: tenantId,
              instrument: _str(row['instrument']).isEmpty ? null : _str(row['instrument']),
              role: _int(row['role']),
              joined: DateTime.tryParse(_str(row['joined']))?.toLocal(),
              paused: row['paused'] == true,
              total: _int(row['total']) ?? 0,
              attended: _int(row['attended']) ?? 0,
              excused: _int(row['excused']) ?? 0,
              absent: _int(row['absent']) ?? 0,
              lastAttended: DateTime.tryParse(_str(row['last_attended']))?.toLocal(),
            ),
    ];
  }
}

/// An organisation lead (account).
class OrgAreaAdmin {
  const OrgAreaAdmin({required this.userId, required this.email, this.name});

  final String userId;
  final String email;
  final String? name;

  String get label => (name ?? '').isNotEmpty ? name! : email;

  static List<OrgAreaAdmin> listFromJson(Object? data) {
    if (data is! List) return const [];
    return [
      for (final row in data.whereType<Map>())
        if (_str(row['user_id']).isNotEmpty)
          OrgAreaAdmin(
            userId: _str(row['user_id']),
            email: _str(row['email']),
            name: _str(row['name']).isEmpty ? null : _str(row['name']),
          ),
    ];
  }
}
