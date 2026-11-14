// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ScripturesTable extends Scriptures
    with TableInfo<$ScripturesTable, Scripture> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScripturesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleSanskritMeta = const VerificationMeta(
    'titleSanskrit',
  );
  @override
  late final GeneratedColumn<String> titleSanskrit = GeneratedColumn<String>(
    'title_sanskrit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleEnglishMeta = const VerificationMeta(
    'titleEnglish',
  );
  @override
  late final GeneratedColumn<String> titleEnglish = GeneratedColumn<String>(
    'title_english',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _vedaOriginMeta = const VerificationMeta(
    'vedaOrigin',
  );
  @override
  late final GeneratedColumn<String> vedaOrigin = GeneratedColumn<String>(
    'veda_origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _centralThemeMeta = const VerificationMeta(
    'centralTheme',
  );
  @override
  late final GeneratedColumn<String> centralTheme = GeneratedColumn<String>(
    'central_theme',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _badgeSymbolMeta = const VerificationMeta(
    'badgeSymbol',
  );
  @override
  late final GeneratedColumn<String> badgeSymbol = GeneratedColumn<String>(
    'badge_symbol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ॐ'),
  );
  static const VerificationMeta _authorOrRishiMeta = const VerificationMeta(
    'authorOrRishi',
  );
  @override
  late final GeneratedColumn<String> authorOrRishi = GeneratedColumn<String>(
    'author_or_rishi',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _totalVersesMeta = const VerificationMeta(
    'totalVerses',
  );
  @override
  late final GeneratedColumn<int> totalVerses = GeneratedColumn<int>(
    'total_verses',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalChaptersMeta = const VerificationMeta(
    'totalChapters',
  );
  @override
  late final GeneratedColumn<int> totalChapters = GeneratedColumn<int>(
    'total_chapters',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _coverAssetPathMeta = const VerificationMeta(
    'coverAssetPath',
  );
  @override
  late final GeneratedColumn<String> coverAssetPath = GeneratedColumn<String>(
    'cover_asset_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thumbnailUrlMeta = const VerificationMeta(
    'thumbnailUrl',
  );
  @override
  late final GeneratedColumn<String> thumbnailUrl = GeneratedColumn<String>(
    'thumbnail_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    titleSanskrit,
    titleEnglish,
    category,
    vedaOrigin,
    summary,
    centralTheme,
    badgeSymbol,
    authorOrRishi,
    totalVerses,
    totalChapters,
    sortOrder,
    coverAssetPath,
    thumbnailUrl,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scriptures';
  @override
  VerificationContext validateIntegrity(
    Insertable<Scripture> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title_sanskrit')) {
      context.handle(
        _titleSanskritMeta,
        titleSanskrit.isAcceptableOrUnknown(
          data['title_sanskrit']!,
          _titleSanskritMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_titleSanskritMeta);
    }
    if (data.containsKey('title_english')) {
      context.handle(
        _titleEnglishMeta,
        titleEnglish.isAcceptableOrUnknown(
          data['title_english']!,
          _titleEnglishMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_titleEnglishMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('veda_origin')) {
      context.handle(
        _vedaOriginMeta,
        vedaOrigin.isAcceptableOrUnknown(data['veda_origin']!, _vedaOriginMeta),
      );
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    }
    if (data.containsKey('central_theme')) {
      context.handle(
        _centralThemeMeta,
        centralTheme.isAcceptableOrUnknown(
          data['central_theme']!,
          _centralThemeMeta,
        ),
      );
    }
    if (data.containsKey('badge_symbol')) {
      context.handle(
        _badgeSymbolMeta,
        badgeSymbol.isAcceptableOrUnknown(
          data['badge_symbol']!,
          _badgeSymbolMeta,
        ),
      );
    }
    if (data.containsKey('author_or_rishi')) {
      context.handle(
        _authorOrRishiMeta,
        authorOrRishi.isAcceptableOrUnknown(
          data['author_or_rishi']!,
          _authorOrRishiMeta,
        ),
      );
    }
    if (data.containsKey('total_verses')) {
      context.handle(
        _totalVersesMeta,
        totalVerses.isAcceptableOrUnknown(
          data['total_verses']!,
          _totalVersesMeta,
        ),
      );
    }
    if (data.containsKey('total_chapters')) {
      context.handle(
        _totalChaptersMeta,
        totalChapters.isAcceptableOrUnknown(
          data['total_chapters']!,
          _totalChaptersMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('cover_asset_path')) {
      context.handle(
        _coverAssetPathMeta,
        coverAssetPath.isAcceptableOrUnknown(
          data['cover_asset_path']!,
          _coverAssetPathMeta,
        ),
      );
    }
    if (data.containsKey('thumbnail_url')) {
      context.handle(
        _thumbnailUrlMeta,
        thumbnailUrl.isAcceptableOrUnknown(
          data['thumbnail_url']!,
          _thumbnailUrlMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Scripture map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Scripture(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      titleSanskrit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_sanskrit'],
      )!,
      titleEnglish: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_english'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      vedaOrigin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}veda_origin'],
      )!,
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      )!,
      centralTheme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}central_theme'],
      )!,
      badgeSymbol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}badge_symbol'],
      )!,
      authorOrRishi: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author_or_rishi'],
      )!,
      totalVerses: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_verses'],
      )!,
      totalChapters: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_chapters'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      coverAssetPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_asset_path'],
      ),
      thumbnailUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thumbnail_url'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ScripturesTable createAlias(String alias) {
    return $ScripturesTable(attachedDatabase, alias);
  }
}

class Scripture extends DataClass implements Insertable<Scripture> {
  final String id;
  final String titleSanskrit;
  final String titleEnglish;
  final String category;
  final String vedaOrigin;
  final String summary;
  final String centralTheme;
  final String badgeSymbol;
  final String authorOrRishi;
  final int totalVerses;
  final int totalChapters;
  final int sortOrder;
  final String? coverAssetPath;
  final String? thumbnailUrl;
  final DateTime updatedAt;
  const Scripture({
    required this.id,
    required this.titleSanskrit,
    required this.titleEnglish,
    required this.category,
    required this.vedaOrigin,
    required this.summary,
    required this.centralTheme,
    required this.badgeSymbol,
    required this.authorOrRishi,
    required this.totalVerses,
    required this.totalChapters,
    required this.sortOrder,
    this.coverAssetPath,
    this.thumbnailUrl,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title_sanskrit'] = Variable<String>(titleSanskrit);
    map['title_english'] = Variable<String>(titleEnglish);
    map['category'] = Variable<String>(category);
    map['veda_origin'] = Variable<String>(vedaOrigin);
    map['summary'] = Variable<String>(summary);
    map['central_theme'] = Variable<String>(centralTheme);
    map['badge_symbol'] = Variable<String>(badgeSymbol);
    map['author_or_rishi'] = Variable<String>(authorOrRishi);
    map['total_verses'] = Variable<int>(totalVerses);
    map['total_chapters'] = Variable<int>(totalChapters);
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || coverAssetPath != null) {
      map['cover_asset_path'] = Variable<String>(coverAssetPath);
    }
    if (!nullToAbsent || thumbnailUrl != null) {
      map['thumbnail_url'] = Variable<String>(thumbnailUrl);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ScripturesCompanion toCompanion(bool nullToAbsent) {
    return ScripturesCompanion(
      id: Value(id),
      titleSanskrit: Value(titleSanskrit),
      titleEnglish: Value(titleEnglish),
      category: Value(category),
      vedaOrigin: Value(vedaOrigin),
      summary: Value(summary),
      centralTheme: Value(centralTheme),
      badgeSymbol: Value(badgeSymbol),
      authorOrRishi: Value(authorOrRishi),
      totalVerses: Value(totalVerses),
      totalChapters: Value(totalChapters),
      sortOrder: Value(sortOrder),
      coverAssetPath: coverAssetPath == null && nullToAbsent
          ? const Value.absent()
          : Value(coverAssetPath),
      thumbnailUrl: thumbnailUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(thumbnailUrl),
      updatedAt: Value(updatedAt),
    );
  }

  factory Scripture.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Scripture(
      id: serializer.fromJson<String>(json['id']),
      titleSanskrit: serializer.fromJson<String>(json['titleSanskrit']),
      titleEnglish: serializer.fromJson<String>(json['titleEnglish']),
      category: serializer.fromJson<String>(json['category']),
      vedaOrigin: serializer.fromJson<String>(json['vedaOrigin']),
      summary: serializer.fromJson<String>(json['summary']),
      centralTheme: serializer.fromJson<String>(json['centralTheme']),
      badgeSymbol: serializer.fromJson<String>(json['badgeSymbol']),
      authorOrRishi: serializer.fromJson<String>(json['authorOrRishi']),
      totalVerses: serializer.fromJson<int>(json['totalVerses']),
      totalChapters: serializer.fromJson<int>(json['totalChapters']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      coverAssetPath: serializer.fromJson<String?>(json['coverAssetPath']),
      thumbnailUrl: serializer.fromJson<String?>(json['thumbnailUrl']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'titleSanskrit': serializer.toJson<String>(titleSanskrit),
      'titleEnglish': serializer.toJson<String>(titleEnglish),
      'category': serializer.toJson<String>(category),
      'vedaOrigin': serializer.toJson<String>(vedaOrigin),
      'summary': serializer.toJson<String>(summary),
      'centralTheme': serializer.toJson<String>(centralTheme),
      'badgeSymbol': serializer.toJson<String>(badgeSymbol),
      'authorOrRishi': serializer.toJson<String>(authorOrRishi),
      'totalVerses': serializer.toJson<int>(totalVerses),
      'totalChapters': serializer.toJson<int>(totalChapters),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'coverAssetPath': serializer.toJson<String?>(coverAssetPath),
      'thumbnailUrl': serializer.toJson<String?>(thumbnailUrl),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Scripture copyWith({
    String? id,
    String? titleSanskrit,
    String? titleEnglish,
    String? category,
    String? vedaOrigin,
    String? summary,
    String? centralTheme,
    String? badgeSymbol,
    String? authorOrRishi,
    int? totalVerses,
    int? totalChapters,
    int? sortOrder,
    Value<String?> coverAssetPath = const Value.absent(),
    Value<String?> thumbnailUrl = const Value.absent(),
    DateTime? updatedAt,
  }) => Scripture(
    id: id ?? this.id,
    titleSanskrit: titleSanskrit ?? this.titleSanskrit,
    titleEnglish: titleEnglish ?? this.titleEnglish,
    category: category ?? this.category,
    vedaOrigin: vedaOrigin ?? this.vedaOrigin,
    summary: summary ?? this.summary,
    centralTheme: centralTheme ?? this.centralTheme,
    badgeSymbol: badgeSymbol ?? this.badgeSymbol,
    authorOrRishi: authorOrRishi ?? this.authorOrRishi,
    totalVerses: totalVerses ?? this.totalVerses,
    totalChapters: totalChapters ?? this.totalChapters,
    sortOrder: sortOrder ?? this.sortOrder,
    coverAssetPath: coverAssetPath.present
        ? coverAssetPath.value
        : this.coverAssetPath,
    thumbnailUrl: thumbnailUrl.present ? thumbnailUrl.value : this.thumbnailUrl,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Scripture copyWithCompanion(ScripturesCompanion data) {
    return Scripture(
      id: data.id.present ? data.id.value : this.id,
      titleSanskrit: data.titleSanskrit.present
          ? data.titleSanskrit.value
          : this.titleSanskrit,
      titleEnglish: data.titleEnglish.present
          ? data.titleEnglish.value
          : this.titleEnglish,
      category: data.category.present ? data.category.value : this.category,
      vedaOrigin: data.vedaOrigin.present
          ? data.vedaOrigin.value
          : this.vedaOrigin,
      summary: data.summary.present ? data.summary.value : this.summary,
      centralTheme: data.centralTheme.present
          ? data.centralTheme.value
          : this.centralTheme,
      badgeSymbol: data.badgeSymbol.present
          ? data.badgeSymbol.value
          : this.badgeSymbol,
      authorOrRishi: data.authorOrRishi.present
          ? data.authorOrRishi.value
          : this.authorOrRishi,
      totalVerses: data.totalVerses.present
          ? data.totalVerses.value
          : this.totalVerses,
      totalChapters: data.totalChapters.present
          ? data.totalChapters.value
          : this.totalChapters,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      coverAssetPath: data.coverAssetPath.present
          ? data.coverAssetPath.value
          : this.coverAssetPath,
      thumbnailUrl: data.thumbnailUrl.present
          ? data.thumbnailUrl.value
          : this.thumbnailUrl,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Scripture(')
          ..write('id: $id, ')
          ..write('titleSanskrit: $titleSanskrit, ')
          ..write('titleEnglish: $titleEnglish, ')
          ..write('category: $category, ')
          ..write('vedaOrigin: $vedaOrigin, ')
          ..write('summary: $summary, ')
          ..write('centralTheme: $centralTheme, ')
          ..write('badgeSymbol: $badgeSymbol, ')
          ..write('authorOrRishi: $authorOrRishi, ')
          ..write('totalVerses: $totalVerses, ')
          ..write('totalChapters: $totalChapters, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('coverAssetPath: $coverAssetPath, ')
          ..write('thumbnailUrl: $thumbnailUrl, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    titleSanskrit,
    titleEnglish,
    category,
    vedaOrigin,
    summary,
    centralTheme,
    badgeSymbol,
    authorOrRishi,
    totalVerses,
    totalChapters,
    sortOrder,
    coverAssetPath,
    thumbnailUrl,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Scripture &&
          other.id == this.id &&
          other.titleSanskrit == this.titleSanskrit &&
          other.titleEnglish == this.titleEnglish &&
          other.category == this.category &&
          other.vedaOrigin == this.vedaOrigin &&
          other.summary == this.summary &&
          other.centralTheme == this.centralTheme &&
          other.badgeSymbol == this.badgeSymbol &&
          other.authorOrRishi == this.authorOrRishi &&
          other.totalVerses == this.totalVerses &&
          other.totalChapters == this.totalChapters &&
          other.sortOrder == this.sortOrder &&
          other.coverAssetPath == this.coverAssetPath &&
          other.thumbnailUrl == this.thumbnailUrl &&
          other.updatedAt == this.updatedAt);
}

class ScripturesCompanion extends UpdateCompanion<Scripture> {
  final Value<String> id;
  final Value<String> titleSanskrit;
  final Value<String> titleEnglish;
  final Value<String> category;
  final Value<String> vedaOrigin;
  final Value<String> summary;
  final Value<String> centralTheme;
  final Value<String> badgeSymbol;
  final Value<String> authorOrRishi;
  final Value<int> totalVerses;
  final Value<int> totalChapters;
  final Value<int> sortOrder;
  final Value<String?> coverAssetPath;
  final Value<String?> thumbnailUrl;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ScripturesCompanion({
    this.id = const Value.absent(),
    this.titleSanskrit = const Value.absent(),
    this.titleEnglish = const Value.absent(),
    this.category = const Value.absent(),
    this.vedaOrigin = const Value.absent(),
    this.summary = const Value.absent(),
    this.centralTheme = const Value.absent(),
    this.badgeSymbol = const Value.absent(),
    this.authorOrRishi = const Value.absent(),
    this.totalVerses = const Value.absent(),
    this.totalChapters = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.coverAssetPath = const Value.absent(),
    this.thumbnailUrl = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScripturesCompanion.insert({
    required String id,
    required String titleSanskrit,
    required String titleEnglish,
    required String category,
    this.vedaOrigin = const Value.absent(),
    this.summary = const Value.absent(),
    this.centralTheme = const Value.absent(),
    this.badgeSymbol = const Value.absent(),
    this.authorOrRishi = const Value.absent(),
    this.totalVerses = const Value.absent(),
    this.totalChapters = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.coverAssetPath = const Value.absent(),
    this.thumbnailUrl = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       titleSanskrit = Value(titleSanskrit),
       titleEnglish = Value(titleEnglish),
       category = Value(category);
  static Insertable<Scripture> custom({
    Expression<String>? id,
    Expression<String>? titleSanskrit,
    Expression<String>? titleEnglish,
    Expression<String>? category,
    Expression<String>? vedaOrigin,
    Expression<String>? summary,
    Expression<String>? centralTheme,
    Expression<String>? badgeSymbol,
    Expression<String>? authorOrRishi,
    Expression<int>? totalVerses,
    Expression<int>? totalChapters,
    Expression<int>? sortOrder,
    Expression<String>? coverAssetPath,
    Expression<String>? thumbnailUrl,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (titleSanskrit != null) 'title_sanskrit': titleSanskrit,
      if (titleEnglish != null) 'title_english': titleEnglish,
      if (category != null) 'category': category,
      if (vedaOrigin != null) 'veda_origin': vedaOrigin,
      if (summary != null) 'summary': summary,
      if (centralTheme != null) 'central_theme': centralTheme,
      if (badgeSymbol != null) 'badge_symbol': badgeSymbol,
      if (authorOrRishi != null) 'author_or_rishi': authorOrRishi,
      if (totalVerses != null) 'total_verses': totalVerses,
      if (totalChapters != null) 'total_chapters': totalChapters,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (coverAssetPath != null) 'cover_asset_path': coverAssetPath,
      if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScripturesCompanion copyWith({
    Value<String>? id,
    Value<String>? titleSanskrit,
    Value<String>? titleEnglish,
    Value<String>? category,
    Value<String>? vedaOrigin,
    Value<String>? summary,
    Value<String>? centralTheme,
    Value<String>? badgeSymbol,
    Value<String>? authorOrRishi,
    Value<int>? totalVerses,
    Value<int>? totalChapters,
    Value<int>? sortOrder,
    Value<String?>? coverAssetPath,
    Value<String?>? thumbnailUrl,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ScripturesCompanion(
      id: id ?? this.id,
      titleSanskrit: titleSanskrit ?? this.titleSanskrit,
      titleEnglish: titleEnglish ?? this.titleEnglish,
      category: category ?? this.category,
      vedaOrigin: vedaOrigin ?? this.vedaOrigin,
      summary: summary ?? this.summary,
      centralTheme: centralTheme ?? this.centralTheme,
      badgeSymbol: badgeSymbol ?? this.badgeSymbol,
      authorOrRishi: authorOrRishi ?? this.authorOrRishi,
      totalVerses: totalVerses ?? this.totalVerses,
      totalChapters: totalChapters ?? this.totalChapters,
      sortOrder: sortOrder ?? this.sortOrder,
      coverAssetPath: coverAssetPath ?? this.coverAssetPath,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (titleSanskrit.present) {
      map['title_sanskrit'] = Variable<String>(titleSanskrit.value);
    }
    if (titleEnglish.present) {
      map['title_english'] = Variable<String>(titleEnglish.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (vedaOrigin.present) {
      map['veda_origin'] = Variable<String>(vedaOrigin.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (centralTheme.present) {
      map['central_theme'] = Variable<String>(centralTheme.value);
    }
    if (badgeSymbol.present) {
      map['badge_symbol'] = Variable<String>(badgeSymbol.value);
    }
    if (authorOrRishi.present) {
      map['author_or_rishi'] = Variable<String>(authorOrRishi.value);
    }
    if (totalVerses.present) {
      map['total_verses'] = Variable<int>(totalVerses.value);
    }
    if (totalChapters.present) {
      map['total_chapters'] = Variable<int>(totalChapters.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (coverAssetPath.present) {
      map['cover_asset_path'] = Variable<String>(coverAssetPath.value);
    }
    if (thumbnailUrl.present) {
      map['thumbnail_url'] = Variable<String>(thumbnailUrl.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScripturesCompanion(')
          ..write('id: $id, ')
          ..write('titleSanskrit: $titleSanskrit, ')
          ..write('titleEnglish: $titleEnglish, ')
          ..write('category: $category, ')
          ..write('vedaOrigin: $vedaOrigin, ')
          ..write('summary: $summary, ')
          ..write('centralTheme: $centralTheme, ')
          ..write('badgeSymbol: $badgeSymbol, ')
          ..write('authorOrRishi: $authorOrRishi, ')
          ..write('totalVerses: $totalVerses, ')
          ..write('totalChapters: $totalChapters, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('coverAssetPath: $coverAssetPath, ')
          ..write('thumbnailUrl: $thumbnailUrl, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChaptersTable extends Chapters with TableInfo<$ChaptersTable, Chapter> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChaptersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scriptureIdMeta = const VerificationMeta(
    'scriptureId',
  );
  @override
  late final GeneratedColumn<String> scriptureId = GeneratedColumn<String>(
    'scripture_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES scriptures (id)',
    ),
  );
  static const VerificationMeta _chapterNumberMeta = const VerificationMeta(
    'chapterNumber',
  );
  @override
  late final GeneratedColumn<int> chapterNumber = GeneratedColumn<int>(
    'chapter_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleSanskritMeta = const VerificationMeta(
    'titleSanskrit',
  );
  @override
  late final GeneratedColumn<String> titleSanskrit = GeneratedColumn<String>(
    'title_sanskrit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleEnglishMeta = const VerificationMeta(
    'titleEnglish',
  );
  @override
  late final GeneratedColumn<String> titleEnglish = GeneratedColumn<String>(
    'title_english',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _verseCountMeta = const VerificationMeta(
    'verseCount',
  );
  @override
  late final GeneratedColumn<int> verseCount = GeneratedColumn<int>(
    'verse_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    scriptureId,
    chapterNumber,
    titleSanskrit,
    titleEnglish,
    summary,
    verseCount,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chapters';
  @override
  VerificationContext validateIntegrity(
    Insertable<Chapter> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('scripture_id')) {
      context.handle(
        _scriptureIdMeta,
        scriptureId.isAcceptableOrUnknown(
          data['scripture_id']!,
          _scriptureIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scriptureIdMeta);
    }
    if (data.containsKey('chapter_number')) {
      context.handle(
        _chapterNumberMeta,
        chapterNumber.isAcceptableOrUnknown(
          data['chapter_number']!,
          _chapterNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chapterNumberMeta);
    }
    if (data.containsKey('title_sanskrit')) {
      context.handle(
        _titleSanskritMeta,
        titleSanskrit.isAcceptableOrUnknown(
          data['title_sanskrit']!,
          _titleSanskritMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_titleSanskritMeta);
    }
    if (data.containsKey('title_english')) {
      context.handle(
        _titleEnglishMeta,
        titleEnglish.isAcceptableOrUnknown(
          data['title_english']!,
          _titleEnglishMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_titleEnglishMeta);
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    }
    if (data.containsKey('verse_count')) {
      context.handle(
        _verseCountMeta,
        verseCount.isAcceptableOrUnknown(data['verse_count']!, _verseCountMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Chapter map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Chapter(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      scriptureId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scripture_id'],
      )!,
      chapterNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter_number'],
      )!,
      titleSanskrit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_sanskrit'],
      )!,
      titleEnglish: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_english'],
      )!,
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      )!,
      verseCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}verse_count'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ChaptersTable createAlias(String alias) {
    return $ChaptersTable(attachedDatabase, alias);
  }
}

class Chapter extends DataClass implements Insertable<Chapter> {
  final String id;
  final String scriptureId;
  final int chapterNumber;
  final String titleSanskrit;
  final String titleEnglish;
  final String summary;
  final int verseCount;
  final DateTime updatedAt;
  const Chapter({
    required this.id,
    required this.scriptureId,
    required this.chapterNumber,
    required this.titleSanskrit,
    required this.titleEnglish,
    required this.summary,
    required this.verseCount,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['scripture_id'] = Variable<String>(scriptureId);
    map['chapter_number'] = Variable<int>(chapterNumber);
    map['title_sanskrit'] = Variable<String>(titleSanskrit);
    map['title_english'] = Variable<String>(titleEnglish);
    map['summary'] = Variable<String>(summary);
    map['verse_count'] = Variable<int>(verseCount);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ChaptersCompanion toCompanion(bool nullToAbsent) {
    return ChaptersCompanion(
      id: Value(id),
      scriptureId: Value(scriptureId),
      chapterNumber: Value(chapterNumber),
      titleSanskrit: Value(titleSanskrit),
      titleEnglish: Value(titleEnglish),
      summary: Value(summary),
      verseCount: Value(verseCount),
      updatedAt: Value(updatedAt),
    );
  }

  factory Chapter.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Chapter(
      id: serializer.fromJson<String>(json['id']),
      scriptureId: serializer.fromJson<String>(json['scriptureId']),
      chapterNumber: serializer.fromJson<int>(json['chapterNumber']),
      titleSanskrit: serializer.fromJson<String>(json['titleSanskrit']),
      titleEnglish: serializer.fromJson<String>(json['titleEnglish']),
      summary: serializer.fromJson<String>(json['summary']),
      verseCount: serializer.fromJson<int>(json['verseCount']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'scriptureId': serializer.toJson<String>(scriptureId),
      'chapterNumber': serializer.toJson<int>(chapterNumber),
      'titleSanskrit': serializer.toJson<String>(titleSanskrit),
      'titleEnglish': serializer.toJson<String>(titleEnglish),
      'summary': serializer.toJson<String>(summary),
      'verseCount': serializer.toJson<int>(verseCount),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Chapter copyWith({
    String? id,
    String? scriptureId,
    int? chapterNumber,
    String? titleSanskrit,
    String? titleEnglish,
    String? summary,
    int? verseCount,
    DateTime? updatedAt,
  }) => Chapter(
    id: id ?? this.id,
    scriptureId: scriptureId ?? this.scriptureId,
    chapterNumber: chapterNumber ?? this.chapterNumber,
    titleSanskrit: titleSanskrit ?? this.titleSanskrit,
    titleEnglish: titleEnglish ?? this.titleEnglish,
    summary: summary ?? this.summary,
    verseCount: verseCount ?? this.verseCount,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Chapter copyWithCompanion(ChaptersCompanion data) {
    return Chapter(
      id: data.id.present ? data.id.value : this.id,
      scriptureId: data.scriptureId.present
          ? data.scriptureId.value
          : this.scriptureId,
      chapterNumber: data.chapterNumber.present
          ? data.chapterNumber.value
          : this.chapterNumber,
      titleSanskrit: data.titleSanskrit.present
          ? data.titleSanskrit.value
          : this.titleSanskrit,
      titleEnglish: data.titleEnglish.present
          ? data.titleEnglish.value
          : this.titleEnglish,
      summary: data.summary.present ? data.summary.value : this.summary,
      verseCount: data.verseCount.present
          ? data.verseCount.value
          : this.verseCount,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Chapter(')
          ..write('id: $id, ')
          ..write('scriptureId: $scriptureId, ')
          ..write('chapterNumber: $chapterNumber, ')
          ..write('titleSanskrit: $titleSanskrit, ')
          ..write('titleEnglish: $titleEnglish, ')
          ..write('summary: $summary, ')
          ..write('verseCount: $verseCount, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    scriptureId,
    chapterNumber,
    titleSanskrit,
    titleEnglish,
    summary,
    verseCount,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Chapter &&
          other.id == this.id &&
          other.scriptureId == this.scriptureId &&
          other.chapterNumber == this.chapterNumber &&
          other.titleSanskrit == this.titleSanskrit &&
          other.titleEnglish == this.titleEnglish &&
          other.summary == this.summary &&
          other.verseCount == this.verseCount &&
          other.updatedAt == this.updatedAt);
}

class ChaptersCompanion extends UpdateCompanion<Chapter> {
  final Value<String> id;
  final Value<String> scriptureId;
  final Value<int> chapterNumber;
  final Value<String> titleSanskrit;
  final Value<String> titleEnglish;
  final Value<String> summary;
  final Value<int> verseCount;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ChaptersCompanion({
    this.id = const Value.absent(),
    this.scriptureId = const Value.absent(),
    this.chapterNumber = const Value.absent(),
    this.titleSanskrit = const Value.absent(),
    this.titleEnglish = const Value.absent(),
    this.summary = const Value.absent(),
    this.verseCount = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChaptersCompanion.insert({
    required String id,
    required String scriptureId,
    required int chapterNumber,
    required String titleSanskrit,
    required String titleEnglish,
    this.summary = const Value.absent(),
    this.verseCount = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       scriptureId = Value(scriptureId),
       chapterNumber = Value(chapterNumber),
       titleSanskrit = Value(titleSanskrit),
       titleEnglish = Value(titleEnglish);
  static Insertable<Chapter> custom({
    Expression<String>? id,
    Expression<String>? scriptureId,
    Expression<int>? chapterNumber,
    Expression<String>? titleSanskrit,
    Expression<String>? titleEnglish,
    Expression<String>? summary,
    Expression<int>? verseCount,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scriptureId != null) 'scripture_id': scriptureId,
      if (chapterNumber != null) 'chapter_number': chapterNumber,
      if (titleSanskrit != null) 'title_sanskrit': titleSanskrit,
      if (titleEnglish != null) 'title_english': titleEnglish,
      if (summary != null) 'summary': summary,
      if (verseCount != null) 'verse_count': verseCount,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChaptersCompanion copyWith({
    Value<String>? id,
    Value<String>? scriptureId,
    Value<int>? chapterNumber,
    Value<String>? titleSanskrit,
    Value<String>? titleEnglish,
    Value<String>? summary,
    Value<int>? verseCount,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ChaptersCompanion(
      id: id ?? this.id,
      scriptureId: scriptureId ?? this.scriptureId,
      chapterNumber: chapterNumber ?? this.chapterNumber,
      titleSanskrit: titleSanskrit ?? this.titleSanskrit,
      titleEnglish: titleEnglish ?? this.titleEnglish,
      summary: summary ?? this.summary,
      verseCount: verseCount ?? this.verseCount,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (scriptureId.present) {
      map['scripture_id'] = Variable<String>(scriptureId.value);
    }
    if (chapterNumber.present) {
      map['chapter_number'] = Variable<int>(chapterNumber.value);
    }
    if (titleSanskrit.present) {
      map['title_sanskrit'] = Variable<String>(titleSanskrit.value);
    }
    if (titleEnglish.present) {
      map['title_english'] = Variable<String>(titleEnglish.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (verseCount.present) {
      map['verse_count'] = Variable<int>(verseCount.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChaptersCompanion(')
          ..write('id: $id, ')
          ..write('scriptureId: $scriptureId, ')
          ..write('chapterNumber: $chapterNumber, ')
          ..write('titleSanskrit: $titleSanskrit, ')
          ..write('titleEnglish: $titleEnglish, ')
          ..write('summary: $summary, ')
          ..write('verseCount: $verseCount, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VersesTable extends Verses with TableInfo<$VersesTable, Verse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VersesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scriptureIdMeta = const VerificationMeta(
    'scriptureId',
  );
  @override
  late final GeneratedColumn<String> scriptureId = GeneratedColumn<String>(
    'scripture_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES scriptures (id)',
    ),
  );
  static const VerificationMeta _chapterNumberMeta = const VerificationMeta(
    'chapterNumber',
  );
  @override
  late final GeneratedColumn<int> chapterNumber = GeneratedColumn<int>(
    'chapter_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _verseNumberMeta = const VerificationMeta(
    'verseNumber',
  );
  @override
  late final GeneratedColumn<int> verseNumber = GeneratedColumn<int>(
    'verse_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterTitleMeta = const VerificationMeta(
    'chapterTitle',
  );
  @override
  late final GeneratedColumn<String> chapterTitle = GeneratedColumn<String>(
    'chapter_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _referenceMeta = const VerificationMeta(
    'reference',
  );
  @override
  late final GeneratedColumn<String> reference = GeneratedColumn<String>(
    'reference',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _sanskritVerseMeta = const VerificationMeta(
    'sanskritVerse',
  );
  @override
  late final GeneratedColumn<String> sanskritVerse = GeneratedColumn<String>(
    'sanskrit_verse',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transliterationMeta = const VerificationMeta(
    'transliteration',
  );
  @override
  late final GeneratedColumn<String> transliteration = GeneratedColumn<String>(
    'transliteration',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _anvayaMeta = const VerificationMeta('anvaya');
  @override
  late final GeneratedColumn<String> anvaya = GeneratedColumn<String>(
    'anvaya',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _wordBreakdownJsonMeta = const VerificationMeta(
    'wordBreakdownJson',
  );
  @override
  late final GeneratedColumn<String> wordBreakdownJson =
      GeneratedColumn<String>(
        'word_breakdown_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _asItIsMeaningMeta = const VerificationMeta(
    'asItIsMeaning',
  );
  @override
  late final GeneratedColumn<String> asItIsMeaning = GeneratedColumn<String>(
    'as_it_is_meaning',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _vedanticExplanationMeta =
      const VerificationMeta('vedanticExplanation');
  @override
  late final GeneratedColumn<String> vedanticExplanation =
      GeneratedColumn<String>(
        'vedantic_explanation',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      );
  static const VerificationMeta _keyConceptsJsonMeta = const VerificationMeta(
    'keyConceptsJson',
  );
  @override
  late final GeneratedColumn<String> keyConceptsJson = GeneratedColumn<String>(
    'key_concepts_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _isMahavakyaMeta = const VerificationMeta(
    'isMahavakya',
  );
  @override
  late final GeneratedColumn<bool> isMahavakya = GeneratedColumn<bool>(
    'is_mahavakya',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_mahavakya" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _mahavakyaTextMeta = const VerificationMeta(
    'mahavakyaText',
  );
  @override
  late final GeneratedColumn<String> mahavakyaText = GeneratedColumn<String>(
    'mahavakya_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contemplationQuestionMeta =
      const VerificationMeta('contemplationQuestion');
  @override
  late final GeneratedColumn<String> contemplationQuestion =
      GeneratedColumn<String>(
        'contemplation_question',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      );
  static const VerificationMeta _audioAssetUrlMeta = const VerificationMeta(
    'audioAssetUrl',
  );
  @override
  late final GeneratedColumn<String> audioAssetUrl = GeneratedColumn<String>(
    'audio_asset_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _translationsJsonMeta = const VerificationMeta(
    'translationsJson',
  );
  @override
  late final GeneratedColumn<String> translationsJson = GeneratedColumn<String>(
    'translations_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    scriptureId,
    chapterNumber,
    verseNumber,
    chapterTitle,
    reference,
    sanskritVerse,
    transliteration,
    anvaya,
    wordBreakdownJson,
    asItIsMeaning,
    vedanticExplanation,
    keyConceptsJson,
    isMahavakya,
    mahavakyaText,
    contemplationQuestion,
    audioAssetUrl,
    translationsJson,
    sortOrder,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'verses';
  @override
  VerificationContext validateIntegrity(
    Insertable<Verse> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('scripture_id')) {
      context.handle(
        _scriptureIdMeta,
        scriptureId.isAcceptableOrUnknown(
          data['scripture_id']!,
          _scriptureIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scriptureIdMeta);
    }
    if (data.containsKey('chapter_number')) {
      context.handle(
        _chapterNumberMeta,
        chapterNumber.isAcceptableOrUnknown(
          data['chapter_number']!,
          _chapterNumberMeta,
        ),
      );
    }
    if (data.containsKey('verse_number')) {
      context.handle(
        _verseNumberMeta,
        verseNumber.isAcceptableOrUnknown(
          data['verse_number']!,
          _verseNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_verseNumberMeta);
    }
    if (data.containsKey('chapter_title')) {
      context.handle(
        _chapterTitleMeta,
        chapterTitle.isAcceptableOrUnknown(
          data['chapter_title']!,
          _chapterTitleMeta,
        ),
      );
    }
    if (data.containsKey('reference')) {
      context.handle(
        _referenceMeta,
        reference.isAcceptableOrUnknown(data['reference']!, _referenceMeta),
      );
    }
    if (data.containsKey('sanskrit_verse')) {
      context.handle(
        _sanskritVerseMeta,
        sanskritVerse.isAcceptableOrUnknown(
          data['sanskrit_verse']!,
          _sanskritVerseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sanskritVerseMeta);
    }
    if (data.containsKey('transliteration')) {
      context.handle(
        _transliterationMeta,
        transliteration.isAcceptableOrUnknown(
          data['transliteration']!,
          _transliterationMeta,
        ),
      );
    }
    if (data.containsKey('anvaya')) {
      context.handle(
        _anvayaMeta,
        anvaya.isAcceptableOrUnknown(data['anvaya']!, _anvayaMeta),
      );
    }
    if (data.containsKey('word_breakdown_json')) {
      context.handle(
        _wordBreakdownJsonMeta,
        wordBreakdownJson.isAcceptableOrUnknown(
          data['word_breakdown_json']!,
          _wordBreakdownJsonMeta,
        ),
      );
    }
    if (data.containsKey('as_it_is_meaning')) {
      context.handle(
        _asItIsMeaningMeta,
        asItIsMeaning.isAcceptableOrUnknown(
          data['as_it_is_meaning']!,
          _asItIsMeaningMeta,
        ),
      );
    }
    if (data.containsKey('vedantic_explanation')) {
      context.handle(
        _vedanticExplanationMeta,
        vedanticExplanation.isAcceptableOrUnknown(
          data['vedantic_explanation']!,
          _vedanticExplanationMeta,
        ),
      );
    }
    if (data.containsKey('key_concepts_json')) {
      context.handle(
        _keyConceptsJsonMeta,
        keyConceptsJson.isAcceptableOrUnknown(
          data['key_concepts_json']!,
          _keyConceptsJsonMeta,
        ),
      );
    }
    if (data.containsKey('is_mahavakya')) {
      context.handle(
        _isMahavakyaMeta,
        isMahavakya.isAcceptableOrUnknown(
          data['is_mahavakya']!,
          _isMahavakyaMeta,
        ),
      );
    }
    if (data.containsKey('mahavakya_text')) {
      context.handle(
        _mahavakyaTextMeta,
        mahavakyaText.isAcceptableOrUnknown(
          data['mahavakya_text']!,
          _mahavakyaTextMeta,
        ),
      );
    }
    if (data.containsKey('contemplation_question')) {
      context.handle(
        _contemplationQuestionMeta,
        contemplationQuestion.isAcceptableOrUnknown(
          data['contemplation_question']!,
          _contemplationQuestionMeta,
        ),
      );
    }
    if (data.containsKey('audio_asset_url')) {
      context.handle(
        _audioAssetUrlMeta,
        audioAssetUrl.isAcceptableOrUnknown(
          data['audio_asset_url']!,
          _audioAssetUrlMeta,
        ),
      );
    }
    if (data.containsKey('translations_json')) {
      context.handle(
        _translationsJsonMeta,
        translationsJson.isAcceptableOrUnknown(
          data['translations_json']!,
          _translationsJsonMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Verse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Verse(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      scriptureId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scripture_id'],
      )!,
      chapterNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter_number'],
      )!,
      verseNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}verse_number'],
      )!,
      chapterTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_title'],
      )!,
      reference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference'],
      )!,
      sanskritVerse: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sanskrit_verse'],
      )!,
      transliteration: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transliteration'],
      )!,
      anvaya: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anvaya'],
      )!,
      wordBreakdownJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}word_breakdown_json'],
      )!,
      asItIsMeaning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}as_it_is_meaning'],
      )!,
      vedanticExplanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vedantic_explanation'],
      )!,
      keyConceptsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key_concepts_json'],
      )!,
      isMahavakya: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_mahavakya'],
      )!,
      mahavakyaText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mahavakya_text'],
      ),
      contemplationQuestion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contemplation_question'],
      )!,
      audioAssetUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audio_asset_url'],
      ),
      translationsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translations_json'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $VersesTable createAlias(String alias) {
    return $VersesTable(attachedDatabase, alias);
  }
}

class Verse extends DataClass implements Insertable<Verse> {
  final String id;
  final String scriptureId;
  final int chapterNumber;
  final int verseNumber;
  final String chapterTitle;
  final String reference;
  final String sanskritVerse;
  final String transliteration;
  final String anvaya;
  final String wordBreakdownJson;
  final String asItIsMeaning;
  final String vedanticExplanation;
  final String keyConceptsJson;
  final bool isMahavakya;
  final String? mahavakyaText;
  final String contemplationQuestion;
  final String? audioAssetUrl;
  final String translationsJson;
  final int sortOrder;
  final DateTime updatedAt;
  const Verse({
    required this.id,
    required this.scriptureId,
    required this.chapterNumber,
    required this.verseNumber,
    required this.chapterTitle,
    required this.reference,
    required this.sanskritVerse,
    required this.transliteration,
    required this.anvaya,
    required this.wordBreakdownJson,
    required this.asItIsMeaning,
    required this.vedanticExplanation,
    required this.keyConceptsJson,
    required this.isMahavakya,
    this.mahavakyaText,
    required this.contemplationQuestion,
    this.audioAssetUrl,
    required this.translationsJson,
    required this.sortOrder,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['scripture_id'] = Variable<String>(scriptureId);
    map['chapter_number'] = Variable<int>(chapterNumber);
    map['verse_number'] = Variable<int>(verseNumber);
    map['chapter_title'] = Variable<String>(chapterTitle);
    map['reference'] = Variable<String>(reference);
    map['sanskrit_verse'] = Variable<String>(sanskritVerse);
    map['transliteration'] = Variable<String>(transliteration);
    map['anvaya'] = Variable<String>(anvaya);
    map['word_breakdown_json'] = Variable<String>(wordBreakdownJson);
    map['as_it_is_meaning'] = Variable<String>(asItIsMeaning);
    map['vedantic_explanation'] = Variable<String>(vedanticExplanation);
    map['key_concepts_json'] = Variable<String>(keyConceptsJson);
    map['is_mahavakya'] = Variable<bool>(isMahavakya);
    if (!nullToAbsent || mahavakyaText != null) {
      map['mahavakya_text'] = Variable<String>(mahavakyaText);
    }
    map['contemplation_question'] = Variable<String>(contemplationQuestion);
    if (!nullToAbsent || audioAssetUrl != null) {
      map['audio_asset_url'] = Variable<String>(audioAssetUrl);
    }
    map['translations_json'] = Variable<String>(translationsJson);
    map['sort_order'] = Variable<int>(sortOrder);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  VersesCompanion toCompanion(bool nullToAbsent) {
    return VersesCompanion(
      id: Value(id),
      scriptureId: Value(scriptureId),
      chapterNumber: Value(chapterNumber),
      verseNumber: Value(verseNumber),
      chapterTitle: Value(chapterTitle),
      reference: Value(reference),
      sanskritVerse: Value(sanskritVerse),
      transliteration: Value(transliteration),
      anvaya: Value(anvaya),
      wordBreakdownJson: Value(wordBreakdownJson),
      asItIsMeaning: Value(asItIsMeaning),
      vedanticExplanation: Value(vedanticExplanation),
      keyConceptsJson: Value(keyConceptsJson),
      isMahavakya: Value(isMahavakya),
      mahavakyaText: mahavakyaText == null && nullToAbsent
          ? const Value.absent()
          : Value(mahavakyaText),
      contemplationQuestion: Value(contemplationQuestion),
      audioAssetUrl: audioAssetUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(audioAssetUrl),
      translationsJson: Value(translationsJson),
      sortOrder: Value(sortOrder),
      updatedAt: Value(updatedAt),
    );
  }

  factory Verse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Verse(
      id: serializer.fromJson<String>(json['id']),
      scriptureId: serializer.fromJson<String>(json['scriptureId']),
      chapterNumber: serializer.fromJson<int>(json['chapterNumber']),
      verseNumber: serializer.fromJson<int>(json['verseNumber']),
      chapterTitle: serializer.fromJson<String>(json['chapterTitle']),
      reference: serializer.fromJson<String>(json['reference']),
      sanskritVerse: serializer.fromJson<String>(json['sanskritVerse']),
      transliteration: serializer.fromJson<String>(json['transliteration']),
      anvaya: serializer.fromJson<String>(json['anvaya']),
      wordBreakdownJson: serializer.fromJson<String>(json['wordBreakdownJson']),
      asItIsMeaning: serializer.fromJson<String>(json['asItIsMeaning']),
      vedanticExplanation: serializer.fromJson<String>(
        json['vedanticExplanation'],
      ),
      keyConceptsJson: serializer.fromJson<String>(json['keyConceptsJson']),
      isMahavakya: serializer.fromJson<bool>(json['isMahavakya']),
      mahavakyaText: serializer.fromJson<String?>(json['mahavakyaText']),
      contemplationQuestion: serializer.fromJson<String>(
        json['contemplationQuestion'],
      ),
      audioAssetUrl: serializer.fromJson<String?>(json['audioAssetUrl']),
      translationsJson: serializer.fromJson<String>(json['translationsJson']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'scriptureId': serializer.toJson<String>(scriptureId),
      'chapterNumber': serializer.toJson<int>(chapterNumber),
      'verseNumber': serializer.toJson<int>(verseNumber),
      'chapterTitle': serializer.toJson<String>(chapterTitle),
      'reference': serializer.toJson<String>(reference),
      'sanskritVerse': serializer.toJson<String>(sanskritVerse),
      'transliteration': serializer.toJson<String>(transliteration),
      'anvaya': serializer.toJson<String>(anvaya),
      'wordBreakdownJson': serializer.toJson<String>(wordBreakdownJson),
      'asItIsMeaning': serializer.toJson<String>(asItIsMeaning),
      'vedanticExplanation': serializer.toJson<String>(vedanticExplanation),
      'keyConceptsJson': serializer.toJson<String>(keyConceptsJson),
      'isMahavakya': serializer.toJson<bool>(isMahavakya),
      'mahavakyaText': serializer.toJson<String?>(mahavakyaText),
      'contemplationQuestion': serializer.toJson<String>(contemplationQuestion),
      'audioAssetUrl': serializer.toJson<String?>(audioAssetUrl),
      'translationsJson': serializer.toJson<String>(translationsJson),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Verse copyWith({
    String? id,
    String? scriptureId,
    int? chapterNumber,
    int? verseNumber,
    String? chapterTitle,
    String? reference,
    String? sanskritVerse,
    String? transliteration,
    String? anvaya,
    String? wordBreakdownJson,
    String? asItIsMeaning,
    String? vedanticExplanation,
    String? keyConceptsJson,
    bool? isMahavakya,
    Value<String?> mahavakyaText = const Value.absent(),
    String? contemplationQuestion,
    Value<String?> audioAssetUrl = const Value.absent(),
    String? translationsJson,
    int? sortOrder,
    DateTime? updatedAt,
  }) => Verse(
    id: id ?? this.id,
    scriptureId: scriptureId ?? this.scriptureId,
    chapterNumber: chapterNumber ?? this.chapterNumber,
    verseNumber: verseNumber ?? this.verseNumber,
    chapterTitle: chapterTitle ?? this.chapterTitle,
    reference: reference ?? this.reference,
    sanskritVerse: sanskritVerse ?? this.sanskritVerse,
    transliteration: transliteration ?? this.transliteration,
    anvaya: anvaya ?? this.anvaya,
    wordBreakdownJson: wordBreakdownJson ?? this.wordBreakdownJson,
    asItIsMeaning: asItIsMeaning ?? this.asItIsMeaning,
    vedanticExplanation: vedanticExplanation ?? this.vedanticExplanation,
    keyConceptsJson: keyConceptsJson ?? this.keyConceptsJson,
    isMahavakya: isMahavakya ?? this.isMahavakya,
    mahavakyaText: mahavakyaText.present
        ? mahavakyaText.value
        : this.mahavakyaText,
    contemplationQuestion: contemplationQuestion ?? this.contemplationQuestion,
    audioAssetUrl: audioAssetUrl.present
        ? audioAssetUrl.value
        : this.audioAssetUrl,
    translationsJson: translationsJson ?? this.translationsJson,
    sortOrder: sortOrder ?? this.sortOrder,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Verse copyWithCompanion(VersesCompanion data) {
    return Verse(
      id: data.id.present ? data.id.value : this.id,
      scriptureId: data.scriptureId.present
          ? data.scriptureId.value
          : this.scriptureId,
      chapterNumber: data.chapterNumber.present
          ? data.chapterNumber.value
          : this.chapterNumber,
      verseNumber: data.verseNumber.present
          ? data.verseNumber.value
          : this.verseNumber,
      chapterTitle: data.chapterTitle.present
          ? data.chapterTitle.value
          : this.chapterTitle,
      reference: data.reference.present ? data.reference.value : this.reference,
      sanskritVerse: data.sanskritVerse.present
          ? data.sanskritVerse.value
          : this.sanskritVerse,
      transliteration: data.transliteration.present
          ? data.transliteration.value
          : this.transliteration,
      anvaya: data.anvaya.present ? data.anvaya.value : this.anvaya,
      wordBreakdownJson: data.wordBreakdownJson.present
          ? data.wordBreakdownJson.value
          : this.wordBreakdownJson,
      asItIsMeaning: data.asItIsMeaning.present
          ? data.asItIsMeaning.value
          : this.asItIsMeaning,
      vedanticExplanation: data.vedanticExplanation.present
          ? data.vedanticExplanation.value
          : this.vedanticExplanation,
      keyConceptsJson: data.keyConceptsJson.present
          ? data.keyConceptsJson.value
          : this.keyConceptsJson,
      isMahavakya: data.isMahavakya.present
          ? data.isMahavakya.value
          : this.isMahavakya,
      mahavakyaText: data.mahavakyaText.present
          ? data.mahavakyaText.value
          : this.mahavakyaText,
      contemplationQuestion: data.contemplationQuestion.present
          ? data.contemplationQuestion.value
          : this.contemplationQuestion,
      audioAssetUrl: data.audioAssetUrl.present
          ? data.audioAssetUrl.value
          : this.audioAssetUrl,
      translationsJson: data.translationsJson.present
          ? data.translationsJson.value
          : this.translationsJson,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Verse(')
          ..write('id: $id, ')
          ..write('scriptureId: $scriptureId, ')
          ..write('chapterNumber: $chapterNumber, ')
          ..write('verseNumber: $verseNumber, ')
          ..write('chapterTitle: $chapterTitle, ')
          ..write('reference: $reference, ')
          ..write('sanskritVerse: $sanskritVerse, ')
          ..write('transliteration: $transliteration, ')
          ..write('anvaya: $anvaya, ')
          ..write('wordBreakdownJson: $wordBreakdownJson, ')
          ..write('asItIsMeaning: $asItIsMeaning, ')
          ..write('vedanticExplanation: $vedanticExplanation, ')
          ..write('keyConceptsJson: $keyConceptsJson, ')
          ..write('isMahavakya: $isMahavakya, ')
          ..write('mahavakyaText: $mahavakyaText, ')
          ..write('contemplationQuestion: $contemplationQuestion, ')
          ..write('audioAssetUrl: $audioAssetUrl, ')
          ..write('translationsJson: $translationsJson, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    scriptureId,
    chapterNumber,
    verseNumber,
    chapterTitle,
    reference,
    sanskritVerse,
    transliteration,
    anvaya,
    wordBreakdownJson,
    asItIsMeaning,
    vedanticExplanation,
    keyConceptsJson,
    isMahavakya,
    mahavakyaText,
    contemplationQuestion,
    audioAssetUrl,
    translationsJson,
    sortOrder,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Verse &&
          other.id == this.id &&
          other.scriptureId == this.scriptureId &&
          other.chapterNumber == this.chapterNumber &&
          other.verseNumber == this.verseNumber &&
          other.chapterTitle == this.chapterTitle &&
          other.reference == this.reference &&
          other.sanskritVerse == this.sanskritVerse &&
          other.transliteration == this.transliteration &&
          other.anvaya == this.anvaya &&
          other.wordBreakdownJson == this.wordBreakdownJson &&
          other.asItIsMeaning == this.asItIsMeaning &&
          other.vedanticExplanation == this.vedanticExplanation &&
          other.keyConceptsJson == this.keyConceptsJson &&
          other.isMahavakya == this.isMahavakya &&
          other.mahavakyaText == this.mahavakyaText &&
          other.contemplationQuestion == this.contemplationQuestion &&
          other.audioAssetUrl == this.audioAssetUrl &&
          other.translationsJson == this.translationsJson &&
          other.sortOrder == this.sortOrder &&
          other.updatedAt == this.updatedAt);
}

class VersesCompanion extends UpdateCompanion<Verse> {
  final Value<String> id;
  final Value<String> scriptureId;
  final Value<int> chapterNumber;
  final Value<int> verseNumber;
  final Value<String> chapterTitle;
  final Value<String> reference;
  final Value<String> sanskritVerse;
  final Value<String> transliteration;
  final Value<String> anvaya;
  final Value<String> wordBreakdownJson;
  final Value<String> asItIsMeaning;
  final Value<String> vedanticExplanation;
  final Value<String> keyConceptsJson;
  final Value<bool> isMahavakya;
  final Value<String?> mahavakyaText;
  final Value<String> contemplationQuestion;
  final Value<String?> audioAssetUrl;
  final Value<String> translationsJson;
  final Value<int> sortOrder;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const VersesCompanion({
    this.id = const Value.absent(),
    this.scriptureId = const Value.absent(),
    this.chapterNumber = const Value.absent(),
    this.verseNumber = const Value.absent(),
    this.chapterTitle = const Value.absent(),
    this.reference = const Value.absent(),
    this.sanskritVerse = const Value.absent(),
    this.transliteration = const Value.absent(),
    this.anvaya = const Value.absent(),
    this.wordBreakdownJson = const Value.absent(),
    this.asItIsMeaning = const Value.absent(),
    this.vedanticExplanation = const Value.absent(),
    this.keyConceptsJson = const Value.absent(),
    this.isMahavakya = const Value.absent(),
    this.mahavakyaText = const Value.absent(),
    this.contemplationQuestion = const Value.absent(),
    this.audioAssetUrl = const Value.absent(),
    this.translationsJson = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VersesCompanion.insert({
    required String id,
    required String scriptureId,
    this.chapterNumber = const Value.absent(),
    required int verseNumber,
    this.chapterTitle = const Value.absent(),
    this.reference = const Value.absent(),
    required String sanskritVerse,
    this.transliteration = const Value.absent(),
    this.anvaya = const Value.absent(),
    this.wordBreakdownJson = const Value.absent(),
    this.asItIsMeaning = const Value.absent(),
    this.vedanticExplanation = const Value.absent(),
    this.keyConceptsJson = const Value.absent(),
    this.isMahavakya = const Value.absent(),
    this.mahavakyaText = const Value.absent(),
    this.contemplationQuestion = const Value.absent(),
    this.audioAssetUrl = const Value.absent(),
    this.translationsJson = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       scriptureId = Value(scriptureId),
       verseNumber = Value(verseNumber),
       sanskritVerse = Value(sanskritVerse);
  static Insertable<Verse> custom({
    Expression<String>? id,
    Expression<String>? scriptureId,
    Expression<int>? chapterNumber,
    Expression<int>? verseNumber,
    Expression<String>? chapterTitle,
    Expression<String>? reference,
    Expression<String>? sanskritVerse,
    Expression<String>? transliteration,
    Expression<String>? anvaya,
    Expression<String>? wordBreakdownJson,
    Expression<String>? asItIsMeaning,
    Expression<String>? vedanticExplanation,
    Expression<String>? keyConceptsJson,
    Expression<bool>? isMahavakya,
    Expression<String>? mahavakyaText,
    Expression<String>? contemplationQuestion,
    Expression<String>? audioAssetUrl,
    Expression<String>? translationsJson,
    Expression<int>? sortOrder,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scriptureId != null) 'scripture_id': scriptureId,
      if (chapterNumber != null) 'chapter_number': chapterNumber,
      if (verseNumber != null) 'verse_number': verseNumber,
      if (chapterTitle != null) 'chapter_title': chapterTitle,
      if (reference != null) 'reference': reference,
      if (sanskritVerse != null) 'sanskrit_verse': sanskritVerse,
      if (transliteration != null) 'transliteration': transliteration,
      if (anvaya != null) 'anvaya': anvaya,
      if (wordBreakdownJson != null) 'word_breakdown_json': wordBreakdownJson,
      if (asItIsMeaning != null) 'as_it_is_meaning': asItIsMeaning,
      if (vedanticExplanation != null)
        'vedantic_explanation': vedanticExplanation,
      if (keyConceptsJson != null) 'key_concepts_json': keyConceptsJson,
      if (isMahavakya != null) 'is_mahavakya': isMahavakya,
      if (mahavakyaText != null) 'mahavakya_text': mahavakyaText,
      if (contemplationQuestion != null)
        'contemplation_question': contemplationQuestion,
      if (audioAssetUrl != null) 'audio_asset_url': audioAssetUrl,
      if (translationsJson != null) 'translations_json': translationsJson,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VersesCompanion copyWith({
    Value<String>? id,
    Value<String>? scriptureId,
    Value<int>? chapterNumber,
    Value<int>? verseNumber,
    Value<String>? chapterTitle,
    Value<String>? reference,
    Value<String>? sanskritVerse,
    Value<String>? transliteration,
    Value<String>? anvaya,
    Value<String>? wordBreakdownJson,
    Value<String>? asItIsMeaning,
    Value<String>? vedanticExplanation,
    Value<String>? keyConceptsJson,
    Value<bool>? isMahavakya,
    Value<String?>? mahavakyaText,
    Value<String>? contemplationQuestion,
    Value<String?>? audioAssetUrl,
    Value<String>? translationsJson,
    Value<int>? sortOrder,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return VersesCompanion(
      id: id ?? this.id,
      scriptureId: scriptureId ?? this.scriptureId,
      chapterNumber: chapterNumber ?? this.chapterNumber,
      verseNumber: verseNumber ?? this.verseNumber,
      chapterTitle: chapterTitle ?? this.chapterTitle,
      reference: reference ?? this.reference,
      sanskritVerse: sanskritVerse ?? this.sanskritVerse,
      transliteration: transliteration ?? this.transliteration,
      anvaya: anvaya ?? this.anvaya,
      wordBreakdownJson: wordBreakdownJson ?? this.wordBreakdownJson,
      asItIsMeaning: asItIsMeaning ?? this.asItIsMeaning,
      vedanticExplanation: vedanticExplanation ?? this.vedanticExplanation,
      keyConceptsJson: keyConceptsJson ?? this.keyConceptsJson,
      isMahavakya: isMahavakya ?? this.isMahavakya,
      mahavakyaText: mahavakyaText ?? this.mahavakyaText,
      contemplationQuestion:
          contemplationQuestion ?? this.contemplationQuestion,
      audioAssetUrl: audioAssetUrl ?? this.audioAssetUrl,
      translationsJson: translationsJson ?? this.translationsJson,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (scriptureId.present) {
      map['scripture_id'] = Variable<String>(scriptureId.value);
    }
    if (chapterNumber.present) {
      map['chapter_number'] = Variable<int>(chapterNumber.value);
    }
    if (verseNumber.present) {
      map['verse_number'] = Variable<int>(verseNumber.value);
    }
    if (chapterTitle.present) {
      map['chapter_title'] = Variable<String>(chapterTitle.value);
    }
    if (reference.present) {
      map['reference'] = Variable<String>(reference.value);
    }
    if (sanskritVerse.present) {
      map['sanskrit_verse'] = Variable<String>(sanskritVerse.value);
    }
    if (transliteration.present) {
      map['transliteration'] = Variable<String>(transliteration.value);
    }
    if (anvaya.present) {
      map['anvaya'] = Variable<String>(anvaya.value);
    }
    if (wordBreakdownJson.present) {
      map['word_breakdown_json'] = Variable<String>(wordBreakdownJson.value);
    }
    if (asItIsMeaning.present) {
      map['as_it_is_meaning'] = Variable<String>(asItIsMeaning.value);
    }
    if (vedanticExplanation.present) {
      map['vedantic_explanation'] = Variable<String>(vedanticExplanation.value);
    }
    if (keyConceptsJson.present) {
      map['key_concepts_json'] = Variable<String>(keyConceptsJson.value);
    }
    if (isMahavakya.present) {
      map['is_mahavakya'] = Variable<bool>(isMahavakya.value);
    }
    if (mahavakyaText.present) {
      map['mahavakya_text'] = Variable<String>(mahavakyaText.value);
    }
    if (contemplationQuestion.present) {
      map['contemplation_question'] = Variable<String>(
        contemplationQuestion.value,
      );
    }
    if (audioAssetUrl.present) {
      map['audio_asset_url'] = Variable<String>(audioAssetUrl.value);
    }
    if (translationsJson.present) {
      map['translations_json'] = Variable<String>(translationsJson.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VersesCompanion(')
          ..write('id: $id, ')
          ..write('scriptureId: $scriptureId, ')
          ..write('chapterNumber: $chapterNumber, ')
          ..write('verseNumber: $verseNumber, ')
          ..write('chapterTitle: $chapterTitle, ')
          ..write('reference: $reference, ')
          ..write('sanskritVerse: $sanskritVerse, ')
          ..write('transliteration: $transliteration, ')
          ..write('anvaya: $anvaya, ')
          ..write('wordBreakdownJson: $wordBreakdownJson, ')
          ..write('asItIsMeaning: $asItIsMeaning, ')
          ..write('vedanticExplanation: $vedanticExplanation, ')
          ..write('keyConceptsJson: $keyConceptsJson, ')
          ..write('isMahavakya: $isMahavakya, ')
          ..write('mahavakyaText: $mahavakyaText, ')
          ..write('contemplationQuestion: $contemplationQuestion, ')
          ..write('audioAssetUrl: $audioAssetUrl, ')
          ..write('translationsJson: $translationsJson, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DictionaryEntriesTable extends DictionaryEntries
    with TableInfo<$DictionaryEntriesTable, DictionaryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DictionaryEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sanskritWordMeta = const VerificationMeta(
    'sanskritWord',
  );
  @override
  late final GeneratedColumn<String> sanskritWord = GeneratedColumn<String>(
    'sanskrit_word',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transliterationMeta = const VerificationMeta(
    'transliteration',
  );
  @override
  late final GeneratedColumn<String> transliteration = GeneratedColumn<String>(
    'transliteration',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _grammaticalCategoryMeta =
      const VerificationMeta('grammaticalCategory');
  @override
  late final GeneratedColumn<String> grammaticalCategory =
      GeneratedColumn<String>(
        'grammatical_category',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      );
  static const VerificationMeta _rootAndBreakdownMeta = const VerificationMeta(
    'rootAndBreakdown',
  );
  @override
  late final GeneratedColumn<String> rootAndBreakdown = GeneratedColumn<String>(
    'root_and_breakdown',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _literalMeaningMeta = const VerificationMeta(
    'literalMeaning',
  );
  @override
  late final GeneratedColumn<String> literalMeaning = GeneratedColumn<String>(
    'literal_meaning',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _vedanticMeaningMeta = const VerificationMeta(
    'vedanticMeaning',
  );
  @override
  late final GeneratedColumn<String> vedanticMeaning = GeneratedColumn<String>(
    'vedantic_meaning',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _classicalAnalogyMeta = const VerificationMeta(
    'classicalAnalogy',
  );
  @override
  late final GeneratedColumn<String> classicalAnalogy = GeneratedColumn<String>(
    'classical_analogy',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _keyVersesJsonMeta = const VerificationMeta(
    'keyVersesJson',
  );
  @override
  late final GeneratedColumn<String> keyVersesJson = GeneratedColumn<String>(
    'key_verses_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _translationsJsonMeta = const VerificationMeta(
    'translationsJson',
  );
  @override
  late final GeneratedColumn<String> translationsJson = GeneratedColumn<String>(
    'translations_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sanskritWord,
    transliteration,
    grammaticalCategory,
    rootAndBreakdown,
    literalMeaning,
    vedanticMeaning,
    classicalAnalogy,
    category,
    keyVersesJson,
    translationsJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dictionary_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<DictionaryEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('sanskrit_word')) {
      context.handle(
        _sanskritWordMeta,
        sanskritWord.isAcceptableOrUnknown(
          data['sanskrit_word']!,
          _sanskritWordMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sanskritWordMeta);
    }
    if (data.containsKey('transliteration')) {
      context.handle(
        _transliterationMeta,
        transliteration.isAcceptableOrUnknown(
          data['transliteration']!,
          _transliterationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transliterationMeta);
    }
    if (data.containsKey('grammatical_category')) {
      context.handle(
        _grammaticalCategoryMeta,
        grammaticalCategory.isAcceptableOrUnknown(
          data['grammatical_category']!,
          _grammaticalCategoryMeta,
        ),
      );
    }
    if (data.containsKey('root_and_breakdown')) {
      context.handle(
        _rootAndBreakdownMeta,
        rootAndBreakdown.isAcceptableOrUnknown(
          data['root_and_breakdown']!,
          _rootAndBreakdownMeta,
        ),
      );
    }
    if (data.containsKey('literal_meaning')) {
      context.handle(
        _literalMeaningMeta,
        literalMeaning.isAcceptableOrUnknown(
          data['literal_meaning']!,
          _literalMeaningMeta,
        ),
      );
    }
    if (data.containsKey('vedantic_meaning')) {
      context.handle(
        _vedanticMeaningMeta,
        vedanticMeaning.isAcceptableOrUnknown(
          data['vedantic_meaning']!,
          _vedanticMeaningMeta,
        ),
      );
    }
    if (data.containsKey('classical_analogy')) {
      context.handle(
        _classicalAnalogyMeta,
        classicalAnalogy.isAcceptableOrUnknown(
          data['classical_analogy']!,
          _classicalAnalogyMeta,
        ),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('key_verses_json')) {
      context.handle(
        _keyVersesJsonMeta,
        keyVersesJson.isAcceptableOrUnknown(
          data['key_verses_json']!,
          _keyVersesJsonMeta,
        ),
      );
    }
    if (data.containsKey('translations_json')) {
      context.handle(
        _translationsJsonMeta,
        translationsJson.isAcceptableOrUnknown(
          data['translations_json']!,
          _translationsJsonMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DictionaryEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DictionaryEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sanskritWord: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sanskrit_word'],
      )!,
      transliteration: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transliteration'],
      )!,
      grammaticalCategory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}grammatical_category'],
      )!,
      rootAndBreakdown: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}root_and_breakdown'],
      )!,
      literalMeaning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}literal_meaning'],
      )!,
      vedanticMeaning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}vedantic_meaning'],
      )!,
      classicalAnalogy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}classical_analogy'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      keyVersesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key_verses_json'],
      )!,
      translationsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translations_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DictionaryEntriesTable createAlias(String alias) {
    return $DictionaryEntriesTable(attachedDatabase, alias);
  }
}

class DictionaryEntry extends DataClass implements Insertable<DictionaryEntry> {
  final String id;
  final String sanskritWord;
  final String transliteration;
  final String grammaticalCategory;
  final String rootAndBreakdown;
  final String literalMeaning;
  final String vedanticMeaning;
  final String classicalAnalogy;
  final String category;
  final String keyVersesJson;
  final String translationsJson;
  final DateTime updatedAt;
  const DictionaryEntry({
    required this.id,
    required this.sanskritWord,
    required this.transliteration,
    required this.grammaticalCategory,
    required this.rootAndBreakdown,
    required this.literalMeaning,
    required this.vedanticMeaning,
    required this.classicalAnalogy,
    required this.category,
    required this.keyVersesJson,
    required this.translationsJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['sanskrit_word'] = Variable<String>(sanskritWord);
    map['transliteration'] = Variable<String>(transliteration);
    map['grammatical_category'] = Variable<String>(grammaticalCategory);
    map['root_and_breakdown'] = Variable<String>(rootAndBreakdown);
    map['literal_meaning'] = Variable<String>(literalMeaning);
    map['vedantic_meaning'] = Variable<String>(vedanticMeaning);
    map['classical_analogy'] = Variable<String>(classicalAnalogy);
    map['category'] = Variable<String>(category);
    map['key_verses_json'] = Variable<String>(keyVersesJson);
    map['translations_json'] = Variable<String>(translationsJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DictionaryEntriesCompanion toCompanion(bool nullToAbsent) {
    return DictionaryEntriesCompanion(
      id: Value(id),
      sanskritWord: Value(sanskritWord),
      transliteration: Value(transliteration),
      grammaticalCategory: Value(grammaticalCategory),
      rootAndBreakdown: Value(rootAndBreakdown),
      literalMeaning: Value(literalMeaning),
      vedanticMeaning: Value(vedanticMeaning),
      classicalAnalogy: Value(classicalAnalogy),
      category: Value(category),
      keyVersesJson: Value(keyVersesJson),
      translationsJson: Value(translationsJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory DictionaryEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DictionaryEntry(
      id: serializer.fromJson<String>(json['id']),
      sanskritWord: serializer.fromJson<String>(json['sanskritWord']),
      transliteration: serializer.fromJson<String>(json['transliteration']),
      grammaticalCategory: serializer.fromJson<String>(
        json['grammaticalCategory'],
      ),
      rootAndBreakdown: serializer.fromJson<String>(json['rootAndBreakdown']),
      literalMeaning: serializer.fromJson<String>(json['literalMeaning']),
      vedanticMeaning: serializer.fromJson<String>(json['vedanticMeaning']),
      classicalAnalogy: serializer.fromJson<String>(json['classicalAnalogy']),
      category: serializer.fromJson<String>(json['category']),
      keyVersesJson: serializer.fromJson<String>(json['keyVersesJson']),
      translationsJson: serializer.fromJson<String>(json['translationsJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sanskritWord': serializer.toJson<String>(sanskritWord),
      'transliteration': serializer.toJson<String>(transliteration),
      'grammaticalCategory': serializer.toJson<String>(grammaticalCategory),
      'rootAndBreakdown': serializer.toJson<String>(rootAndBreakdown),
      'literalMeaning': serializer.toJson<String>(literalMeaning),
      'vedanticMeaning': serializer.toJson<String>(vedanticMeaning),
      'classicalAnalogy': serializer.toJson<String>(classicalAnalogy),
      'category': serializer.toJson<String>(category),
      'keyVersesJson': serializer.toJson<String>(keyVersesJson),
      'translationsJson': serializer.toJson<String>(translationsJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DictionaryEntry copyWith({
    String? id,
    String? sanskritWord,
    String? transliteration,
    String? grammaticalCategory,
    String? rootAndBreakdown,
    String? literalMeaning,
    String? vedanticMeaning,
    String? classicalAnalogy,
    String? category,
    String? keyVersesJson,
    String? translationsJson,
    DateTime? updatedAt,
  }) => DictionaryEntry(
    id: id ?? this.id,
    sanskritWord: sanskritWord ?? this.sanskritWord,
    transliteration: transliteration ?? this.transliteration,
    grammaticalCategory: grammaticalCategory ?? this.grammaticalCategory,
    rootAndBreakdown: rootAndBreakdown ?? this.rootAndBreakdown,
    literalMeaning: literalMeaning ?? this.literalMeaning,
    vedanticMeaning: vedanticMeaning ?? this.vedanticMeaning,
    classicalAnalogy: classicalAnalogy ?? this.classicalAnalogy,
    category: category ?? this.category,
    keyVersesJson: keyVersesJson ?? this.keyVersesJson,
    translationsJson: translationsJson ?? this.translationsJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DictionaryEntry copyWithCompanion(DictionaryEntriesCompanion data) {
    return DictionaryEntry(
      id: data.id.present ? data.id.value : this.id,
      sanskritWord: data.sanskritWord.present
          ? data.sanskritWord.value
          : this.sanskritWord,
      transliteration: data.transliteration.present
          ? data.transliteration.value
          : this.transliteration,
      grammaticalCategory: data.grammaticalCategory.present
          ? data.grammaticalCategory.value
          : this.grammaticalCategory,
      rootAndBreakdown: data.rootAndBreakdown.present
          ? data.rootAndBreakdown.value
          : this.rootAndBreakdown,
      literalMeaning: data.literalMeaning.present
          ? data.literalMeaning.value
          : this.literalMeaning,
      vedanticMeaning: data.vedanticMeaning.present
          ? data.vedanticMeaning.value
          : this.vedanticMeaning,
      classicalAnalogy: data.classicalAnalogy.present
          ? data.classicalAnalogy.value
          : this.classicalAnalogy,
      category: data.category.present ? data.category.value : this.category,
      keyVersesJson: data.keyVersesJson.present
          ? data.keyVersesJson.value
          : this.keyVersesJson,
      translationsJson: data.translationsJson.present
          ? data.translationsJson.value
          : this.translationsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DictionaryEntry(')
          ..write('id: $id, ')
          ..write('sanskritWord: $sanskritWord, ')
          ..write('transliteration: $transliteration, ')
          ..write('grammaticalCategory: $grammaticalCategory, ')
          ..write('rootAndBreakdown: $rootAndBreakdown, ')
          ..write('literalMeaning: $literalMeaning, ')
          ..write('vedanticMeaning: $vedanticMeaning, ')
          ..write('classicalAnalogy: $classicalAnalogy, ')
          ..write('category: $category, ')
          ..write('keyVersesJson: $keyVersesJson, ')
          ..write('translationsJson: $translationsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sanskritWord,
    transliteration,
    grammaticalCategory,
    rootAndBreakdown,
    literalMeaning,
    vedanticMeaning,
    classicalAnalogy,
    category,
    keyVersesJson,
    translationsJson,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DictionaryEntry &&
          other.id == this.id &&
          other.sanskritWord == this.sanskritWord &&
          other.transliteration == this.transliteration &&
          other.grammaticalCategory == this.grammaticalCategory &&
          other.rootAndBreakdown == this.rootAndBreakdown &&
          other.literalMeaning == this.literalMeaning &&
          other.vedanticMeaning == this.vedanticMeaning &&
          other.classicalAnalogy == this.classicalAnalogy &&
          other.category == this.category &&
          other.keyVersesJson == this.keyVersesJson &&
          other.translationsJson == this.translationsJson &&
          other.updatedAt == this.updatedAt);
}

class DictionaryEntriesCompanion extends UpdateCompanion<DictionaryEntry> {
  final Value<String> id;
  final Value<String> sanskritWord;
  final Value<String> transliteration;
  final Value<String> grammaticalCategory;
  final Value<String> rootAndBreakdown;
  final Value<String> literalMeaning;
  final Value<String> vedanticMeaning;
  final Value<String> classicalAnalogy;
  final Value<String> category;
  final Value<String> keyVersesJson;
  final Value<String> translationsJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const DictionaryEntriesCompanion({
    this.id = const Value.absent(),
    this.sanskritWord = const Value.absent(),
    this.transliteration = const Value.absent(),
    this.grammaticalCategory = const Value.absent(),
    this.rootAndBreakdown = const Value.absent(),
    this.literalMeaning = const Value.absent(),
    this.vedanticMeaning = const Value.absent(),
    this.classicalAnalogy = const Value.absent(),
    this.category = const Value.absent(),
    this.keyVersesJson = const Value.absent(),
    this.translationsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DictionaryEntriesCompanion.insert({
    required String id,
    required String sanskritWord,
    required String transliteration,
    this.grammaticalCategory = const Value.absent(),
    this.rootAndBreakdown = const Value.absent(),
    this.literalMeaning = const Value.absent(),
    this.vedanticMeaning = const Value.absent(),
    this.classicalAnalogy = const Value.absent(),
    this.category = const Value.absent(),
    this.keyVersesJson = const Value.absent(),
    this.translationsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sanskritWord = Value(sanskritWord),
       transliteration = Value(transliteration);
  static Insertable<DictionaryEntry> custom({
    Expression<String>? id,
    Expression<String>? sanskritWord,
    Expression<String>? transliteration,
    Expression<String>? grammaticalCategory,
    Expression<String>? rootAndBreakdown,
    Expression<String>? literalMeaning,
    Expression<String>? vedanticMeaning,
    Expression<String>? classicalAnalogy,
    Expression<String>? category,
    Expression<String>? keyVersesJson,
    Expression<String>? translationsJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sanskritWord != null) 'sanskrit_word': sanskritWord,
      if (transliteration != null) 'transliteration': transliteration,
      if (grammaticalCategory != null)
        'grammatical_category': grammaticalCategory,
      if (rootAndBreakdown != null) 'root_and_breakdown': rootAndBreakdown,
      if (literalMeaning != null) 'literal_meaning': literalMeaning,
      if (vedanticMeaning != null) 'vedantic_meaning': vedanticMeaning,
      if (classicalAnalogy != null) 'classical_analogy': classicalAnalogy,
      if (category != null) 'category': category,
      if (keyVersesJson != null) 'key_verses_json': keyVersesJson,
      if (translationsJson != null) 'translations_json': translationsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DictionaryEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? sanskritWord,
    Value<String>? transliteration,
    Value<String>? grammaticalCategory,
    Value<String>? rootAndBreakdown,
    Value<String>? literalMeaning,
    Value<String>? vedanticMeaning,
    Value<String>? classicalAnalogy,
    Value<String>? category,
    Value<String>? keyVersesJson,
    Value<String>? translationsJson,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return DictionaryEntriesCompanion(
      id: id ?? this.id,
      sanskritWord: sanskritWord ?? this.sanskritWord,
      transliteration: transliteration ?? this.transliteration,
      grammaticalCategory: grammaticalCategory ?? this.grammaticalCategory,
      rootAndBreakdown: rootAndBreakdown ?? this.rootAndBreakdown,
      literalMeaning: literalMeaning ?? this.literalMeaning,
      vedanticMeaning: vedanticMeaning ?? this.vedanticMeaning,
      classicalAnalogy: classicalAnalogy ?? this.classicalAnalogy,
      category: category ?? this.category,
      keyVersesJson: keyVersesJson ?? this.keyVersesJson,
      translationsJson: translationsJson ?? this.translationsJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sanskritWord.present) {
      map['sanskrit_word'] = Variable<String>(sanskritWord.value);
    }
    if (transliteration.present) {
      map['transliteration'] = Variable<String>(transliteration.value);
    }
    if (grammaticalCategory.present) {
      map['grammatical_category'] = Variable<String>(grammaticalCategory.value);
    }
    if (rootAndBreakdown.present) {
      map['root_and_breakdown'] = Variable<String>(rootAndBreakdown.value);
    }
    if (literalMeaning.present) {
      map['literal_meaning'] = Variable<String>(literalMeaning.value);
    }
    if (vedanticMeaning.present) {
      map['vedantic_meaning'] = Variable<String>(vedanticMeaning.value);
    }
    if (classicalAnalogy.present) {
      map['classical_analogy'] = Variable<String>(classicalAnalogy.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (keyVersesJson.present) {
      map['key_verses_json'] = Variable<String>(keyVersesJson.value);
    }
    if (translationsJson.present) {
      map['translations_json'] = Variable<String>(translationsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DictionaryEntriesCompanion(')
          ..write('id: $id, ')
          ..write('sanskritWord: $sanskritWord, ')
          ..write('transliteration: $transliteration, ')
          ..write('grammaticalCategory: $grammaticalCategory, ')
          ..write('rootAndBreakdown: $rootAndBreakdown, ')
          ..write('literalMeaning: $literalMeaning, ')
          ..write('vedanticMeaning: $vedanticMeaning, ')
          ..write('classicalAnalogy: $classicalAnalogy, ')
          ..write('category: $category, ')
          ..write('keyVersesJson: $keyVersesJson, ')
          ..write('translationsJson: $translationsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConceptsTable extends Concepts with TableInfo<$ConceptsTable, Concept> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConceptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleSanskritMeta = const VerificationMeta(
    'titleSanskrit',
  );
  @override
  late final GeneratedColumn<String> titleSanskrit = GeneratedColumn<String>(
    'title_sanskrit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _transliterationMeta = const VerificationMeta(
    'transliteration',
  );
  @override
  late final GeneratedColumn<String> transliteration = GeneratedColumn<String>(
    'transliteration',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _definitionMeta = const VerificationMeta(
    'definition',
  );
  @override
  late final GeneratedColumn<String> definition = GeneratedColumn<String>(
    'definition',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _scripturalReferencesJsonMeta =
      const VerificationMeta('scripturalReferencesJson');
  @override
  late final GeneratedColumn<String> scripturalReferencesJson =
      GeneratedColumn<String>(
        'scriptural_references_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _translationsJsonMeta = const VerificationMeta(
    'translationsJson',
  );
  @override
  late final GeneratedColumn<String> translationsJson = GeneratedColumn<String>(
    'translations_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    titleSanskrit,
    transliteration,
    definition,
    category,
    scripturalReferencesJson,
    translationsJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'concepts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Concept> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('title_sanskrit')) {
      context.handle(
        _titleSanskritMeta,
        titleSanskrit.isAcceptableOrUnknown(
          data['title_sanskrit']!,
          _titleSanskritMeta,
        ),
      );
    }
    if (data.containsKey('transliteration')) {
      context.handle(
        _transliterationMeta,
        transliteration.isAcceptableOrUnknown(
          data['transliteration']!,
          _transliterationMeta,
        ),
      );
    }
    if (data.containsKey('definition')) {
      context.handle(
        _definitionMeta,
        definition.isAcceptableOrUnknown(data['definition']!, _definitionMeta),
      );
    } else if (isInserting) {
      context.missing(_definitionMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('scriptural_references_json')) {
      context.handle(
        _scripturalReferencesJsonMeta,
        scripturalReferencesJson.isAcceptableOrUnknown(
          data['scriptural_references_json']!,
          _scripturalReferencesJsonMeta,
        ),
      );
    }
    if (data.containsKey('translations_json')) {
      context.handle(
        _translationsJsonMeta,
        translationsJson.isAcceptableOrUnknown(
          data['translations_json']!,
          _translationsJsonMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Concept map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Concept(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      titleSanskrit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_sanskrit'],
      )!,
      transliteration: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transliteration'],
      )!,
      definition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}definition'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      scripturalReferencesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scriptural_references_json'],
      )!,
      translationsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translations_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ConceptsTable createAlias(String alias) {
    return $ConceptsTable(attachedDatabase, alias);
  }
}

class Concept extends DataClass implements Insertable<Concept> {
  final String id;
  final String title;
  final String titleSanskrit;
  final String transliteration;
  final String definition;
  final String category;
  final String scripturalReferencesJson;
  final String translationsJson;
  final DateTime updatedAt;
  const Concept({
    required this.id,
    required this.title,
    required this.titleSanskrit,
    required this.transliteration,
    required this.definition,
    required this.category,
    required this.scripturalReferencesJson,
    required this.translationsJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['title_sanskrit'] = Variable<String>(titleSanskrit);
    map['transliteration'] = Variable<String>(transliteration);
    map['definition'] = Variable<String>(definition);
    map['category'] = Variable<String>(category);
    map['scriptural_references_json'] = Variable<String>(
      scripturalReferencesJson,
    );
    map['translations_json'] = Variable<String>(translationsJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ConceptsCompanion toCompanion(bool nullToAbsent) {
    return ConceptsCompanion(
      id: Value(id),
      title: Value(title),
      titleSanskrit: Value(titleSanskrit),
      transliteration: Value(transliteration),
      definition: Value(definition),
      category: Value(category),
      scripturalReferencesJson: Value(scripturalReferencesJson),
      translationsJson: Value(translationsJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory Concept.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Concept(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      titleSanskrit: serializer.fromJson<String>(json['titleSanskrit']),
      transliteration: serializer.fromJson<String>(json['transliteration']),
      definition: serializer.fromJson<String>(json['definition']),
      category: serializer.fromJson<String>(json['category']),
      scripturalReferencesJson: serializer.fromJson<String>(
        json['scripturalReferencesJson'],
      ),
      translationsJson: serializer.fromJson<String>(json['translationsJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'titleSanskrit': serializer.toJson<String>(titleSanskrit),
      'transliteration': serializer.toJson<String>(transliteration),
      'definition': serializer.toJson<String>(definition),
      'category': serializer.toJson<String>(category),
      'scripturalReferencesJson': serializer.toJson<String>(
        scripturalReferencesJson,
      ),
      'translationsJson': serializer.toJson<String>(translationsJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Concept copyWith({
    String? id,
    String? title,
    String? titleSanskrit,
    String? transliteration,
    String? definition,
    String? category,
    String? scripturalReferencesJson,
    String? translationsJson,
    DateTime? updatedAt,
  }) => Concept(
    id: id ?? this.id,
    title: title ?? this.title,
    titleSanskrit: titleSanskrit ?? this.titleSanskrit,
    transliteration: transliteration ?? this.transliteration,
    definition: definition ?? this.definition,
    category: category ?? this.category,
    scripturalReferencesJson:
        scripturalReferencesJson ?? this.scripturalReferencesJson,
    translationsJson: translationsJson ?? this.translationsJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Concept copyWithCompanion(ConceptsCompanion data) {
    return Concept(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      titleSanskrit: data.titleSanskrit.present
          ? data.titleSanskrit.value
          : this.titleSanskrit,
      transliteration: data.transliteration.present
          ? data.transliteration.value
          : this.transliteration,
      definition: data.definition.present
          ? data.definition.value
          : this.definition,
      category: data.category.present ? data.category.value : this.category,
      scripturalReferencesJson: data.scripturalReferencesJson.present
          ? data.scripturalReferencesJson.value
          : this.scripturalReferencesJson,
      translationsJson: data.translationsJson.present
          ? data.translationsJson.value
          : this.translationsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Concept(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('titleSanskrit: $titleSanskrit, ')
          ..write('transliteration: $transliteration, ')
          ..write('definition: $definition, ')
          ..write('category: $category, ')
          ..write('scripturalReferencesJson: $scripturalReferencesJson, ')
          ..write('translationsJson: $translationsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    titleSanskrit,
    transliteration,
    definition,
    category,
    scripturalReferencesJson,
    translationsJson,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Concept &&
          other.id == this.id &&
          other.title == this.title &&
          other.titleSanskrit == this.titleSanskrit &&
          other.transliteration == this.transliteration &&
          other.definition == this.definition &&
          other.category == this.category &&
          other.scripturalReferencesJson == this.scripturalReferencesJson &&
          other.translationsJson == this.translationsJson &&
          other.updatedAt == this.updatedAt);
}

class ConceptsCompanion extends UpdateCompanion<Concept> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> titleSanskrit;
  final Value<String> transliteration;
  final Value<String> definition;
  final Value<String> category;
  final Value<String> scripturalReferencesJson;
  final Value<String> translationsJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ConceptsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.titleSanskrit = const Value.absent(),
    this.transliteration = const Value.absent(),
    this.definition = const Value.absent(),
    this.category = const Value.absent(),
    this.scripturalReferencesJson = const Value.absent(),
    this.translationsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConceptsCompanion.insert({
    required String id,
    required String title,
    this.titleSanskrit = const Value.absent(),
    this.transliteration = const Value.absent(),
    required String definition,
    this.category = const Value.absent(),
    this.scripturalReferencesJson = const Value.absent(),
    this.translationsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       definition = Value(definition);
  static Insertable<Concept> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? titleSanskrit,
    Expression<String>? transliteration,
    Expression<String>? definition,
    Expression<String>? category,
    Expression<String>? scripturalReferencesJson,
    Expression<String>? translationsJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (titleSanskrit != null) 'title_sanskrit': titleSanskrit,
      if (transliteration != null) 'transliteration': transliteration,
      if (definition != null) 'definition': definition,
      if (category != null) 'category': category,
      if (scripturalReferencesJson != null)
        'scriptural_references_json': scripturalReferencesJson,
      if (translationsJson != null) 'translations_json': translationsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConceptsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? titleSanskrit,
    Value<String>? transliteration,
    Value<String>? definition,
    Value<String>? category,
    Value<String>? scripturalReferencesJson,
    Value<String>? translationsJson,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ConceptsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      titleSanskrit: titleSanskrit ?? this.titleSanskrit,
      transliteration: transliteration ?? this.transliteration,
      definition: definition ?? this.definition,
      category: category ?? this.category,
      scripturalReferencesJson:
          scripturalReferencesJson ?? this.scripturalReferencesJson,
      translationsJson: translationsJson ?? this.translationsJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (titleSanskrit.present) {
      map['title_sanskrit'] = Variable<String>(titleSanskrit.value);
    }
    if (transliteration.present) {
      map['transliteration'] = Variable<String>(transliteration.value);
    }
    if (definition.present) {
      map['definition'] = Variable<String>(definition.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (scripturalReferencesJson.present) {
      map['scriptural_references_json'] = Variable<String>(
        scripturalReferencesJson.value,
      );
    }
    if (translationsJson.present) {
      map['translations_json'] = Variable<String>(translationsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConceptsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('titleSanskrit: $titleSanskrit, ')
          ..write('transliteration: $transliteration, ')
          ..write('definition: $definition, ')
          ..write('category: $category, ')
          ..write('scripturalReferencesJson: $scripturalReferencesJson, ')
          ..write('translationsJson: $translationsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FaqsTable extends Faqs with TableInfo<$FaqsTable, Faq> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FaqsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _questionMeta = const VerificationMeta(
    'question',
  );
  @override
  late final GeneratedColumn<String> question = GeneratedColumn<String>(
    'question',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answerMeta = const VerificationMeta('answer');
  @override
  late final GeneratedColumn<String> answer = GeneratedColumn<String>(
    'answer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _scriptureReferencesJsonMeta =
      const VerificationMeta('scriptureReferencesJson');
  @override
  late final GeneratedColumn<String> scriptureReferencesJson =
      GeneratedColumn<String>(
        'scripture_references_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _translationsJsonMeta = const VerificationMeta(
    'translationsJson',
  );
  @override
  late final GeneratedColumn<String> translationsJson = GeneratedColumn<String>(
    'translations_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    question,
    answer,
    category,
    scriptureReferencesJson,
    translationsJson,
    sortOrder,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'faqs';
  @override
  VerificationContext validateIntegrity(
    Insertable<Faq> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('question')) {
      context.handle(
        _questionMeta,
        question.isAcceptableOrUnknown(data['question']!, _questionMeta),
      );
    } else if (isInserting) {
      context.missing(_questionMeta);
    }
    if (data.containsKey('answer')) {
      context.handle(
        _answerMeta,
        answer.isAcceptableOrUnknown(data['answer']!, _answerMeta),
      );
    } else if (isInserting) {
      context.missing(_answerMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('scripture_references_json')) {
      context.handle(
        _scriptureReferencesJsonMeta,
        scriptureReferencesJson.isAcceptableOrUnknown(
          data['scripture_references_json']!,
          _scriptureReferencesJsonMeta,
        ),
      );
    }
    if (data.containsKey('translations_json')) {
      context.handle(
        _translationsJsonMeta,
        translationsJson.isAcceptableOrUnknown(
          data['translations_json']!,
          _translationsJsonMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Faq map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Faq(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      question: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question'],
      )!,
      answer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      scriptureReferencesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scripture_references_json'],
      )!,
      translationsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translations_json'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $FaqsTable createAlias(String alias) {
    return $FaqsTable(attachedDatabase, alias);
  }
}

class Faq extends DataClass implements Insertable<Faq> {
  final String id;
  final String question;
  final String answer;
  final String category;
  final String scriptureReferencesJson;
  final String translationsJson;
  final int sortOrder;
  final DateTime updatedAt;
  const Faq({
    required this.id,
    required this.question,
    required this.answer,
    required this.category,
    required this.scriptureReferencesJson,
    required this.translationsJson,
    required this.sortOrder,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['question'] = Variable<String>(question);
    map['answer'] = Variable<String>(answer);
    map['category'] = Variable<String>(category);
    map['scripture_references_json'] = Variable<String>(
      scriptureReferencesJson,
    );
    map['translations_json'] = Variable<String>(translationsJson);
    map['sort_order'] = Variable<int>(sortOrder);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FaqsCompanion toCompanion(bool nullToAbsent) {
    return FaqsCompanion(
      id: Value(id),
      question: Value(question),
      answer: Value(answer),
      category: Value(category),
      scriptureReferencesJson: Value(scriptureReferencesJson),
      translationsJson: Value(translationsJson),
      sortOrder: Value(sortOrder),
      updatedAt: Value(updatedAt),
    );
  }

  factory Faq.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Faq(
      id: serializer.fromJson<String>(json['id']),
      question: serializer.fromJson<String>(json['question']),
      answer: serializer.fromJson<String>(json['answer']),
      category: serializer.fromJson<String>(json['category']),
      scriptureReferencesJson: serializer.fromJson<String>(
        json['scriptureReferencesJson'],
      ),
      translationsJson: serializer.fromJson<String>(json['translationsJson']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'question': serializer.toJson<String>(question),
      'answer': serializer.toJson<String>(answer),
      'category': serializer.toJson<String>(category),
      'scriptureReferencesJson': serializer.toJson<String>(
        scriptureReferencesJson,
      ),
      'translationsJson': serializer.toJson<String>(translationsJson),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Faq copyWith({
    String? id,
    String? question,
    String? answer,
    String? category,
    String? scriptureReferencesJson,
    String? translationsJson,
    int? sortOrder,
    DateTime? updatedAt,
  }) => Faq(
    id: id ?? this.id,
    question: question ?? this.question,
    answer: answer ?? this.answer,
    category: category ?? this.category,
    scriptureReferencesJson:
        scriptureReferencesJson ?? this.scriptureReferencesJson,
    translationsJson: translationsJson ?? this.translationsJson,
    sortOrder: sortOrder ?? this.sortOrder,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Faq copyWithCompanion(FaqsCompanion data) {
    return Faq(
      id: data.id.present ? data.id.value : this.id,
      question: data.question.present ? data.question.value : this.question,
      answer: data.answer.present ? data.answer.value : this.answer,
      category: data.category.present ? data.category.value : this.category,
      scriptureReferencesJson: data.scriptureReferencesJson.present
          ? data.scriptureReferencesJson.value
          : this.scriptureReferencesJson,
      translationsJson: data.translationsJson.present
          ? data.translationsJson.value
          : this.translationsJson,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Faq(')
          ..write('id: $id, ')
          ..write('question: $question, ')
          ..write('answer: $answer, ')
          ..write('category: $category, ')
          ..write('scriptureReferencesJson: $scriptureReferencesJson, ')
          ..write('translationsJson: $translationsJson, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    question,
    answer,
    category,
    scriptureReferencesJson,
    translationsJson,
    sortOrder,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Faq &&
          other.id == this.id &&
          other.question == this.question &&
          other.answer == this.answer &&
          other.category == this.category &&
          other.scriptureReferencesJson == this.scriptureReferencesJson &&
          other.translationsJson == this.translationsJson &&
          other.sortOrder == this.sortOrder &&
          other.updatedAt == this.updatedAt);
}

class FaqsCompanion extends UpdateCompanion<Faq> {
  final Value<String> id;
  final Value<String> question;
  final Value<String> answer;
  final Value<String> category;
  final Value<String> scriptureReferencesJson;
  final Value<String> translationsJson;
  final Value<int> sortOrder;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FaqsCompanion({
    this.id = const Value.absent(),
    this.question = const Value.absent(),
    this.answer = const Value.absent(),
    this.category = const Value.absent(),
    this.scriptureReferencesJson = const Value.absent(),
    this.translationsJson = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FaqsCompanion.insert({
    required String id,
    required String question,
    required String answer,
    this.category = const Value.absent(),
    this.scriptureReferencesJson = const Value.absent(),
    this.translationsJson = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       question = Value(question),
       answer = Value(answer);
  static Insertable<Faq> custom({
    Expression<String>? id,
    Expression<String>? question,
    Expression<String>? answer,
    Expression<String>? category,
    Expression<String>? scriptureReferencesJson,
    Expression<String>? translationsJson,
    Expression<int>? sortOrder,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (question != null) 'question': question,
      if (answer != null) 'answer': answer,
      if (category != null) 'category': category,
      if (scriptureReferencesJson != null)
        'scripture_references_json': scriptureReferencesJson,
      if (translationsJson != null) 'translations_json': translationsJson,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FaqsCompanion copyWith({
    Value<String>? id,
    Value<String>? question,
    Value<String>? answer,
    Value<String>? category,
    Value<String>? scriptureReferencesJson,
    Value<String>? translationsJson,
    Value<int>? sortOrder,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return FaqsCompanion(
      id: id ?? this.id,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      category: category ?? this.category,
      scriptureReferencesJson:
          scriptureReferencesJson ?? this.scriptureReferencesJson,
      translationsJson: translationsJson ?? this.translationsJson,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (question.present) {
      map['question'] = Variable<String>(question.value);
    }
    if (answer.present) {
      map['answer'] = Variable<String>(answer.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (scriptureReferencesJson.present) {
      map['scripture_references_json'] = Variable<String>(
        scriptureReferencesJson.value,
      );
    }
    if (translationsJson.present) {
      map['translations_json'] = Variable<String>(translationsJson.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FaqsCompanion(')
          ..write('id: $id, ')
          ..write('question: $question, ')
          ..write('answer: $answer, ')
          ..write('category: $category, ')
          ..write('scriptureReferencesJson: $scriptureReferencesJson, ')
          ..write('translationsJson: $translationsJson, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserBookmarksTable extends UserBookmarks
    with TableInfo<$UserBookmarksTable, UserBookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserBookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _verseIdMeta = const VerificationMeta(
    'verseId',
  );
  @override
  late final GeneratedColumn<String> verseId = GeneratedColumn<String>(
    'verse_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES verses (id)',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _tagsJsonMeta = const VerificationMeta(
    'tagsJson',
  );
  @override
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
    'tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [verseId, createdAt, tagsJson, note];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserBookmark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('verse_id')) {
      context.handle(
        _verseIdMeta,
        verseId.isAcceptableOrUnknown(data['verse_id']!, _verseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_verseIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('tags_json')) {
      context.handle(
        _tagsJsonMeta,
        tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {verseId};
  @override
  UserBookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserBookmark(
      verseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verse_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      tagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_json'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $UserBookmarksTable createAlias(String alias) {
    return $UserBookmarksTable(attachedDatabase, alias);
  }
}

class UserBookmark extends DataClass implements Insertable<UserBookmark> {
  final String verseId;
  final DateTime createdAt;
  final String tagsJson;
  final String? note;
  const UserBookmark({
    required this.verseId,
    required this.createdAt,
    required this.tagsJson,
    this.note,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['verse_id'] = Variable<String>(verseId);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['tags_json'] = Variable<String>(tagsJson);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  UserBookmarksCompanion toCompanion(bool nullToAbsent) {
    return UserBookmarksCompanion(
      verseId: Value(verseId),
      createdAt: Value(createdAt),
      tagsJson: Value(tagsJson),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory UserBookmark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserBookmark(
      verseId: serializer.fromJson<String>(json['verseId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      tagsJson: serializer.fromJson<String>(json['tagsJson']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'verseId': serializer.toJson<String>(verseId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'tagsJson': serializer.toJson<String>(tagsJson),
      'note': serializer.toJson<String?>(note),
    };
  }

  UserBookmark copyWith({
    String? verseId,
    DateTime? createdAt,
    String? tagsJson,
    Value<String?> note = const Value.absent(),
  }) => UserBookmark(
    verseId: verseId ?? this.verseId,
    createdAt: createdAt ?? this.createdAt,
    tagsJson: tagsJson ?? this.tagsJson,
    note: note.present ? note.value : this.note,
  );
  UserBookmark copyWithCompanion(UserBookmarksCompanion data) {
    return UserBookmark(
      verseId: data.verseId.present ? data.verseId.value : this.verseId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserBookmark(')
          ..write('verseId: $verseId, ')
          ..write('createdAt: $createdAt, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(verseId, createdAt, tagsJson, note);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserBookmark &&
          other.verseId == this.verseId &&
          other.createdAt == this.createdAt &&
          other.tagsJson == this.tagsJson &&
          other.note == this.note);
}

class UserBookmarksCompanion extends UpdateCompanion<UserBookmark> {
  final Value<String> verseId;
  final Value<DateTime> createdAt;
  final Value<String> tagsJson;
  final Value<String?> note;
  final Value<int> rowid;
  const UserBookmarksCompanion({
    this.verseId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserBookmarksCompanion.insert({
    required String verseId,
    this.createdAt = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : verseId = Value(verseId);
  static Insertable<UserBookmark> custom({
    Expression<String>? verseId,
    Expression<DateTime>? createdAt,
    Expression<String>? tagsJson,
    Expression<String>? note,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (verseId != null) 'verse_id': verseId,
      if (createdAt != null) 'created_at': createdAt,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (note != null) 'note': note,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserBookmarksCompanion copyWith({
    Value<String>? verseId,
    Value<DateTime>? createdAt,
    Value<String>? tagsJson,
    Value<String?>? note,
    Value<int>? rowid,
  }) {
    return UserBookmarksCompanion(
      verseId: verseId ?? this.verseId,
      createdAt: createdAt ?? this.createdAt,
      tagsJson: tagsJson ?? this.tagsJson,
      note: note ?? this.note,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (verseId.present) {
      map['verse_id'] = Variable<String>(verseId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserBookmarksCompanion(')
          ..write('verseId: $verseId, ')
          ..write('createdAt: $createdAt, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('note: $note, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserReadingPositionsTable extends UserReadingPositions
    with TableInfo<$UserReadingPositionsTable, UserReadingPosition> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserReadingPositionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _scriptureIdMeta = const VerificationMeta(
    'scriptureId',
  );
  @override
  late final GeneratedColumn<String> scriptureId = GeneratedColumn<String>(
    'scripture_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES scriptures (id)',
    ),
  );
  static const VerificationMeta _verseIdMeta = const VerificationMeta(
    'verseId',
  );
  @override
  late final GeneratedColumn<String> verseId = GeneratedColumn<String>(
    'verse_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES verses (id)',
    ),
  );
  static const VerificationMeta _chapterNumberMeta = const VerificationMeta(
    'chapterNumber',
  );
  @override
  late final GeneratedColumn<int> chapterNumber = GeneratedColumn<int>(
    'chapter_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _scrollOffsetMeta = const VerificationMeta(
    'scrollOffset',
  );
  @override
  late final GeneratedColumn<double> scrollOffset = GeneratedColumn<double>(
    'scroll_offset',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    scriptureId,
    verseId,
    chapterNumber,
    scrollOffset,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_reading_positions';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserReadingPosition> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('scripture_id')) {
      context.handle(
        _scriptureIdMeta,
        scriptureId.isAcceptableOrUnknown(
          data['scripture_id']!,
          _scriptureIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scriptureIdMeta);
    }
    if (data.containsKey('verse_id')) {
      context.handle(
        _verseIdMeta,
        verseId.isAcceptableOrUnknown(data['verse_id']!, _verseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_verseIdMeta);
    }
    if (data.containsKey('chapter_number')) {
      context.handle(
        _chapterNumberMeta,
        chapterNumber.isAcceptableOrUnknown(
          data['chapter_number']!,
          _chapterNumberMeta,
        ),
      );
    }
    if (data.containsKey('scroll_offset')) {
      context.handle(
        _scrollOffsetMeta,
        scrollOffset.isAcceptableOrUnknown(
          data['scroll_offset']!,
          _scrollOffsetMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {scriptureId};
  @override
  UserReadingPosition map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserReadingPosition(
      scriptureId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scripture_id'],
      )!,
      verseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verse_id'],
      )!,
      chapterNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}chapter_number'],
      )!,
      scrollOffset: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}scroll_offset'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $UserReadingPositionsTable createAlias(String alias) {
    return $UserReadingPositionsTable(attachedDatabase, alias);
  }
}

class UserReadingPosition extends DataClass
    implements Insertable<UserReadingPosition> {
  final String scriptureId;
  final String verseId;
  final int chapterNumber;
  final double scrollOffset;
  final DateTime updatedAt;
  const UserReadingPosition({
    required this.scriptureId,
    required this.verseId,
    required this.chapterNumber,
    required this.scrollOffset,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['scripture_id'] = Variable<String>(scriptureId);
    map['verse_id'] = Variable<String>(verseId);
    map['chapter_number'] = Variable<int>(chapterNumber);
    map['scroll_offset'] = Variable<double>(scrollOffset);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  UserReadingPositionsCompanion toCompanion(bool nullToAbsent) {
    return UserReadingPositionsCompanion(
      scriptureId: Value(scriptureId),
      verseId: Value(verseId),
      chapterNumber: Value(chapterNumber),
      scrollOffset: Value(scrollOffset),
      updatedAt: Value(updatedAt),
    );
  }

  factory UserReadingPosition.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserReadingPosition(
      scriptureId: serializer.fromJson<String>(json['scriptureId']),
      verseId: serializer.fromJson<String>(json['verseId']),
      chapterNumber: serializer.fromJson<int>(json['chapterNumber']),
      scrollOffset: serializer.fromJson<double>(json['scrollOffset']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'scriptureId': serializer.toJson<String>(scriptureId),
      'verseId': serializer.toJson<String>(verseId),
      'chapterNumber': serializer.toJson<int>(chapterNumber),
      'scrollOffset': serializer.toJson<double>(scrollOffset),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  UserReadingPosition copyWith({
    String? scriptureId,
    String? verseId,
    int? chapterNumber,
    double? scrollOffset,
    DateTime? updatedAt,
  }) => UserReadingPosition(
    scriptureId: scriptureId ?? this.scriptureId,
    verseId: verseId ?? this.verseId,
    chapterNumber: chapterNumber ?? this.chapterNumber,
    scrollOffset: scrollOffset ?? this.scrollOffset,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  UserReadingPosition copyWithCompanion(UserReadingPositionsCompanion data) {
    return UserReadingPosition(
      scriptureId: data.scriptureId.present
          ? data.scriptureId.value
          : this.scriptureId,
      verseId: data.verseId.present ? data.verseId.value : this.verseId,
      chapterNumber: data.chapterNumber.present
          ? data.chapterNumber.value
          : this.chapterNumber,
      scrollOffset: data.scrollOffset.present
          ? data.scrollOffset.value
          : this.scrollOffset,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserReadingPosition(')
          ..write('scriptureId: $scriptureId, ')
          ..write('verseId: $verseId, ')
          ..write('chapterNumber: $chapterNumber, ')
          ..write('scrollOffset: $scrollOffset, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(scriptureId, verseId, chapterNumber, scrollOffset, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserReadingPosition &&
          other.scriptureId == this.scriptureId &&
          other.verseId == this.verseId &&
          other.chapterNumber == this.chapterNumber &&
          other.scrollOffset == this.scrollOffset &&
          other.updatedAt == this.updatedAt);
}

class UserReadingPositionsCompanion
    extends UpdateCompanion<UserReadingPosition> {
  final Value<String> scriptureId;
  final Value<String> verseId;
  final Value<int> chapterNumber;
  final Value<double> scrollOffset;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const UserReadingPositionsCompanion({
    this.scriptureId = const Value.absent(),
    this.verseId = const Value.absent(),
    this.chapterNumber = const Value.absent(),
    this.scrollOffset = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserReadingPositionsCompanion.insert({
    required String scriptureId,
    required String verseId,
    this.chapterNumber = const Value.absent(),
    this.scrollOffset = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : scriptureId = Value(scriptureId),
       verseId = Value(verseId);
  static Insertable<UserReadingPosition> custom({
    Expression<String>? scriptureId,
    Expression<String>? verseId,
    Expression<int>? chapterNumber,
    Expression<double>? scrollOffset,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (scriptureId != null) 'scripture_id': scriptureId,
      if (verseId != null) 'verse_id': verseId,
      if (chapterNumber != null) 'chapter_number': chapterNumber,
      if (scrollOffset != null) 'scroll_offset': scrollOffset,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserReadingPositionsCompanion copyWith({
    Value<String>? scriptureId,
    Value<String>? verseId,
    Value<int>? chapterNumber,
    Value<double>? scrollOffset,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return UserReadingPositionsCompanion(
      scriptureId: scriptureId ?? this.scriptureId,
      verseId: verseId ?? this.verseId,
      chapterNumber: chapterNumber ?? this.chapterNumber,
      scrollOffset: scrollOffset ?? this.scrollOffset,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (scriptureId.present) {
      map['scripture_id'] = Variable<String>(scriptureId.value);
    }
    if (verseId.present) {
      map['verse_id'] = Variable<String>(verseId.value);
    }
    if (chapterNumber.present) {
      map['chapter_number'] = Variable<int>(chapterNumber.value);
    }
    if (scrollOffset.present) {
      map['scroll_offset'] = Variable<double>(scrollOffset.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserReadingPositionsCompanion(')
          ..write('scriptureId: $scriptureId, ')
          ..write('verseId: $verseId, ')
          ..write('chapterNumber: $chapterNumber, ')
          ..write('scrollOffset: $scrollOffset, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserReflectionsTable extends UserReflections
    with TableInfo<$UserReflectionsTable, UserReflection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserReflectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verseIdMeta = const VerificationMeta(
    'verseId',
  );
  @override
  late final GeneratedColumn<String> verseId = GeneratedColumn<String>(
    'verse_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES verses (id)',
    ),
  );
  static const VerificationMeta _noteTextMeta = const VerificationMeta(
    'noteText',
  );
  @override
  late final GeneratedColumn<String> noteText = GeneratedColumn<String>(
    'note_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    verseId,
    noteText,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_reflections';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserReflection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('verse_id')) {
      context.handle(
        _verseIdMeta,
        verseId.isAcceptableOrUnknown(data['verse_id']!, _verseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_verseIdMeta);
    }
    if (data.containsKey('note_text')) {
      context.handle(
        _noteTextMeta,
        noteText.isAcceptableOrUnknown(data['note_text']!, _noteTextMeta),
      );
    } else if (isInserting) {
      context.missing(_noteTextMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserReflection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserReflection(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      verseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verse_id'],
      )!,
      noteText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note_text'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $UserReflectionsTable createAlias(String alias) {
    return $UserReflectionsTable(attachedDatabase, alias);
  }
}

class UserReflection extends DataClass implements Insertable<UserReflection> {
  final String id;
  final String verseId;
  final String noteText;
  final DateTime createdAt;
  final DateTime updatedAt;
  const UserReflection({
    required this.id,
    required this.verseId,
    required this.noteText,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['verse_id'] = Variable<String>(verseId);
    map['note_text'] = Variable<String>(noteText);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  UserReflectionsCompanion toCompanion(bool nullToAbsent) {
    return UserReflectionsCompanion(
      id: Value(id),
      verseId: Value(verseId),
      noteText: Value(noteText),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory UserReflection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserReflection(
      id: serializer.fromJson<String>(json['id']),
      verseId: serializer.fromJson<String>(json['verseId']),
      noteText: serializer.fromJson<String>(json['noteText']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'verseId': serializer.toJson<String>(verseId),
      'noteText': serializer.toJson<String>(noteText),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  UserReflection copyWith({
    String? id,
    String? verseId,
    String? noteText,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => UserReflection(
    id: id ?? this.id,
    verseId: verseId ?? this.verseId,
    noteText: noteText ?? this.noteText,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  UserReflection copyWithCompanion(UserReflectionsCompanion data) {
    return UserReflection(
      id: data.id.present ? data.id.value : this.id,
      verseId: data.verseId.present ? data.verseId.value : this.verseId,
      noteText: data.noteText.present ? data.noteText.value : this.noteText,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserReflection(')
          ..write('id: $id, ')
          ..write('verseId: $verseId, ')
          ..write('noteText: $noteText, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, verseId, noteText, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserReflection &&
          other.id == this.id &&
          other.verseId == this.verseId &&
          other.noteText == this.noteText &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class UserReflectionsCompanion extends UpdateCompanion<UserReflection> {
  final Value<String> id;
  final Value<String> verseId;
  final Value<String> noteText;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const UserReflectionsCompanion({
    this.id = const Value.absent(),
    this.verseId = const Value.absent(),
    this.noteText = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserReflectionsCompanion.insert({
    required String id,
    required String verseId,
    required String noteText,
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       verseId = Value(verseId),
       noteText = Value(noteText);
  static Insertable<UserReflection> custom({
    Expression<String>? id,
    Expression<String>? verseId,
    Expression<String>? noteText,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (verseId != null) 'verse_id': verseId,
      if (noteText != null) 'note_text': noteText,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserReflectionsCompanion copyWith({
    Value<String>? id,
    Value<String>? verseId,
    Value<String>? noteText,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return UserReflectionsCompanion(
      id: id ?? this.id,
      verseId: verseId ?? this.verseId,
      noteText: noteText ?? this.noteText,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (verseId.present) {
      map['verse_id'] = Variable<String>(verseId.value);
    }
    if (noteText.present) {
      map['note_text'] = Variable<String>(noteText.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserReflectionsCompanion(')
          ..write('id: $id, ')
          ..write('verseId: $verseId, ')
          ..write('noteText: $noteText, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ContentSyncMetadataTable extends ContentSyncMetadata
    with TableInfo<$ContentSyncMetadataTable, ContentSyncMetadataData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ContentSyncMetadataTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyNameMeta = const VerificationMeta(
    'keyName',
  );
  @override
  late final GeneratedColumn<String> keyName = GeneratedColumn<String>(
    'key_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentVersionMeta = const VerificationMeta(
    'contentVersion',
  );
  @override
  late final GeneratedColumn<String> contentVersion = GeneratedColumn<String>(
    'content_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checksumMeta = const VerificationMeta(
    'checksum',
  );
  @override
  late final GeneratedColumn<String> checksum = GeneratedColumn<String>(
    'checksum',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
    'last_synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    keyName,
    contentVersion,
    checksum,
    lastSyncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'content_sync_metadata';
  @override
  VerificationContext validateIntegrity(
    Insertable<ContentSyncMetadataData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key_name')) {
      context.handle(
        _keyNameMeta,
        keyName.isAcceptableOrUnknown(data['key_name']!, _keyNameMeta),
      );
    } else if (isInserting) {
      context.missing(_keyNameMeta);
    }
    if (data.containsKey('content_version')) {
      context.handle(
        _contentVersionMeta,
        contentVersion.isAcceptableOrUnknown(
          data['content_version']!,
          _contentVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentVersionMeta);
    }
    if (data.containsKey('checksum')) {
      context.handle(
        _checksumMeta,
        checksum.isAcceptableOrUnknown(data['checksum']!, _checksumMeta),
      );
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['last_synced_at']!,
          _lastSyncedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {keyName};
  @override
  ContentSyncMetadataData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ContentSyncMetadataData(
      keyName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key_name'],
      )!,
      contentVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_version'],
      )!,
      checksum: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checksum'],
      ),
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_synced_at'],
      )!,
    );
  }

  @override
  $ContentSyncMetadataTable createAlias(String alias) {
    return $ContentSyncMetadataTable(attachedDatabase, alias);
  }
}

class ContentSyncMetadataData extends DataClass
    implements Insertable<ContentSyncMetadataData> {
  final String keyName;
  final String contentVersion;
  final String? checksum;
  final DateTime lastSyncedAt;
  const ContentSyncMetadataData({
    required this.keyName,
    required this.contentVersion,
    this.checksum,
    required this.lastSyncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key_name'] = Variable<String>(keyName);
    map['content_version'] = Variable<String>(contentVersion);
    if (!nullToAbsent || checksum != null) {
      map['checksum'] = Variable<String>(checksum);
    }
    map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    return map;
  }

  ContentSyncMetadataCompanion toCompanion(bool nullToAbsent) {
    return ContentSyncMetadataCompanion(
      keyName: Value(keyName),
      contentVersion: Value(contentVersion),
      checksum: checksum == null && nullToAbsent
          ? const Value.absent()
          : Value(checksum),
      lastSyncedAt: Value(lastSyncedAt),
    );
  }

  factory ContentSyncMetadataData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ContentSyncMetadataData(
      keyName: serializer.fromJson<String>(json['keyName']),
      contentVersion: serializer.fromJson<String>(json['contentVersion']),
      checksum: serializer.fromJson<String?>(json['checksum']),
      lastSyncedAt: serializer.fromJson<DateTime>(json['lastSyncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'keyName': serializer.toJson<String>(keyName),
      'contentVersion': serializer.toJson<String>(contentVersion),
      'checksum': serializer.toJson<String?>(checksum),
      'lastSyncedAt': serializer.toJson<DateTime>(lastSyncedAt),
    };
  }

  ContentSyncMetadataData copyWith({
    String? keyName,
    String? contentVersion,
    Value<String?> checksum = const Value.absent(),
    DateTime? lastSyncedAt,
  }) => ContentSyncMetadataData(
    keyName: keyName ?? this.keyName,
    contentVersion: contentVersion ?? this.contentVersion,
    checksum: checksum.present ? checksum.value : this.checksum,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
  );
  ContentSyncMetadataData copyWithCompanion(ContentSyncMetadataCompanion data) {
    return ContentSyncMetadataData(
      keyName: data.keyName.present ? data.keyName.value : this.keyName,
      contentVersion: data.contentVersion.present
          ? data.contentVersion.value
          : this.contentVersion,
      checksum: data.checksum.present ? data.checksum.value : this.checksum,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ContentSyncMetadataData(')
          ..write('keyName: $keyName, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('checksum: $checksum, ')
          ..write('lastSyncedAt: $lastSyncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(keyName, contentVersion, checksum, lastSyncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ContentSyncMetadataData &&
          other.keyName == this.keyName &&
          other.contentVersion == this.contentVersion &&
          other.checksum == this.checksum &&
          other.lastSyncedAt == this.lastSyncedAt);
}

class ContentSyncMetadataCompanion
    extends UpdateCompanion<ContentSyncMetadataData> {
  final Value<String> keyName;
  final Value<String> contentVersion;
  final Value<String?> checksum;
  final Value<DateTime> lastSyncedAt;
  final Value<int> rowid;
  const ContentSyncMetadataCompanion({
    this.keyName = const Value.absent(),
    this.contentVersion = const Value.absent(),
    this.checksum = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ContentSyncMetadataCompanion.insert({
    required String keyName,
    required String contentVersion,
    this.checksum = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : keyName = Value(keyName),
       contentVersion = Value(contentVersion);
  static Insertable<ContentSyncMetadataData> custom({
    Expression<String>? keyName,
    Expression<String>? contentVersion,
    Expression<String>? checksum,
    Expression<DateTime>? lastSyncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (keyName != null) 'key_name': keyName,
      if (contentVersion != null) 'content_version': contentVersion,
      if (checksum != null) 'checksum': checksum,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ContentSyncMetadataCompanion copyWith({
    Value<String>? keyName,
    Value<String>? contentVersion,
    Value<String?>? checksum,
    Value<DateTime>? lastSyncedAt,
    Value<int>? rowid,
  }) {
    return ContentSyncMetadataCompanion(
      keyName: keyName ?? this.keyName,
      contentVersion: contentVersion ?? this.contentVersion,
      checksum: checksum ?? this.checksum,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (keyName.present) {
      map['key_name'] = Variable<String>(keyName.value);
    }
    if (contentVersion.present) {
      map['content_version'] = Variable<String>(contentVersion.value);
    }
    if (checksum.present) {
      map['checksum'] = Variable<String>(checksum.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ContentSyncMetadataCompanion(')
          ..write('keyName: $keyName, ')
          ..write('contentVersion: $contentVersion, ')
          ..write('checksum: $checksum, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ScripturesTable scriptures = $ScripturesTable(this);
  late final $ChaptersTable chapters = $ChaptersTable(this);
  late final $VersesTable verses = $VersesTable(this);
  late final $DictionaryEntriesTable dictionaryEntries =
      $DictionaryEntriesTable(this);
  late final $ConceptsTable concepts = $ConceptsTable(this);
  late final $FaqsTable faqs = $FaqsTable(this);
  late final $UserBookmarksTable userBookmarks = $UserBookmarksTable(this);
  late final $UserReadingPositionsTable userReadingPositions =
      $UserReadingPositionsTable(this);
  late final $UserReflectionsTable userReflections = $UserReflectionsTable(
    this,
  );
  late final $ContentSyncMetadataTable contentSyncMetadata =
      $ContentSyncMetadataTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    scriptures,
    chapters,
    verses,
    dictionaryEntries,
    concepts,
    faqs,
    userBookmarks,
    userReadingPositions,
    userReflections,
    contentSyncMetadata,
  ];
}

typedef $$ScripturesTableCreateCompanionBuilder = ScripturesCompanion Function({
  required String id,
  required String titleSanskrit,
  required String titleEnglish,
  required String category,
  Value<String> vedaOrigin,
  Value<String> summary,
  Value<String> centralTheme,
  Value<String> badgeSymbol,
  Value<String> authorOrRishi,
  Value<int> totalVerses,
  Value<int> totalChapters,
  Value<int> sortOrder,
  Value<String?> coverAssetPath,
  Value<String?> thumbnailUrl,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$ScripturesTableUpdateCompanionBuilder = ScripturesCompanion Function({
  Value<String> id,
  Value<String> titleSanskrit,
  Value<String> titleEnglish,
  Value<String> category,
  Value<String> vedaOrigin,
  Value<String> summary,
  Value<String> centralTheme,
  Value<String> badgeSymbol,
  Value<String> authorOrRishi,
  Value<int> totalVerses,
  Value<int> totalChapters,
  Value<int> sortOrder,
  Value<String?> coverAssetPath,
  Value<String?> thumbnailUrl,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$ScripturesTableReferences
    extends BaseReferences<_$AppDatabase, $ScripturesTable, Scripture> {
  $$ScripturesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ChaptersTable, List<Chapter>> _chaptersRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.chapters,
    aliasName: 'scriptures__id__chapters__scripture_id',
  );

  $$ChaptersTableProcessedTableManager get chaptersRefs {
    final manager = $$ChaptersTableTableManager(
      $_db,
      $_db.chapters,
    ).filter((f) => f.scriptureId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_chaptersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$VersesTable, List<Verse>> _versesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.verses,
    aliasName: 'scriptures__id__verses__scripture_id',
  );

  $$VersesTableProcessedTableManager get versesRefs {
    final manager = $$VersesTableTableManager(
      $_db,
      $_db.verses,
    ).filter((f) => f.scriptureId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_versesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $UserReadingPositionsTable,
    List<UserReadingPosition>
  >
  _userReadingPositionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.userReadingPositions,
        aliasName: 'scriptures__id__user_reading_positions__scripture_id',
      );

  $$UserReadingPositionsTableProcessedTableManager
  get userReadingPositionsRefs {
    final manager = $$UserReadingPositionsTableTableManager(
      $_db,
      $_db.userReadingPositions,
    ).filter((f) => f.scriptureId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _userReadingPositionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ScripturesTableFilterComposer
    extends Composer<_$AppDatabase, $ScripturesTable> {
  $$ScripturesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleSanskrit => $composableBuilder(
    column: $table.titleSanskrit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleEnglish => $composableBuilder(
    column: $table.titleEnglish,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vedaOrigin => $composableBuilder(
    column: $table.vedaOrigin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get centralTheme => $composableBuilder(
    column: $table.centralTheme,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get badgeSymbol => $composableBuilder(
    column: $table.badgeSymbol,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authorOrRishi => $composableBuilder(
    column: $table.authorOrRishi,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalVerses => $composableBuilder(
    column: $table.totalVerses,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalChapters => $composableBuilder(
    column: $table.totalChapters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverAssetPath => $composableBuilder(
    column: $table.coverAssetPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thumbnailUrl => $composableBuilder(
    column: $table.thumbnailUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> chaptersRefs(
    Expression<bool> Function($$ChaptersTableFilterComposer f) f,
  ) {
    final $$ChaptersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chapters,
      getReferencedColumn: (t) => t.scriptureId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChaptersTableFilterComposer(
            $db: $db,
            $table: $db.chapters,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> versesRefs(
    Expression<bool> Function($$VersesTableFilterComposer f) f,
  ) {
    final $$VersesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.verses,
      getReferencedColumn: (t) => t.scriptureId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VersesTableFilterComposer(
            $db: $db,
            $table: $db.verses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> userReadingPositionsRefs(
    Expression<bool> Function($$UserReadingPositionsTableFilterComposer f) f,
  ) {
    final $$UserReadingPositionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userReadingPositions,
      getReferencedColumn: (t) => t.scriptureId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserReadingPositionsTableFilterComposer(
            $db: $db,
            $table: $db.userReadingPositions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ScripturesTableOrderingComposer
    extends Composer<_$AppDatabase, $ScripturesTable> {
  $$ScripturesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleSanskrit => $composableBuilder(
    column: $table.titleSanskrit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleEnglish => $composableBuilder(
    column: $table.titleEnglish,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vedaOrigin => $composableBuilder(
    column: $table.vedaOrigin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get centralTheme => $composableBuilder(
    column: $table.centralTheme,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get badgeSymbol => $composableBuilder(
    column: $table.badgeSymbol,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authorOrRishi => $composableBuilder(
    column: $table.authorOrRishi,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalVerses => $composableBuilder(
    column: $table.totalVerses,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalChapters => $composableBuilder(
    column: $table.totalChapters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverAssetPath => $composableBuilder(
    column: $table.coverAssetPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thumbnailUrl => $composableBuilder(
    column: $table.thumbnailUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ScripturesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ScripturesTable> {
  $$ScripturesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get titleSanskrit => $composableBuilder(
    column: $table.titleSanskrit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get titleEnglish => $composableBuilder(
    column: $table.titleEnglish,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get vedaOrigin => $composableBuilder(
    column: $table.vedaOrigin,
    builder: (column) => column,
  );

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<String> get centralTheme => $composableBuilder(
    column: $table.centralTheme,
    builder: (column) => column,
  );

  GeneratedColumn<String> get badgeSymbol => $composableBuilder(
    column: $table.badgeSymbol,
    builder: (column) => column,
  );

  GeneratedColumn<String> get authorOrRishi => $composableBuilder(
    column: $table.authorOrRishi,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalVerses => $composableBuilder(
    column: $table.totalVerses,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalChapters => $composableBuilder(
    column: $table.totalChapters,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get coverAssetPath => $composableBuilder(
    column: $table.coverAssetPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get thumbnailUrl => $composableBuilder(
    column: $table.thumbnailUrl,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> chaptersRefs<T extends Object>(
    Expression<T> Function($$ChaptersTableAnnotationComposer a) f,
  ) {
    final $$ChaptersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.chapters,
      getReferencedColumn: (t) => t.scriptureId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ChaptersTableAnnotationComposer(
            $db: $db,
            $table: $db.chapters,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> versesRefs<T extends Object>(
    Expression<T> Function($$VersesTableAnnotationComposer a) f,
  ) {
    final $$VersesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.verses,
      getReferencedColumn: (t) => t.scriptureId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VersesTableAnnotationComposer(
            $db: $db,
            $table: $db.verses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> userReadingPositionsRefs<T extends Object>(
    Expression<T> Function($$UserReadingPositionsTableAnnotationComposer a) f,
  ) {
    final $$UserReadingPositionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.userReadingPositions,
          getReferencedColumn: (t) => t.scriptureId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$UserReadingPositionsTableAnnotationComposer(
                $db: $db,
                $table: $db.userReadingPositions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ScripturesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScripturesTable,
          Scripture,
          $$ScripturesTableFilterComposer,
          $$ScripturesTableOrderingComposer,
          $$ScripturesTableAnnotationComposer,
          $$ScripturesTableCreateCompanionBuilder,
          $$ScripturesTableUpdateCompanionBuilder,
          (Scripture, $$ScripturesTableReferences),
          Scripture,
          PrefetchHooks Function({
            bool chaptersRefs,
            bool versesRefs,
            bool userReadingPositionsRefs,
          })
        > {
  $$ScripturesTableTableManager(_$AppDatabase db, $ScripturesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScripturesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScripturesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ScripturesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> titleSanskrit = const Value.absent(),
                Value<String> titleEnglish = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> vedaOrigin = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<String> centralTheme = const Value.absent(),
                Value<String> badgeSymbol = const Value.absent(),
                Value<String> authorOrRishi = const Value.absent(),
                Value<int> totalVerses = const Value.absent(),
                Value<int> totalChapters = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> coverAssetPath = const Value.absent(),
                Value<String?> thumbnailUrl = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScripturesCompanion(
                id: id,
                titleSanskrit: titleSanskrit,
                titleEnglish: titleEnglish,
                category: category,
                vedaOrigin: vedaOrigin,
                summary: summary,
                centralTheme: centralTheme,
                badgeSymbol: badgeSymbol,
                authorOrRishi: authorOrRishi,
                totalVerses: totalVerses,
                totalChapters: totalChapters,
                sortOrder: sortOrder,
                coverAssetPath: coverAssetPath,
                thumbnailUrl: thumbnailUrl,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String titleSanskrit,
                required String titleEnglish,
                required String category,
                Value<String> vedaOrigin = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<String> centralTheme = const Value.absent(),
                Value<String> badgeSymbol = const Value.absent(),
                Value<String> authorOrRishi = const Value.absent(),
                Value<int> totalVerses = const Value.absent(),
                Value<int> totalChapters = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> coverAssetPath = const Value.absent(),
                Value<String?> thumbnailUrl = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ScripturesCompanion.insert(
                id: id,
                titleSanskrit: titleSanskrit,
                titleEnglish: titleEnglish,
                category: category,
                vedaOrigin: vedaOrigin,
                summary: summary,
                centralTheme: centralTheme,
                badgeSymbol: badgeSymbol,
                authorOrRishi: authorOrRishi,
                totalVerses: totalVerses,
                totalChapters: totalChapters,
                sortOrder: sortOrder,
                coverAssetPath: coverAssetPath,
                thumbnailUrl: thumbnailUrl,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScripturesTable, Scripture>(table),
                  $$ScripturesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                chaptersRefs = false,
                versesRefs = false,
                userReadingPositionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (chaptersRefs) db.chapters,
                    if (versesRefs) db.verses,
                    if (userReadingPositionsRefs) db.userReadingPositions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (chaptersRefs)
                        await $_getPrefetchedDataByColumns<
                          Scripture,
                          $ScripturesTable,
                          Chapter,
                          $ChaptersTable
                        >(
                          currentTable: table,
                          referencedTable: $$ScripturesTableReferences
                              ._chaptersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ScripturesTableReferences(
                                db,
                                table,
                                p0,
                              ).chaptersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'scripture_id',
                          typedResults: items,
                        ),
                      if (versesRefs)
                        await $_getPrefetchedDataByColumns<
                          Scripture,
                          $ScripturesTable,
                          Verse,
                          $VersesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ScripturesTableReferences
                              ._versesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ScripturesTableReferences(
                                db,
                                table,
                                p0,
                              ).versesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'scripture_id',
                          typedResults: items,
                        ),
                      if (userReadingPositionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Scripture,
                          $ScripturesTable,
                          UserReadingPosition,
                          $UserReadingPositionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ScripturesTableReferences
                              ._userReadingPositionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ScripturesTableReferences(
                                db,
                                table,
                                p0,
                              ).userReadingPositionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'scripture_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ScripturesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScripturesTable,
      Scripture,
      $$ScripturesTableFilterComposer,
      $$ScripturesTableOrderingComposer,
      $$ScripturesTableAnnotationComposer,
      $$ScripturesTableCreateCompanionBuilder,
      $$ScripturesTableUpdateCompanionBuilder,
      (Scripture, $$ScripturesTableReferences),
      Scripture,
      PrefetchHooks Function({
        bool chaptersRefs,
        bool versesRefs,
        bool userReadingPositionsRefs,
      })
    >;
typedef $$ChaptersTableCreateCompanionBuilder = ChaptersCompanion Function({
  required String id,
  required String scriptureId,
  required int chapterNumber,
  required String titleSanskrit,
  required String titleEnglish,
  Value<String> summary,
  Value<int> verseCount,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$ChaptersTableUpdateCompanionBuilder = ChaptersCompanion Function({
  Value<String> id,
  Value<String> scriptureId,
  Value<int> chapterNumber,
  Value<String> titleSanskrit,
  Value<String> titleEnglish,
  Value<String> summary,
  Value<int> verseCount,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$ChaptersTableReferences
    extends BaseReferences<_$AppDatabase, $ChaptersTable, Chapter> {
  $$ChaptersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ScripturesTable _scriptureIdTable(_$AppDatabase db) =>
      db.scriptures.createAlias('chapters__scripture_id__scriptures__id');

  $$ScripturesTableProcessedTableManager get scriptureId {
    final $_column = $_itemColumn<String>('scripture_id')!;

    final manager = $$ScripturesTableTableManager(
      $_db,
      $_db.scriptures,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_scriptureIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ChaptersTableFilterComposer
    extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chapterNumber => $composableBuilder(
    column: $table.chapterNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleSanskrit => $composableBuilder(
    column: $table.titleSanskrit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleEnglish => $composableBuilder(
    column: $table.titleEnglish,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get verseCount => $composableBuilder(
    column: $table.verseCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ScripturesTableFilterComposer get scriptureId {
    final $$ScripturesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scriptureId,
      referencedTable: $db.scriptures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScripturesTableFilterComposer(
            $db: $db,
            $table: $db.scriptures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChaptersTableOrderingComposer
    extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chapterNumber => $composableBuilder(
    column: $table.chapterNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleSanskrit => $composableBuilder(
    column: $table.titleSanskrit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleEnglish => $composableBuilder(
    column: $table.titleEnglish,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get verseCount => $composableBuilder(
    column: $table.verseCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ScripturesTableOrderingComposer get scriptureId {
    final $$ScripturesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scriptureId,
      referencedTable: $db.scriptures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScripturesTableOrderingComposer(
            $db: $db,
            $table: $db.scriptures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChaptersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ChaptersTable> {
  $$ChaptersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get chapterNumber => $composableBuilder(
    column: $table.chapterNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get titleSanskrit => $composableBuilder(
    column: $table.titleSanskrit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get titleEnglish => $composableBuilder(
    column: $table.titleEnglish,
    builder: (column) => column,
  );

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<int> get verseCount => $composableBuilder(
    column: $table.verseCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ScripturesTableAnnotationComposer get scriptureId {
    final $$ScripturesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scriptureId,
      referencedTable: $db.scriptures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScripturesTableAnnotationComposer(
            $db: $db,
            $table: $db.scriptures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChaptersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChaptersTable,
          Chapter,
          $$ChaptersTableFilterComposer,
          $$ChaptersTableOrderingComposer,
          $$ChaptersTableAnnotationComposer,
          $$ChaptersTableCreateCompanionBuilder,
          $$ChaptersTableUpdateCompanionBuilder,
          (Chapter, $$ChaptersTableReferences),
          Chapter,
          PrefetchHooks Function({bool scriptureId})
        > {
  $$ChaptersTableTableManager(_$AppDatabase db, $ChaptersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChaptersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChaptersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChaptersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> scriptureId = const Value.absent(),
                Value<int> chapterNumber = const Value.absent(),
                Value<String> titleSanskrit = const Value.absent(),
                Value<String> titleEnglish = const Value.absent(),
                Value<String> summary = const Value.absent(),
                Value<int> verseCount = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChaptersCompanion(
                id: id,
                scriptureId: scriptureId,
                chapterNumber: chapterNumber,
                titleSanskrit: titleSanskrit,
                titleEnglish: titleEnglish,
                summary: summary,
                verseCount: verseCount,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String scriptureId,
                required int chapterNumber,
                required String titleSanskrit,
                required String titleEnglish,
                Value<String> summary = const Value.absent(),
                Value<int> verseCount = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChaptersCompanion.insert(
                id: id,
                scriptureId: scriptureId,
                chapterNumber: chapterNumber,
                titleSanskrit: titleSanskrit,
                titleEnglish: titleEnglish,
                summary: summary,
                verseCount: verseCount,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChaptersTable, Chapter>(table),
                  $$ChaptersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({scriptureId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (scriptureId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.scriptureId,
                        referencedTable: $$ChaptersTableReferences
                            ._scriptureIdTable(db),
                        referencedColumn: $$ChaptersTableReferences
                            ._scriptureIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ChaptersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChaptersTable,
      Chapter,
      $$ChaptersTableFilterComposer,
      $$ChaptersTableOrderingComposer,
      $$ChaptersTableAnnotationComposer,
      $$ChaptersTableCreateCompanionBuilder,
      $$ChaptersTableUpdateCompanionBuilder,
      (Chapter, $$ChaptersTableReferences),
      Chapter,
      PrefetchHooks Function({bool scriptureId})
    >;
typedef $$VersesTableCreateCompanionBuilder = VersesCompanion Function({
  required String id,
  required String scriptureId,
  Value<int> chapterNumber,
  required int verseNumber,
  Value<String> chapterTitle,
  Value<String> reference,
  required String sanskritVerse,
  Value<String> transliteration,
  Value<String> anvaya,
  Value<String> wordBreakdownJson,
  Value<String> asItIsMeaning,
  Value<String> vedanticExplanation,
  Value<String> keyConceptsJson,
  Value<bool> isMahavakya,
  Value<String?> mahavakyaText,
  Value<String> contemplationQuestion,
  Value<String?> audioAssetUrl,
  Value<String> translationsJson,
  Value<int> sortOrder,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$VersesTableUpdateCompanionBuilder = VersesCompanion Function({
  Value<String> id,
  Value<String> scriptureId,
  Value<int> chapterNumber,
  Value<int> verseNumber,
  Value<String> chapterTitle,
  Value<String> reference,
  Value<String> sanskritVerse,
  Value<String> transliteration,
  Value<String> anvaya,
  Value<String> wordBreakdownJson,
  Value<String> asItIsMeaning,
  Value<String> vedanticExplanation,
  Value<String> keyConceptsJson,
  Value<bool> isMahavakya,
  Value<String?> mahavakyaText,
  Value<String> contemplationQuestion,
  Value<String?> audioAssetUrl,
  Value<String> translationsJson,
  Value<int> sortOrder,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$VersesTableReferences
    extends BaseReferences<_$AppDatabase, $VersesTable, Verse> {
  $$VersesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ScripturesTable _scriptureIdTable(_$AppDatabase db) =>
      db.scriptures.createAlias('verses__scripture_id__scriptures__id');

  $$ScripturesTableProcessedTableManager get scriptureId {
    final $_column = $_itemColumn<String>('scripture_id')!;

    final manager = $$ScripturesTableTableManager(
      $_db,
      $_db.scriptures,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_scriptureIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$UserBookmarksTable, List<UserBookmark>>
  _userBookmarksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.userBookmarks,
    aliasName: 'verses__id__user_bookmarks__verse_id',
  );

  $$UserBookmarksTableProcessedTableManager get userBookmarksRefs {
    final manager = $$UserBookmarksTableTableManager(
      $_db,
      $_db.userBookmarks,
    ).filter((f) => f.verseId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_userBookmarksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $UserReadingPositionsTable,
    List<UserReadingPosition>
  >
  _userReadingPositionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.userReadingPositions,
        aliasName: 'verses__id__user_reading_positions__verse_id',
      );

  $$UserReadingPositionsTableProcessedTableManager
  get userReadingPositionsRefs {
    final manager = $$UserReadingPositionsTableTableManager(
      $_db,
      $_db.userReadingPositions,
    ).filter((f) => f.verseId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _userReadingPositionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$UserReflectionsTable, List<UserReflection>>
  _userReflectionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.userReflections,
    aliasName: 'verses__id__user_reflections__verse_id',
  );

  $$UserReflectionsTableProcessedTableManager get userReflectionsRefs {
    final manager = $$UserReflectionsTableTableManager(
      $_db,
      $_db.userReflections,
    ).filter((f) => f.verseId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _userReflectionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$VersesTableFilterComposer
    extends Composer<_$AppDatabase, $VersesTable> {
  $$VersesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get chapterNumber => $composableBuilder(
    column: $table.chapterNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get verseNumber => $composableBuilder(
    column: $table.verseNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sanskritVerse => $composableBuilder(
    column: $table.sanskritVerse,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anvaya => $composableBuilder(
    column: $table.anvaya,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get wordBreakdownJson => $composableBuilder(
    column: $table.wordBreakdownJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get asItIsMeaning => $composableBuilder(
    column: $table.asItIsMeaning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vedanticExplanation => $composableBuilder(
    column: $table.vedanticExplanation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyConceptsJson => $composableBuilder(
    column: $table.keyConceptsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isMahavakya => $composableBuilder(
    column: $table.isMahavakya,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mahavakyaText => $composableBuilder(
    column: $table.mahavakyaText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contemplationQuestion => $composableBuilder(
    column: $table.contemplationQuestion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audioAssetUrl => $composableBuilder(
    column: $table.audioAssetUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ScripturesTableFilterComposer get scriptureId {
    final $$ScripturesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scriptureId,
      referencedTable: $db.scriptures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScripturesTableFilterComposer(
            $db: $db,
            $table: $db.scriptures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> userBookmarksRefs(
    Expression<bool> Function($$UserBookmarksTableFilterComposer f) f,
  ) {
    final $$UserBookmarksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userBookmarks,
      getReferencedColumn: (t) => t.verseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserBookmarksTableFilterComposer(
            $db: $db,
            $table: $db.userBookmarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> userReadingPositionsRefs(
    Expression<bool> Function($$UserReadingPositionsTableFilterComposer f) f,
  ) {
    final $$UserReadingPositionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userReadingPositions,
      getReferencedColumn: (t) => t.verseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserReadingPositionsTableFilterComposer(
            $db: $db,
            $table: $db.userReadingPositions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> userReflectionsRefs(
    Expression<bool> Function($$UserReflectionsTableFilterComposer f) f,
  ) {
    final $$UserReflectionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userReflections,
      getReferencedColumn: (t) => t.verseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserReflectionsTableFilterComposer(
            $db: $db,
            $table: $db.userReflections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$VersesTableOrderingComposer
    extends Composer<_$AppDatabase, $VersesTable> {
  $$VersesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get chapterNumber => $composableBuilder(
    column: $table.chapterNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get verseNumber => $composableBuilder(
    column: $table.verseNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reference => $composableBuilder(
    column: $table.reference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sanskritVerse => $composableBuilder(
    column: $table.sanskritVerse,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anvaya => $composableBuilder(
    column: $table.anvaya,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wordBreakdownJson => $composableBuilder(
    column: $table.wordBreakdownJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get asItIsMeaning => $composableBuilder(
    column: $table.asItIsMeaning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vedanticExplanation => $composableBuilder(
    column: $table.vedanticExplanation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyConceptsJson => $composableBuilder(
    column: $table.keyConceptsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isMahavakya => $composableBuilder(
    column: $table.isMahavakya,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mahavakyaText => $composableBuilder(
    column: $table.mahavakyaText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contemplationQuestion => $composableBuilder(
    column: $table.contemplationQuestion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audioAssetUrl => $composableBuilder(
    column: $table.audioAssetUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ScripturesTableOrderingComposer get scriptureId {
    final $$ScripturesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scriptureId,
      referencedTable: $db.scriptures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScripturesTableOrderingComposer(
            $db: $db,
            $table: $db.scriptures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$VersesTableAnnotationComposer
    extends Composer<_$AppDatabase, $VersesTable> {
  $$VersesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get chapterNumber => $composableBuilder(
    column: $table.chapterNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get verseNumber => $composableBuilder(
    column: $table.verseNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reference =>
      $composableBuilder(column: $table.reference, builder: (column) => column);

  GeneratedColumn<String> get sanskritVerse => $composableBuilder(
    column: $table.sanskritVerse,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => column,
  );

  GeneratedColumn<String> get anvaya =>
      $composableBuilder(column: $table.anvaya, builder: (column) => column);

  GeneratedColumn<String> get wordBreakdownJson => $composableBuilder(
    column: $table.wordBreakdownJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get asItIsMeaning => $composableBuilder(
    column: $table.asItIsMeaning,
    builder: (column) => column,
  );

  GeneratedColumn<String> get vedanticExplanation => $composableBuilder(
    column: $table.vedanticExplanation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get keyConceptsJson => $composableBuilder(
    column: $table.keyConceptsJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isMahavakya => $composableBuilder(
    column: $table.isMahavakya,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mahavakyaText => $composableBuilder(
    column: $table.mahavakyaText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contemplationQuestion => $composableBuilder(
    column: $table.contemplationQuestion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get audioAssetUrl => $composableBuilder(
    column: $table.audioAssetUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ScripturesTableAnnotationComposer get scriptureId {
    final $$ScripturesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scriptureId,
      referencedTable: $db.scriptures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScripturesTableAnnotationComposer(
            $db: $db,
            $table: $db.scriptures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> userBookmarksRefs<T extends Object>(
    Expression<T> Function($$UserBookmarksTableAnnotationComposer a) f,
  ) {
    final $$UserBookmarksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userBookmarks,
      getReferencedColumn: (t) => t.verseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserBookmarksTableAnnotationComposer(
            $db: $db,
            $table: $db.userBookmarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> userReadingPositionsRefs<T extends Object>(
    Expression<T> Function($$UserReadingPositionsTableAnnotationComposer a) f,
  ) {
    final $$UserReadingPositionsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.userReadingPositions,
          getReferencedColumn: (t) => t.verseId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$UserReadingPositionsTableAnnotationComposer(
                $db: $db,
                $table: $db.userReadingPositions,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> userReflectionsRefs<T extends Object>(
    Expression<T> Function($$UserReflectionsTableAnnotationComposer a) f,
  ) {
    final $$UserReflectionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.userReflections,
      getReferencedColumn: (t) => t.verseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UserReflectionsTableAnnotationComposer(
            $db: $db,
            $table: $db.userReflections,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$VersesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VersesTable,
          Verse,
          $$VersesTableFilterComposer,
          $$VersesTableOrderingComposer,
          $$VersesTableAnnotationComposer,
          $$VersesTableCreateCompanionBuilder,
          $$VersesTableUpdateCompanionBuilder,
          (Verse, $$VersesTableReferences),
          Verse,
          PrefetchHooks Function({
            bool scriptureId,
            bool userBookmarksRefs,
            bool userReadingPositionsRefs,
            bool userReflectionsRefs,
          })
        > {
  $$VersesTableTableManager(_$AppDatabase db, $VersesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VersesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VersesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VersesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> scriptureId = const Value.absent(),
                Value<int> chapterNumber = const Value.absent(),
                Value<int> verseNumber = const Value.absent(),
                Value<String> chapterTitle = const Value.absent(),
                Value<String> reference = const Value.absent(),
                Value<String> sanskritVerse = const Value.absent(),
                Value<String> transliteration = const Value.absent(),
                Value<String> anvaya = const Value.absent(),
                Value<String> wordBreakdownJson = const Value.absent(),
                Value<String> asItIsMeaning = const Value.absent(),
                Value<String> vedanticExplanation = const Value.absent(),
                Value<String> keyConceptsJson = const Value.absent(),
                Value<bool> isMahavakya = const Value.absent(),
                Value<String?> mahavakyaText = const Value.absent(),
                Value<String> contemplationQuestion = const Value.absent(),
                Value<String?> audioAssetUrl = const Value.absent(),
                Value<String> translationsJson = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VersesCompanion(
                id: id,
                scriptureId: scriptureId,
                chapterNumber: chapterNumber,
                verseNumber: verseNumber,
                chapterTitle: chapterTitle,
                reference: reference,
                sanskritVerse: sanskritVerse,
                transliteration: transliteration,
                anvaya: anvaya,
                wordBreakdownJson: wordBreakdownJson,
                asItIsMeaning: asItIsMeaning,
                vedanticExplanation: vedanticExplanation,
                keyConceptsJson: keyConceptsJson,
                isMahavakya: isMahavakya,
                mahavakyaText: mahavakyaText,
                contemplationQuestion: contemplationQuestion,
                audioAssetUrl: audioAssetUrl,
                translationsJson: translationsJson,
                sortOrder: sortOrder,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String scriptureId,
                Value<int> chapterNumber = const Value.absent(),
                required int verseNumber,
                Value<String> chapterTitle = const Value.absent(),
                Value<String> reference = const Value.absent(),
                required String sanskritVerse,
                Value<String> transliteration = const Value.absent(),
                Value<String> anvaya = const Value.absent(),
                Value<String> wordBreakdownJson = const Value.absent(),
                Value<String> asItIsMeaning = const Value.absent(),
                Value<String> vedanticExplanation = const Value.absent(),
                Value<String> keyConceptsJson = const Value.absent(),
                Value<bool> isMahavakya = const Value.absent(),
                Value<String?> mahavakyaText = const Value.absent(),
                Value<String> contemplationQuestion = const Value.absent(),
                Value<String?> audioAssetUrl = const Value.absent(),
                Value<String> translationsJson = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VersesCompanion.insert(
                id: id,
                scriptureId: scriptureId,
                chapterNumber: chapterNumber,
                verseNumber: verseNumber,
                chapterTitle: chapterTitle,
                reference: reference,
                sanskritVerse: sanskritVerse,
                transliteration: transliteration,
                anvaya: anvaya,
                wordBreakdownJson: wordBreakdownJson,
                asItIsMeaning: asItIsMeaning,
                vedanticExplanation: vedanticExplanation,
                keyConceptsJson: keyConceptsJson,
                isMahavakya: isMahavakya,
                mahavakyaText: mahavakyaText,
                contemplationQuestion: contemplationQuestion,
                audioAssetUrl: audioAssetUrl,
                translationsJson: translationsJson,
                sortOrder: sortOrder,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VersesTable, Verse>(table),
                  $$VersesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                scriptureId = false,
                userBookmarksRefs = false,
                userReadingPositionsRefs = false,
                userReflectionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (userBookmarksRefs) db.userBookmarks,
                    if (userReadingPositionsRefs) db.userReadingPositions,
                    if (userReflectionsRefs) db.userReflections,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (scriptureId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.scriptureId,
                            referencedTable: $$VersesTableReferences
                                ._scriptureIdTable(db),
                            referencedColumn: $$VersesTableReferences
                                ._scriptureIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (userBookmarksRefs)
                        await $_getPrefetchedDataByColumns<
                          Verse,
                          $VersesTable,
                          UserBookmark,
                          $UserBookmarksTable
                        >(
                          currentTable: table,
                          referencedTable: $$VersesTableReferences
                              ._userBookmarksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$VersesTableReferences(
                                db,
                                table,
                                p0,
                              ).userBookmarksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'verse_id',
                          typedResults: items,
                        ),
                      if (userReadingPositionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Verse,
                          $VersesTable,
                          UserReadingPosition,
                          $UserReadingPositionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$VersesTableReferences
                              ._userReadingPositionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$VersesTableReferences(
                                db,
                                table,
                                p0,
                              ).userReadingPositionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'verse_id',
                          typedResults: items,
                        ),
                      if (userReflectionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Verse,
                          $VersesTable,
                          UserReflection,
                          $UserReflectionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$VersesTableReferences
                              ._userReflectionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$VersesTableReferences(
                                db,
                                table,
                                p0,
                              ).userReflectionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'verse_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$VersesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VersesTable,
      Verse,
      $$VersesTableFilterComposer,
      $$VersesTableOrderingComposer,
      $$VersesTableAnnotationComposer,
      $$VersesTableCreateCompanionBuilder,
      $$VersesTableUpdateCompanionBuilder,
      (Verse, $$VersesTableReferences),
      Verse,
      PrefetchHooks Function({
        bool scriptureId,
        bool userBookmarksRefs,
        bool userReadingPositionsRefs,
        bool userReflectionsRefs,
      })
    >;
typedef $$DictionaryEntriesTableCreateCompanionBuilder =
    DictionaryEntriesCompanion Function({
      required String id,
      required String sanskritWord,
      required String transliteration,
      Value<String> grammaticalCategory,
      Value<String> rootAndBreakdown,
      Value<String> literalMeaning,
      Value<String> vedanticMeaning,
      Value<String> classicalAnalogy,
      Value<String> category,
      Value<String> keyVersesJson,
      Value<String> translationsJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$DictionaryEntriesTableUpdateCompanionBuilder =
    DictionaryEntriesCompanion Function({
      Value<String> id,
      Value<String> sanskritWord,
      Value<String> transliteration,
      Value<String> grammaticalCategory,
      Value<String> rootAndBreakdown,
      Value<String> literalMeaning,
      Value<String> vedanticMeaning,
      Value<String> classicalAnalogy,
      Value<String> category,
      Value<String> keyVersesJson,
      Value<String> translationsJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$DictionaryEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $DictionaryEntriesTable> {
  $$DictionaryEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sanskritWord => $composableBuilder(
    column: $table.sanskritWord,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get grammaticalCategory => $composableBuilder(
    column: $table.grammaticalCategory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rootAndBreakdown => $composableBuilder(
    column: $table.rootAndBreakdown,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get literalMeaning => $composableBuilder(
    column: $table.literalMeaning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get vedanticMeaning => $composableBuilder(
    column: $table.vedanticMeaning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get classicalAnalogy => $composableBuilder(
    column: $table.classicalAnalogy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyVersesJson => $composableBuilder(
    column: $table.keyVersesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DictionaryEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $DictionaryEntriesTable> {
  $$DictionaryEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sanskritWord => $composableBuilder(
    column: $table.sanskritWord,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get grammaticalCategory => $composableBuilder(
    column: $table.grammaticalCategory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rootAndBreakdown => $composableBuilder(
    column: $table.rootAndBreakdown,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get literalMeaning => $composableBuilder(
    column: $table.literalMeaning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vedanticMeaning => $composableBuilder(
    column: $table.vedanticMeaning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get classicalAnalogy => $composableBuilder(
    column: $table.classicalAnalogy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyVersesJson => $composableBuilder(
    column: $table.keyVersesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DictionaryEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DictionaryEntriesTable> {
  $$DictionaryEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sanskritWord => $composableBuilder(
    column: $table.sanskritWord,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => column,
  );

  GeneratedColumn<String> get grammaticalCategory => $composableBuilder(
    column: $table.grammaticalCategory,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rootAndBreakdown => $composableBuilder(
    column: $table.rootAndBreakdown,
    builder: (column) => column,
  );

  GeneratedColumn<String> get literalMeaning => $composableBuilder(
    column: $table.literalMeaning,
    builder: (column) => column,
  );

  GeneratedColumn<String> get vedanticMeaning => $composableBuilder(
    column: $table.vedanticMeaning,
    builder: (column) => column,
  );

  GeneratedColumn<String> get classicalAnalogy => $composableBuilder(
    column: $table.classicalAnalogy,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get keyVersesJson => $composableBuilder(
    column: $table.keyVersesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DictionaryEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DictionaryEntriesTable,
          DictionaryEntry,
          $$DictionaryEntriesTableFilterComposer,
          $$DictionaryEntriesTableOrderingComposer,
          $$DictionaryEntriesTableAnnotationComposer,
          $$DictionaryEntriesTableCreateCompanionBuilder,
          $$DictionaryEntriesTableUpdateCompanionBuilder,
          (
            DictionaryEntry,
            BaseReferences<
              _$AppDatabase,
              $DictionaryEntriesTable,
              DictionaryEntry
            >,
          ),
          DictionaryEntry,
          PrefetchHooks Function()
        > {
  $$DictionaryEntriesTableTableManager(
    _$AppDatabase db,
    $DictionaryEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DictionaryEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DictionaryEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DictionaryEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sanskritWord = const Value.absent(),
                Value<String> transliteration = const Value.absent(),
                Value<String> grammaticalCategory = const Value.absent(),
                Value<String> rootAndBreakdown = const Value.absent(),
                Value<String> literalMeaning = const Value.absent(),
                Value<String> vedanticMeaning = const Value.absent(),
                Value<String> classicalAnalogy = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> keyVersesJson = const Value.absent(),
                Value<String> translationsJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DictionaryEntriesCompanion(
                id: id,
                sanskritWord: sanskritWord,
                transliteration: transliteration,
                grammaticalCategory: grammaticalCategory,
                rootAndBreakdown: rootAndBreakdown,
                literalMeaning: literalMeaning,
                vedanticMeaning: vedanticMeaning,
                classicalAnalogy: classicalAnalogy,
                category: category,
                keyVersesJson: keyVersesJson,
                translationsJson: translationsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sanskritWord,
                required String transliteration,
                Value<String> grammaticalCategory = const Value.absent(),
                Value<String> rootAndBreakdown = const Value.absent(),
                Value<String> literalMeaning = const Value.absent(),
                Value<String> vedanticMeaning = const Value.absent(),
                Value<String> classicalAnalogy = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> keyVersesJson = const Value.absent(),
                Value<String> translationsJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DictionaryEntriesCompanion.insert(
                id: id,
                sanskritWord: sanskritWord,
                transliteration: transliteration,
                grammaticalCategory: grammaticalCategory,
                rootAndBreakdown: rootAndBreakdown,
                literalMeaning: literalMeaning,
                vedanticMeaning: vedanticMeaning,
                classicalAnalogy: classicalAnalogy,
                category: category,
                keyVersesJson: keyVersesJson,
                translationsJson: translationsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DictionaryEntriesTable, DictionaryEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DictionaryEntriesTable,
                    DictionaryEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DictionaryEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DictionaryEntriesTable,
      DictionaryEntry,
      $$DictionaryEntriesTableFilterComposer,
      $$DictionaryEntriesTableOrderingComposer,
      $$DictionaryEntriesTableAnnotationComposer,
      $$DictionaryEntriesTableCreateCompanionBuilder,
      $$DictionaryEntriesTableUpdateCompanionBuilder,
      (
        DictionaryEntry,
        BaseReferences<_$AppDatabase, $DictionaryEntriesTable, DictionaryEntry>,
      ),
      DictionaryEntry,
      PrefetchHooks Function()
    >;
typedef $$ConceptsTableCreateCompanionBuilder = ConceptsCompanion Function({
  required String id,
  required String title,
  Value<String> titleSanskrit,
  Value<String> transliteration,
  required String definition,
  Value<String> category,
  Value<String> scripturalReferencesJson,
  Value<String> translationsJson,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$ConceptsTableUpdateCompanionBuilder = ConceptsCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<String> titleSanskrit,
  Value<String> transliteration,
  Value<String> definition,
  Value<String> category,
  Value<String> scripturalReferencesJson,
  Value<String> translationsJson,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$ConceptsTableFilterComposer
    extends Composer<_$AppDatabase, $ConceptsTable> {
  $$ConceptsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleSanskrit => $composableBuilder(
    column: $table.titleSanskrit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scripturalReferencesJson => $composableBuilder(
    column: $table.scripturalReferencesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ConceptsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConceptsTable> {
  $$ConceptsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleSanskrit => $composableBuilder(
    column: $table.titleSanskrit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scripturalReferencesJson => $composableBuilder(
    column: $table.scripturalReferencesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConceptsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConceptsTable> {
  $$ConceptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get titleSanskrit => $composableBuilder(
    column: $table.titleSanskrit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get transliteration => $composableBuilder(
    column: $table.transliteration,
    builder: (column) => column,
  );

  GeneratedColumn<String> get definition => $composableBuilder(
    column: $table.definition,
    builder: (column) => column,
  );

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get scripturalReferencesJson => $composableBuilder(
    column: $table.scripturalReferencesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ConceptsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConceptsTable,
          Concept,
          $$ConceptsTableFilterComposer,
          $$ConceptsTableOrderingComposer,
          $$ConceptsTableAnnotationComposer,
          $$ConceptsTableCreateCompanionBuilder,
          $$ConceptsTableUpdateCompanionBuilder,
          (Concept, BaseReferences<_$AppDatabase, $ConceptsTable, Concept>),
          Concept,
          PrefetchHooks Function()
        > {
  $$ConceptsTableTableManager(_$AppDatabase db, $ConceptsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConceptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConceptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConceptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> titleSanskrit = const Value.absent(),
                Value<String> transliteration = const Value.absent(),
                Value<String> definition = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> scripturalReferencesJson = const Value.absent(),
                Value<String> translationsJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConceptsCompanion(
                id: id,
                title: title,
                titleSanskrit: titleSanskrit,
                transliteration: transliteration,
                definition: definition,
                category: category,
                scripturalReferencesJson: scripturalReferencesJson,
                translationsJson: translationsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                Value<String> titleSanskrit = const Value.absent(),
                Value<String> transliteration = const Value.absent(),
                required String definition,
                Value<String> category = const Value.absent(),
                Value<String> scripturalReferencesJson = const Value.absent(),
                Value<String> translationsJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConceptsCompanion.insert(
                id: id,
                title: title,
                titleSanskrit: titleSanskrit,
                transliteration: transliteration,
                definition: definition,
                category: category,
                scripturalReferencesJson: scripturalReferencesJson,
                translationsJson: translationsJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConceptsTable, Concept>(table),
                  BaseReferences<_$AppDatabase, $ConceptsTable, Concept>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ConceptsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConceptsTable,
      Concept,
      $$ConceptsTableFilterComposer,
      $$ConceptsTableOrderingComposer,
      $$ConceptsTableAnnotationComposer,
      $$ConceptsTableCreateCompanionBuilder,
      $$ConceptsTableUpdateCompanionBuilder,
      (Concept, BaseReferences<_$AppDatabase, $ConceptsTable, Concept>),
      Concept,
      PrefetchHooks Function()
    >;
typedef $$FaqsTableCreateCompanionBuilder = FaqsCompanion Function({
  required String id,
  required String question,
  required String answer,
  Value<String> category,
  Value<String> scriptureReferencesJson,
  Value<String> translationsJson,
  Value<int> sortOrder,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$FaqsTableUpdateCompanionBuilder = FaqsCompanion Function({
  Value<String> id,
  Value<String> question,
  Value<String> answer,
  Value<String> category,
  Value<String> scriptureReferencesJson,
  Value<String> translationsJson,
  Value<int> sortOrder,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$FaqsTableFilterComposer extends Composer<_$AppDatabase, $FaqsTable> {
  $$FaqsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scriptureReferencesJson => $composableBuilder(
    column: $table.scriptureReferencesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FaqsTableOrderingComposer extends Composer<_$AppDatabase, $FaqsTable> {
  $$FaqsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scriptureReferencesJson => $composableBuilder(
    column: $table.scriptureReferencesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FaqsTableAnnotationComposer
    extends Composer<_$AppDatabase, $FaqsTable> {
  $$FaqsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get question =>
      $composableBuilder(column: $table.question, builder: (column) => column);

  GeneratedColumn<String> get answer =>
      $composableBuilder(column: $table.answer, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get scriptureReferencesJson => $composableBuilder(
    column: $table.scriptureReferencesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get translationsJson => $composableBuilder(
    column: $table.translationsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$FaqsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FaqsTable,
          Faq,
          $$FaqsTableFilterComposer,
          $$FaqsTableOrderingComposer,
          $$FaqsTableAnnotationComposer,
          $$FaqsTableCreateCompanionBuilder,
          $$FaqsTableUpdateCompanionBuilder,
          (Faq, BaseReferences<_$AppDatabase, $FaqsTable, Faq>),
          Faq,
          PrefetchHooks Function()
        > {
  $$FaqsTableTableManager(_$AppDatabase db, $FaqsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FaqsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FaqsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FaqsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> question = const Value.absent(),
                Value<String> answer = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> scriptureReferencesJson = const Value.absent(),
                Value<String> translationsJson = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FaqsCompanion(
                id: id,
                question: question,
                answer: answer,
                category: category,
                scriptureReferencesJson: scriptureReferencesJson,
                translationsJson: translationsJson,
                sortOrder: sortOrder,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String question,
                required String answer,
                Value<String> category = const Value.absent(),
                Value<String> scriptureReferencesJson = const Value.absent(),
                Value<String> translationsJson = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FaqsCompanion.insert(
                id: id,
                question: question,
                answer: answer,
                category: category,
                scriptureReferencesJson: scriptureReferencesJson,
                translationsJson: translationsJson,
                sortOrder: sortOrder,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FaqsTable, Faq>(table),
                  BaseReferences<_$AppDatabase, $FaqsTable, Faq>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FaqsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FaqsTable,
      Faq,
      $$FaqsTableFilterComposer,
      $$FaqsTableOrderingComposer,
      $$FaqsTableAnnotationComposer,
      $$FaqsTableCreateCompanionBuilder,
      $$FaqsTableUpdateCompanionBuilder,
      (Faq, BaseReferences<_$AppDatabase, $FaqsTable, Faq>),
      Faq,
      PrefetchHooks Function()
    >;
typedef $$UserBookmarksTableCreateCompanionBuilder =
    UserBookmarksCompanion Function({
      required String verseId,
      Value<DateTime> createdAt,
      Value<String> tagsJson,
      Value<String?> note,
      Value<int> rowid,
    });
typedef $$UserBookmarksTableUpdateCompanionBuilder =
    UserBookmarksCompanion Function({
      Value<String> verseId,
      Value<DateTime> createdAt,
      Value<String> tagsJson,
      Value<String?> note,
      Value<int> rowid,
    });

final class $$UserBookmarksTableReferences
    extends BaseReferences<_$AppDatabase, $UserBookmarksTable, UserBookmark> {
  $$UserBookmarksTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $VersesTable _verseIdTable(_$AppDatabase db) =>
      db.verses.createAlias('user_bookmarks__verse_id__verses__id');

  $$VersesTableProcessedTableManager get verseId {
    final $_column = $_itemColumn<String>('verse_id')!;

    final manager = $$VersesTableTableManager(
      $_db,
      $_db.verses,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_verseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$UserBookmarksTableFilterComposer
    extends Composer<_$AppDatabase, $UserBookmarksTable> {
  $$UserBookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  $$VersesTableFilterComposer get verseId {
    final $$VersesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.verseId,
      referencedTable: $db.verses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VersesTableFilterComposer(
            $db: $db,
            $table: $db.verses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserBookmarksTableOrderingComposer
    extends Composer<_$AppDatabase, $UserBookmarksTable> {
  $$UserBookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  $$VersesTableOrderingComposer get verseId {
    final $$VersesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.verseId,
      referencedTable: $db.verses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VersesTableOrderingComposer(
            $db: $db,
            $table: $db.verses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserBookmarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserBookmarksTable> {
  $$UserBookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$VersesTableAnnotationComposer get verseId {
    final $$VersesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.verseId,
      referencedTable: $db.verses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VersesTableAnnotationComposer(
            $db: $db,
            $table: $db.verses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserBookmarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserBookmarksTable,
          UserBookmark,
          $$UserBookmarksTableFilterComposer,
          $$UserBookmarksTableOrderingComposer,
          $$UserBookmarksTableAnnotationComposer,
          $$UserBookmarksTableCreateCompanionBuilder,
          $$UserBookmarksTableUpdateCompanionBuilder,
          (UserBookmark, $$UserBookmarksTableReferences),
          UserBookmark,
          PrefetchHooks Function({bool verseId})
        > {
  $$UserBookmarksTableTableManager(_$AppDatabase db, $UserBookmarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserBookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserBookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserBookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> verseId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserBookmarksCompanion(
                verseId: verseId,
                createdAt: createdAt,
                tagsJson: tagsJson,
                note: note,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String verseId,
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserBookmarksCompanion.insert(
                verseId: verseId,
                createdAt: createdAt,
                tagsJson: tagsJson,
                note: note,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserBookmarksTable, UserBookmark>(table),
                  $$UserBookmarksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({verseId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (verseId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.verseId,
                        referencedTable: $$UserBookmarksTableReferences
                            ._verseIdTable(db),
                        referencedColumn: $$UserBookmarksTableReferences
                            ._verseIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$UserBookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserBookmarksTable,
      UserBookmark,
      $$UserBookmarksTableFilterComposer,
      $$UserBookmarksTableOrderingComposer,
      $$UserBookmarksTableAnnotationComposer,
      $$UserBookmarksTableCreateCompanionBuilder,
      $$UserBookmarksTableUpdateCompanionBuilder,
      (UserBookmark, $$UserBookmarksTableReferences),
      UserBookmark,
      PrefetchHooks Function({bool verseId})
    >;
typedef $$UserReadingPositionsTableCreateCompanionBuilder =
    UserReadingPositionsCompanion Function({
      required String scriptureId,
      required String verseId,
      Value<int> chapterNumber,
      Value<double> scrollOffset,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$UserReadingPositionsTableUpdateCompanionBuilder =
    UserReadingPositionsCompanion Function({
      Value<String> scriptureId,
      Value<String> verseId,
      Value<int> chapterNumber,
      Value<double> scrollOffset,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$UserReadingPositionsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $UserReadingPositionsTable,
          UserReadingPosition
        > {
  $$UserReadingPositionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ScripturesTable _scriptureIdTable(_$AppDatabase db) => db.scriptures
      .createAlias('user_reading_positions__scripture_id__scriptures__id');

  $$ScripturesTableProcessedTableManager get scriptureId {
    final $_column = $_itemColumn<String>('scripture_id')!;

    final manager = $$ScripturesTableTableManager(
      $_db,
      $_db.scriptures,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_scriptureIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $VersesTable _verseIdTable(_$AppDatabase db) =>
      db.verses.createAlias('user_reading_positions__verse_id__verses__id');

  $$VersesTableProcessedTableManager get verseId {
    final $_column = $_itemColumn<String>('verse_id')!;

    final manager = $$VersesTableTableManager(
      $_db,
      $_db.verses,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_verseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$UserReadingPositionsTableFilterComposer
    extends Composer<_$AppDatabase, $UserReadingPositionsTable> {
  $$UserReadingPositionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get chapterNumber => $composableBuilder(
    column: $table.chapterNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get scrollOffset => $composableBuilder(
    column: $table.scrollOffset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ScripturesTableFilterComposer get scriptureId {
    final $$ScripturesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scriptureId,
      referencedTable: $db.scriptures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScripturesTableFilterComposer(
            $db: $db,
            $table: $db.scriptures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$VersesTableFilterComposer get verseId {
    final $$VersesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.verseId,
      referencedTable: $db.verses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VersesTableFilterComposer(
            $db: $db,
            $table: $db.verses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserReadingPositionsTableOrderingComposer
    extends Composer<_$AppDatabase, $UserReadingPositionsTable> {
  $$UserReadingPositionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get chapterNumber => $composableBuilder(
    column: $table.chapterNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get scrollOffset => $composableBuilder(
    column: $table.scrollOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ScripturesTableOrderingComposer get scriptureId {
    final $$ScripturesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scriptureId,
      referencedTable: $db.scriptures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScripturesTableOrderingComposer(
            $db: $db,
            $table: $db.scriptures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$VersesTableOrderingComposer get verseId {
    final $$VersesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.verseId,
      referencedTable: $db.verses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VersesTableOrderingComposer(
            $db: $db,
            $table: $db.verses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserReadingPositionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserReadingPositionsTable> {
  $$UserReadingPositionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get chapterNumber => $composableBuilder(
    column: $table.chapterNumber,
    builder: (column) => column,
  );

  GeneratedColumn<double> get scrollOffset => $composableBuilder(
    column: $table.scrollOffset,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ScripturesTableAnnotationComposer get scriptureId {
    final $$ScripturesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scriptureId,
      referencedTable: $db.scriptures,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScripturesTableAnnotationComposer(
            $db: $db,
            $table: $db.scriptures,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$VersesTableAnnotationComposer get verseId {
    final $$VersesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.verseId,
      referencedTable: $db.verses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VersesTableAnnotationComposer(
            $db: $db,
            $table: $db.verses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserReadingPositionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserReadingPositionsTable,
          UserReadingPosition,
          $$UserReadingPositionsTableFilterComposer,
          $$UserReadingPositionsTableOrderingComposer,
          $$UserReadingPositionsTableAnnotationComposer,
          $$UserReadingPositionsTableCreateCompanionBuilder,
          $$UserReadingPositionsTableUpdateCompanionBuilder,
          (UserReadingPosition, $$UserReadingPositionsTableReferences),
          UserReadingPosition,
          PrefetchHooks Function({bool scriptureId, bool verseId})
        > {
  $$UserReadingPositionsTableTableManager(
    _$AppDatabase db,
    $UserReadingPositionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserReadingPositionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserReadingPositionsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$UserReadingPositionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> scriptureId = const Value.absent(),
                Value<String> verseId = const Value.absent(),
                Value<int> chapterNumber = const Value.absent(),
                Value<double> scrollOffset = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserReadingPositionsCompanion(
                scriptureId: scriptureId,
                verseId: verseId,
                chapterNumber: chapterNumber,
                scrollOffset: scrollOffset,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String scriptureId,
                required String verseId,
                Value<int> chapterNumber = const Value.absent(),
                Value<double> scrollOffset = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserReadingPositionsCompanion.insert(
                scriptureId: scriptureId,
                verseId: verseId,
                chapterNumber: chapterNumber,
                scrollOffset: scrollOffset,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserReadingPositionsTable, UserReadingPosition>(
                    table,
                  ),
                  $$UserReadingPositionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({scriptureId = false, verseId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (scriptureId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.scriptureId,
                        referencedTable: $$UserReadingPositionsTableReferences
                            ._scriptureIdTable(db),
                        referencedColumn: $$UserReadingPositionsTableReferences
                            ._scriptureIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (verseId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.verseId,
                        referencedTable: $$UserReadingPositionsTableReferences
                            ._verseIdTable(db),
                        referencedColumn: $$UserReadingPositionsTableReferences
                            ._verseIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$UserReadingPositionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserReadingPositionsTable,
      UserReadingPosition,
      $$UserReadingPositionsTableFilterComposer,
      $$UserReadingPositionsTableOrderingComposer,
      $$UserReadingPositionsTableAnnotationComposer,
      $$UserReadingPositionsTableCreateCompanionBuilder,
      $$UserReadingPositionsTableUpdateCompanionBuilder,
      (UserReadingPosition, $$UserReadingPositionsTableReferences),
      UserReadingPosition,
      PrefetchHooks Function({bool scriptureId, bool verseId})
    >;
typedef $$UserReflectionsTableCreateCompanionBuilder =
    UserReflectionsCompanion Function({
      required String id,
      required String verseId,
      required String noteText,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$UserReflectionsTableUpdateCompanionBuilder =
    UserReflectionsCompanion Function({
      Value<String> id,
      Value<String> verseId,
      Value<String> noteText,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$UserReflectionsTableReferences
    extends
        BaseReferences<_$AppDatabase, $UserReflectionsTable, UserReflection> {
  $$UserReflectionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $VersesTable _verseIdTable(_$AppDatabase db) =>
      db.verses.createAlias('user_reflections__verse_id__verses__id');

  $$VersesTableProcessedTableManager get verseId {
    final $_column = $_itemColumn<String>('verse_id')!;

    final manager = $$VersesTableTableManager(
      $_db,
      $_db.verses,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_verseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$UserReflectionsTableFilterComposer
    extends Composer<_$AppDatabase, $UserReflectionsTable> {
  $$UserReflectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get noteText => $composableBuilder(
    column: $table.noteText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$VersesTableFilterComposer get verseId {
    final $$VersesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.verseId,
      referencedTable: $db.verses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VersesTableFilterComposer(
            $db: $db,
            $table: $db.verses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserReflectionsTableOrderingComposer
    extends Composer<_$AppDatabase, $UserReflectionsTable> {
  $$UserReflectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get noteText => $composableBuilder(
    column: $table.noteText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$VersesTableOrderingComposer get verseId {
    final $$VersesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.verseId,
      referencedTable: $db.verses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VersesTableOrderingComposer(
            $db: $db,
            $table: $db.verses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserReflectionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserReflectionsTable> {
  $$UserReflectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get noteText =>
      $composableBuilder(column: $table.noteText, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$VersesTableAnnotationComposer get verseId {
    final $$VersesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.verseId,
      referencedTable: $db.verses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$VersesTableAnnotationComposer(
            $db: $db,
            $table: $db.verses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$UserReflectionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserReflectionsTable,
          UserReflection,
          $$UserReflectionsTableFilterComposer,
          $$UserReflectionsTableOrderingComposer,
          $$UserReflectionsTableAnnotationComposer,
          $$UserReflectionsTableCreateCompanionBuilder,
          $$UserReflectionsTableUpdateCompanionBuilder,
          (UserReflection, $$UserReflectionsTableReferences),
          UserReflection,
          PrefetchHooks Function({bool verseId})
        > {
  $$UserReflectionsTableTableManager(
    _$AppDatabase db,
    $UserReflectionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserReflectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserReflectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserReflectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> verseId = const Value.absent(),
                Value<String> noteText = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserReflectionsCompanion(
                id: id,
                verseId: verseId,
                noteText: noteText,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String verseId,
                required String noteText,
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserReflectionsCompanion.insert(
                id: id,
                verseId: verseId,
                noteText: noteText,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserReflectionsTable, UserReflection>(table),
                  $$UserReflectionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({verseId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (verseId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.verseId,
                        referencedTable: $$UserReflectionsTableReferences
                            ._verseIdTable(db),
                        referencedColumn: $$UserReflectionsTableReferences
                            ._verseIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$UserReflectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserReflectionsTable,
      UserReflection,
      $$UserReflectionsTableFilterComposer,
      $$UserReflectionsTableOrderingComposer,
      $$UserReflectionsTableAnnotationComposer,
      $$UserReflectionsTableCreateCompanionBuilder,
      $$UserReflectionsTableUpdateCompanionBuilder,
      (UserReflection, $$UserReflectionsTableReferences),
      UserReflection,
      PrefetchHooks Function({bool verseId})
    >;
typedef $$ContentSyncMetadataTableCreateCompanionBuilder =
    ContentSyncMetadataCompanion Function({
      required String keyName,
      required String contentVersion,
      Value<String?> checksum,
      Value<DateTime> lastSyncedAt,
      Value<int> rowid,
    });
typedef $$ContentSyncMetadataTableUpdateCompanionBuilder =
    ContentSyncMetadataCompanion Function({
      Value<String> keyName,
      Value<String> contentVersion,
      Value<String?> checksum,
      Value<DateTime> lastSyncedAt,
      Value<int> rowid,
    });

class $$ContentSyncMetadataTableFilterComposer
    extends Composer<_$AppDatabase, $ContentSyncMetadataTable> {
  $$ContentSyncMetadataTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get keyName => $composableBuilder(
    column: $table.keyName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ContentSyncMetadataTableOrderingComposer
    extends Composer<_$AppDatabase, $ContentSyncMetadataTable> {
  $$ContentSyncMetadataTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get keyName => $composableBuilder(
    column: $table.keyName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ContentSyncMetadataTableAnnotationComposer
    extends Composer<_$AppDatabase, $ContentSyncMetadataTable> {
  $$ContentSyncMetadataTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get keyName =>
      $composableBuilder(column: $table.keyName, builder: (column) => column);

  GeneratedColumn<String> get contentVersion => $composableBuilder(
    column: $table.contentVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get checksum =>
      $composableBuilder(column: $table.checksum, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );
}

class $$ContentSyncMetadataTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ContentSyncMetadataTable,
          ContentSyncMetadataData,
          $$ContentSyncMetadataTableFilterComposer,
          $$ContentSyncMetadataTableOrderingComposer,
          $$ContentSyncMetadataTableAnnotationComposer,
          $$ContentSyncMetadataTableCreateCompanionBuilder,
          $$ContentSyncMetadataTableUpdateCompanionBuilder,
          (
            ContentSyncMetadataData,
            BaseReferences<
              _$AppDatabase,
              $ContentSyncMetadataTable,
              ContentSyncMetadataData
            >,
          ),
          ContentSyncMetadataData,
          PrefetchHooks Function()
        > {
  $$ContentSyncMetadataTableTableManager(
    _$AppDatabase db,
    $ContentSyncMetadataTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ContentSyncMetadataTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ContentSyncMetadataTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ContentSyncMetadataTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> keyName = const Value.absent(),
                Value<String> contentVersion = const Value.absent(),
                Value<String?> checksum = const Value.absent(),
                Value<DateTime> lastSyncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContentSyncMetadataCompanion(
                keyName: keyName,
                contentVersion: contentVersion,
                checksum: checksum,
                lastSyncedAt: lastSyncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String keyName,
                required String contentVersion,
                Value<String?> checksum = const Value.absent(),
                Value<DateTime> lastSyncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ContentSyncMetadataCompanion.insert(
                keyName: keyName,
                contentVersion: contentVersion,
                checksum: checksum,
                lastSyncedAt: lastSyncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $ContentSyncMetadataTable,
                    ContentSyncMetadataData
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $ContentSyncMetadataTable,
                    ContentSyncMetadataData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ContentSyncMetadataTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ContentSyncMetadataTable,
      ContentSyncMetadataData,
      $$ContentSyncMetadataTableFilterComposer,
      $$ContentSyncMetadataTableOrderingComposer,
      $$ContentSyncMetadataTableAnnotationComposer,
      $$ContentSyncMetadataTableCreateCompanionBuilder,
      $$ContentSyncMetadataTableUpdateCompanionBuilder,
      (
        ContentSyncMetadataData,
        BaseReferences<
          _$AppDatabase,
          $ContentSyncMetadataTable,
          ContentSyncMetadataData
        >,
      ),
      ContentSyncMetadataData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ScripturesTableTableManager get scriptures =>
      $$ScripturesTableTableManager(_db, _db.scriptures);
  $$ChaptersTableTableManager get chapters =>
      $$ChaptersTableTableManager(_db, _db.chapters);
  $$VersesTableTableManager get verses =>
      $$VersesTableTableManager(_db, _db.verses);
  $$DictionaryEntriesTableTableManager get dictionaryEntries =>
      $$DictionaryEntriesTableTableManager(_db, _db.dictionaryEntries);
  $$ConceptsTableTableManager get concepts =>
      $$ConceptsTableTableManager(_db, _db.concepts);
  $$FaqsTableTableManager get faqs => $$FaqsTableTableManager(_db, _db.faqs);
  $$UserBookmarksTableTableManager get userBookmarks =>
      $$UserBookmarksTableTableManager(_db, _db.userBookmarks);
  $$UserReadingPositionsTableTableManager get userReadingPositions =>
      $$UserReadingPositionsTableTableManager(_db, _db.userReadingPositions);
  $$UserReflectionsTableTableManager get userReflections =>
      $$UserReflectionsTableTableManager(_db, _db.userReflections);
  $$ContentSyncMetadataTableTableManager get contentSyncMetadata =>
      $$ContentSyncMetadataTableTableManager(_db, _db.contentSyncMetadata);
}
