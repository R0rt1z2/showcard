import 'package:dio/dio.dart';

import '../../../../core/models/media_item.dart';
import '../../domain/media_provider.dart';

class ListenBrainzService {
  ListenBrainzService(this._dio);
  final Dio _dio;

  Future<List<MediaItem>> recentListens(
    String username, {
    int count = 12,
  }) async {
    final clean = username.trim().replaceFirst(RegExp(r'^@+'), '');
    if (clean.isEmpty) {
      throw const MediaProviderException(
        'Enter a ListenBrainz username.',
        provider: 'listenbrainz',
      );
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://api.listenbrainz.org/1/user/${Uri.encodeComponent(clean)}/listens',
        queryParameters: {'count': count},
      );
      final payload = response.data?['payload'] as Map? ?? const {};
      final listens = (payload['listens'] as List?) ?? const [];
      final items = <MediaItem>[];
      final seen = <String>{};
      for (final raw in listens) {
        if (items.length >= count) break;
        if (raw is! Map) continue;
        final metadata = raw['track_metadata'];
        if (metadata is! Map) continue;
        final map = Map<String, dynamic>.from(metadata);
        final track = (map['track_name'] as String? ?? '').trim();
        final artist = (map['artist_name'] as String? ?? '').trim();
        if (track.isEmpty) continue;
        final key = '${track.toLowerCase()}|${artist.toLowerCase()}';
        if (!seen.add(key)) continue;

        final release = (map['release_name'] as String? ?? '').trim();
        final mapping = map['mbid_mapping'];
        String? artwork;
        String? recordingId;
        if (mapping is Map) {
          recordingId = mapping['recording_mbid'] as String?;
          final caaId = mapping['caa_id'];
          final caaMbid = mapping['caa_release_mbid'] as String?;
          if (caaId != null && caaMbid != null && caaMbid.isNotEmpty) {
            artwork =
                'https://coverartarchive.org/release/$caaMbid/$caaId-500.jpg';
          } else {
            final releaseMbid = mapping['release_mbid'] as String?;
            if (releaseMbid != null && releaseMbid.isNotEmpty) {
              artwork =
                  'https://coverartarchive.org/release/$releaseMbid/front-500';
            }
          }
        }
        final msid = raw['recording_msid'] as String?;
        items.add(
          MediaItem(
            id: 'lb_${clean}_${recordingId ?? msid ?? '${track.hashCode.abs()}'}_${items.length}',
            provider: 'listenbrainz',
            kind: MediaKind.music,
            title: track,
            subtitle: artist,
            overview: release,
            artworkUrl: artwork,
            sourceUrl:
                'https://listenbrainz.org/user/${Uri.encodeComponent(clean)}/',
            typeLabel: 'Song',
          ),
        );
      }
      return items;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        throw const MediaProviderException(
          'That ListenBrainz user was not found.',
          provider: 'listenbrainz',
        );
      }
      throw const MediaProviderException(
        'ListenBrainz could not be reached. Check your connection.',
        provider: 'listenbrainz',
      );
    }
  }

  Future<MediaItem> enrich(
    MediaItem listen,
    List<Future<List<MediaItem>> Function()> searches,
  ) async {
    for (final search in searches) {
      try {
        final results = await search();
        if (results.isEmpty) continue;
        final best = results.firstWhere((item) {
          final haystack = '${item.title} ${item.subtitle}'.toLowerCase();
          return haystack.contains(listen.title.toLowerCase()) &&
              (listen.subtitle.isEmpty ||
                  haystack.contains(listen.subtitle.toLowerCase()));
        }, orElse: () => results.first);
        return best.copyWith(
          overview: listen.overview.isNotEmpty
              ? listen.overview
              : best.overview,
        );
      } catch (_) {
        continue;
      }
    }
    return listen;
  }
}
