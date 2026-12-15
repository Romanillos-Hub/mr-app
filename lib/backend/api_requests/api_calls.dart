import '../../flutter_flow/flutter_flow_util.dart';

import 'api_manager.dart';

export 'api_manager.dart' show ApiCallResponse;

/// Override with `--dart-define=API_URL=...` to use a local mr-api.
const _apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://api.romanillos.net',
);

class GetSiempreAbiertoVideosCall {
  static Future<ApiCallResponse> call() {
    return ApiManager.instance.makeApiCall(
      callName: 'Get Siempre Abierto Videos',
      apiUrl: '$_apiUrl/video',
      callType: ApiCallType.GET,
      headers: {},
      params: {},
      returnBody: true,
    );
  }

  static dynamic location(dynamic response) => getJsonField(
        response,
        r'''$.videos[1].meta.geo''',
      );
}
