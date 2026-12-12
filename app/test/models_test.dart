import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:papertok/api/models.dart';

void main() {
  sourceLabelTests();
  final json = jsonDecode(
    File('../fixtures/sample-feed.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('parses the sample feed', () {
    final page = FeedPage.fromJson(json);
    expect(page.items, hasLength(2));
    expect(page.nextCursor, isNull);
    final r = page.items.first;
    expect(r.paperId, '0000.00001');
    expect(r.accent, 'violet');
    expect(r.scenes.first.type, 'hook');
    expect(r.scenes.last.type, 'outro');
    expect(r.scenes[4].items, ['Try', 'Check', 'Learn', 'Repeat']);
    expect(r.authorLine, 'Sample Author, Second Author, Third Author +4 more');
    expect(page.items[1].upvotes, 57);
    expect(page.items[1].feedRank, 1);
  });

  test('reel durations add up', () {
    final r = FeedPage.fromJson(json).items.first;
    expect(r.totalMs, 3500 + 5000 + 4000 + 5000 + 5000 + 4500 + 3000);
    expect(r.totalMs, inInclusiveRange(22000, 38000));
    for (final s in r.scenes) {
      expect(s.ms, inInclusiveRange(2500, 7000));
    }
  });

  test('tolerant: missing fields and unknown scene types do not throw while parsing', () {
    final r = Reel.fromJson({
      'paper_id': '1',
      'scenes': [
        {'type': 'quote', 'text': 'hi'},
        'garbage',
      ],
    });
    expect(r.scenes, hasLength(1));
    expect(r.scenes.first.type, 'quote');
    expect(r.scenes.first.ms, 4000);
    expect(r.accent, 'violet');
    expect(r.arxivUrl, 'https://arxiv.org/abs/1');
  });
}

/// Button/badge text for where a paper comes from.
void sourceLabelTests() {
  Reel reel(Map<String, Object?> extra) => Reel.fromJson({
    'paper_id': 'p',
    'title': 't',
    'authors': <String>[],
    'track': 'science',
    'category': 'x',
    'published': '2026-01-01',
    'accent': 'teal',
    'emoji': '🦷',
    'scenes': <Object>[],
    'arxiv_url': 'a',
    'pdf_url': 'b',
    'alphaxiv_url': 'c',
    ...extra,
  });

  test(
    'source labels: arXiv, medRxiv, journal name or "Paper" - never "OpenAlex"',
    () {
      expect(reel({}).sourceLabel, 'arXiv');
      expect(reel({'source': 'arxiv'}).sourceLabel, 'arXiv');
      expect(reel({'source': 'medrxiv'}).sourceLabel, 'medRxiv');
      expect(reel({'source': 'openalex'}).sourceLabel, 'Paper');
      expect(
        reel({'source': 'openalex', 'venue': 'J Dent Res'}).sourceLabel,
        'J Dent Res',
      );
      expect(
        reel({'source': 'openalex', 'journal': 'BMC Oral Health'}).sourceLabel,
        'BMC Oral Health',
      );
      expect(
        reel({
          'source': 'openalex',
          'venue': 'International Journal of Oral Science',
        }).sourceLabel,
        'Paper', // too long for a button
      );
      expect(reel({'source': 'openalex', 'venue': '  '}).sourceLabel, 'Paper');
    },
  );
}
