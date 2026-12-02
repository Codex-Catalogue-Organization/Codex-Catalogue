import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import '../core/theme/codex_tokens.dart';
import 'artifact.dart';
import 'codex_backdrop_style.dart';

enum ArchiveDivision {
  artifacts(
    label: 'Artifacts',
    pluralNoun: 'Logs',
    glyph: '⚱',
    subtitle: 'Catalogued anomalous relics & clairvoyance memory logs',
    firestoreCollection: null,
    accentColor: Color(0xFFD2A94C),
  ),
  realms(
    label: 'Realm',
    pluralNoun: 'Realms',
    glyph: '❖',
    subtitle: 'Charted planes, fractured domains & veiled territories',
    firestoreCollection: 'realms',
    accentColor: Color(0xFF7FA3C7),
  ),
  groupsOfInterest(
    label: 'Group of Interest',
    pluralNoun: 'Factions',
    glyph: '⚐',
    subtitle: 'Clandestine covenants, orders & rival organizations',
    firestoreCollection: 'groups_of_interest',
    accentColor: Color(0xFFA679CF),
  ),
  entities(
    label: 'Entities',
    pluralNoun: 'Entities',
    glyph: '◈',
    subtitle: 'Sentient anomalies, Wardens & Veil-born manifestations',
    firestoreCollection: 'entities',
    accentColor: Color(0xFFD0604A),
  );

  const ArchiveDivision({
    required this.label,
    required this.pluralNoun,
    required this.glyph,
    required this.subtitle,
    required this.firestoreCollection,
    required this.accentColor,
  });

  final String label;
  final String pluralNoun;
  final String glyph;
  final String subtitle;
  final String? firestoreCollection;
  final Color accentColor;

  String? get codePrefix => switch (this) {
    ArchiveDivision.artifacts => null,
    ArchiveDivision.realms => 'RLM',
    ArchiveDivision.groupsOfInterest => 'GOI',
    ArchiveDivision.entities => 'ENT',
  };

  List<String> get classificationOptions => switch (this) {
    ArchiveDivision.artifacts => const [],
    ArchiveDivision.realms => const ['Stable', 'Fractured', 'Sealed', 'Abyssal'],
    ArchiveDivision.groupsOfInterest => const [
      'Allied',
      'Neutral',
      'Clandestine',
      'Hostile',
    ],
    ArchiveDivision.entities => const [
      'Beneficial',
      'Harmless',
      'Elusive',
      'Hostile',
    ],
  };

  String formatNumberCode(int number) {
    final fourDigit = Artifact.formatFourDigitNumber(number);
    return codePrefix != null ? '$codePrefix-$fourDigit' : fourDigit;
  }

  static int? parseEntryNumber(String? entryCode) {
    if (entryCode == null) return null;
    final match = RegExp(r'(\d+)$').firstMatch(entryCode.trim());
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  String get originFieldLabel => switch (this) {
    ArchiveDivision.artifacts => 'Historical Origin',
    ArchiveDivision.realms => 'Planar Coordinate',
    ArchiveDivision.groupsOfInterest => 'Sphere of Influence',
    ArchiveDivision.entities => 'Observed Domain',
  };

  List<String> get attributeKeys => switch (this) {
    ArchiveDivision.artifacts => const [],
    ArchiveDivision.realms => const [
      'Planar Stability',
      'Governing Force',
      'Entry Vector',
      'First Charted By',
    ],
    ArchiveDivision.groupsOfInterest => const [
      'Alignment',
      'Influence Scope',
      'Known Stronghold',
      'Dossier Scribe',
    ],
    ArchiveDivision.entities => const [
      'Threat Class',
      'Manifestation',
      'Containment Protocol',
      'Witness Perspective',
    ],
  };
}

class LoreEntry {
  const LoreEntry({
    required this.id,
    required this.division,
    this.entryNumber,
    required this.entryCode,
    required this.title,
    required this.classification,
    required this.originOrDomain,
    required this.summary,
    required this.dossierContent,
    this.attributes = const {},
    this.memorandums = const [],
    this.backdropStyle,
    this.hasPendingRevision = false,
    this.pendingRevision,
    this.authorId,
    this.status = ArtifactStatus.approved,
    this.isOfficialCanon = false,
    this.isSeedEntry = false,
    required this.updatedAt,
  });

  final String id;
  final ArchiveDivision division;
  final int? entryNumber;
  final String entryCode;
  final String title;
  final String classification;
  final String originOrDomain;
  final String summary;
  final String dossierContent;
  final Map<String, String> attributes;
  final List<String> memorandums;
  final CodexBackdropStyle? backdropStyle;
  final bool hasPendingRevision;
  final Map<String, dynamic>? pendingRevision;
  final String? authorId;
  final ArtifactStatus status;
  final bool isOfficialCanon;
  final bool isSeedEntry;
  final DateTime updatedAt;

  int? get resolvedNumber =>
      entryNumber ?? ArchiveDivision.parseEntryNumber(entryCode);

  static int nextIncrementalNumber(Iterable<LoreEntry> approvedEntries) =>
      Artifact.nextAvailableNumber(approvedEntries.map((e) => e.resolvedNumber));

  static Map<String, int> computeApprovedReindex(
    Iterable<LoreEntry> remainingApproved,
  ) => Artifact.computeSequentialReindex(
    remainingApproved,
    idOf: (e) => e.id,
    numberOf: (e) => e.resolvedNumber,
    updatedAtOf: (e) => e.updatedAt,
  );

  String get formattedHeader => '[$entryCode] · $title';

  Color get classificationColor {
    switch (classification.trim().toLowerCase()) {
      case 'beneficial':
      case 'stable':
      case 'allied':
      case 'sanctified':
        return AnomalyClass.beneficial.color;
      case 'harmless':
      case 'neutral':
      case 'charted':
      case 'dormant':
        return AnomalyClass.harmless.color;
      case 'cursed':
      case 'fractured':
      case 'clandestine':
      case 'elusive':
      case 'veiled':
        return AnomalyClass.cursed.color;
      case 'dangerous':
      case 'abyssal':
      case 'hostile':
      case 'sealed':
        return AnomalyClass.dangerous.color;
      default:
        return division.accentColor;
    }
  }

  LoreEntry copyWith({
    String? id,
    ArchiveDivision? division,
    int? entryNumber,
    bool clearEntryNumber = false,
    String? entryCode,
    String? title,
    String? classification,
    String? originOrDomain,
    String? summary,
    String? dossierContent,
    Map<String, String>? attributes,
    List<String>? memorandums,
    CodexBackdropStyle? backdropStyle,
    bool clearBackdropStyle = false,
    bool? hasPendingRevision,
    Map<String, dynamic>? pendingRevision,
    bool clearPendingRevision = false,
    String? authorId,
    ArtifactStatus? status,
    bool? isOfficialCanon,
    bool? isSeedEntry,
    DateTime? updatedAt,
  }) => LoreEntry(
    id: id ?? this.id,
    division: division ?? this.division,
    entryNumber: clearEntryNumber ? null : (entryNumber ?? this.entryNumber),
    entryCode: entryCode ?? this.entryCode,
    title: title ?? this.title,
    classification: classification ?? this.classification,
    originOrDomain: originOrDomain ?? this.originOrDomain,
    summary: summary ?? this.summary,
    dossierContent: dossierContent ?? this.dossierContent,
    attributes: attributes ?? this.attributes,
    memorandums: memorandums ?? this.memorandums,
    backdropStyle: clearBackdropStyle
        ? null
        : (backdropStyle ?? this.backdropStyle),
    hasPendingRevision: hasPendingRevision ?? this.hasPendingRevision,
    pendingRevision: clearPendingRevision
        ? null
        : (pendingRevision ?? this.pendingRevision),
    authorId: authorId ?? this.authorId,
    status: status ?? this.status,
    isOfficialCanon: isOfficialCanon ?? this.isOfficialCanon,
    isSeedEntry: isSeedEntry ?? this.isSeedEntry,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toMap() => {
    if (entryNumber != null) 'entryNumber': entryNumber,
    'entryCode': entryCode,
    'title': title,
    'classification': classification,
    'originOrDomain': originOrDomain,
    'summary': summary,
    'dossierContent': dossierContent,
    'attributes': attributes,
    'memorandums': memorandums,
    'backdropStyle': backdropStyle?.toMap(),
    'hasPendingRevision': hasPendingRevision,
    if (pendingRevision != null) 'pendingRevision': pendingRevision,
    if (authorId != null) 'authorId': authorId,
    'status': status.firestoreValue,
    'isOfficialCanon': isOfficialCanon,
    'updatedAt': Timestamp.fromDate(updatedAt),
  };

  Map<String, dynamic> toJson() => {
    ...toMap(),
    'id': id,
    'updatedAt': updatedAt.toIso8601String(),
  };

  Map<String, dynamic> toRevisionPayload() => {
    'title': title,
    'classification': classification,
    'originOrDomain': originOrDomain,
    'summary': summary,
    'dossierContent': dossierContent,
    'attributes': attributes,
    'memorandums': memorandums,
    'backdropStyle': backdropStyle?.toMap(),
  };

  LoreEntry withPendingRevision() {
    final rev = pendingRevision;
    if (!hasPendingRevision || rev == null) return this;
    final rawAttrs = rev['attributes'];
    final parsedAttrs = rawAttrs is Map
        ? rawAttrs.map((k, v) => MapEntry(k.toString(), v.toString()))
        : attributes;
    final hasBackdropKey = rev.containsKey('backdropStyle');
    final revBackdrop = hasBackdropKey
        ? CodexBackdropStyle.tryFromMap(rev['backdropStyle'])
        : backdropStyle;
    return copyWith(
      title: (rev['title'] as String?) ?? title,
      classification: (rev['classification'] as String?) ?? classification,
      originOrDomain: (rev['originOrDomain'] as String?) ?? originOrDomain,
      summary: (rev['summary'] as String?) ?? summary,
      dossierContent: (rev['dossierContent'] as String?) ?? dossierContent,
      attributes: parsedAttrs,
      memorandums: rev.containsKey('memorandums')
          ? Artifact.parseMemorandums(rev['memorandums'])
          : memorandums,
      backdropStyle: revBackdrop,
      clearBackdropStyle: hasBackdropKey && rev['backdropStyle'] == null,
    );
  }

  factory LoreEntry.fromMap(
    String id,
    ArchiveDivision division,
    Map<String, dynamic> map,
  ) {
    final rawUpdated = map['updatedAt'];
    final parsedDate = switch (rawUpdated) {
      Timestamp t => t.toDate(),
      String s => DateTime.tryParse(s) ?? DateTime.now(),
      _ => DateTime.now(),
    };
    final rawAttrs = map['attributes'];
    final parsedAttrs = rawAttrs is Map
        ? rawAttrs.map((k, v) => MapEntry(k.toString(), v.toString()))
        : const <String, String>{};
    final entryCode = (map['entryCode'] as String?) ?? '---';
    final parsedNum =
        (map['entryNumber'] as num?)?.toInt() ??
        ArchiveDivision.parseEntryNumber(entryCode);

    return LoreEntry(
      id: id,
      division: division,
      entryNumber: parsedNum,
      entryCode: entryCode,
      title: (map['title'] as String?) ?? 'Untitled Dossier',
      classification: (map['classification'] as String?) ?? 'Veiled',
      originOrDomain: (map['originOrDomain'] as String?) ?? 'Uncharted',
      summary: (map['summary'] as String?) ?? '',
      dossierContent: (map['dossierContent'] as String?) ?? '',
      attributes: parsedAttrs,
      memorandums: Artifact.parseMemorandums(map['memorandums']),
      backdropStyle: CodexBackdropStyle.tryFromMap(map['backdropStyle']),
      hasPendingRevision: (map['hasPendingRevision'] as bool?) ?? false,
      pendingRevision: Artifact.parseRevisionMap(map['pendingRevision']),
      authorId: map['authorId'] as String?,
      status: ArtifactStatus.fromString(map['status'] as String?),
      isOfficialCanon: (map['isOfficialCanon'] as bool?) ?? false,
      isSeedEntry: false,
      updatedAt: parsedDate,
    );
  }
}
