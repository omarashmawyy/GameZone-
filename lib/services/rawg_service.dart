import 'package:dio/dio.dart';

import '../models/game_model.dart';

class RawgService {
  static const String _baseUrl = 'https://api.rawg.io/api';

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
    ),
  );

  final String apiKey;

  RawgService({required this.apiKey});

  String _handleDioError(DioException e) {
    final statusCode = e.response?.statusCode;

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Connection timed out. Please try again.';
    }

    if (e.type == DioExceptionType.connectionError) {
      return 'No internet connection. Please check your network.';
    }

    switch (statusCode) {
      case 400:
        return 'Invalid request. Please check your filters.';
      case 401:
        return 'Invalid API key. Please check your RAWG API key.';
      case 403:
        return 'Access denied. Please check your API permissions.';
      case 404:
        return 'The requested game was not found.';
      case 429:
        return 'Too many requests. Please try again later.';
      case 500:
      case 502:
      case 503:
      case 504:
        return 'RAWG server is temporarily unavailable.';
    }

    final data = e.response?.data;

    if (data is Map && data['detail'] != null) {
      return data['detail'].toString();
    }

    return 'Something went wrong. Please try again.';
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  Future<List<GameModel>> getGames({
    int page = 1,
    int pageSize = 20,
    String ordering = '-rating',
    String? search,
    String? dates,
    String? genres,
    String? platforms,
    String? metacritic,
  }) async {
    if (apiKey.trim().isEmpty) {
      throw Exception(
        'RAWG API key is missing. Add RAWG_API_KEY to your .env file.',
      );
    }

    try {
      final queryParameters = <String, dynamic>{
        'key': apiKey.trim(),
        'page': page,
        'page_size': pageSize,
        'ordering': ordering,
        if (search?.trim().isNotEmpty == true) 'search': search!.trim(),
        if (dates?.isNotEmpty == true) 'dates': dates,
        if (genres?.isNotEmpty == true) 'genres': genres,
        if (platforms?.isNotEmpty == true) 'platforms': platforms,
        if (metacritic?.isNotEmpty == true) 'metacritic': metacritic,
      };

      final response = await _dio.get(
        '/games',
        queryParameters: queryParameters,
      );

      final results = response.data['results'] as List;

      return results
          .map((game) => GameModel.fromJson(Map<String, dynamic>.from(game)))
          .toList();
    } on DioException catch (e) {
      throw Exception(_handleDioError(e));
    } catch (e) {
      throw Exception('Something went wrong: $e');
    }
  }

  Future<List<GameModel>> getUpcomingGames({
    int page = 1,
    int pageSize = 20,
  }) async {
    final today = DateTime.now();
    final nextYear = today.add(const Duration(days: 365));

    final dateRange = '${_formatDate(today)},${_formatDate(nextYear)}';

    return getGames(
      page: page,
      pageSize: pageSize,
      ordering: 'released',
      dates: dateRange,
    );
  }

  Future<GameModel> getGameDetails(int id) async {
    if (apiKey.trim().isEmpty) {
      throw Exception(
        'RAWG API key is missing. Add RAWG_API_KEY to your .env file.',
      );
    }

    try {
      final response = await _dio.get(
        '/games/$id',
        queryParameters: {'key': apiKey.trim()},
      );

      return GameModel.fromJson(Map<String, dynamic>.from(response.data));
    } on DioException catch (e) {
      throw Exception(_handleDioError(e));
    } catch (e) {
      throw Exception('Something went wrong: $e');
    }
  }
}
