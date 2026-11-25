import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../models/bank_account_details.dart';
import '../models/bank_option.dart';

class AccountDetailsRepository {
  AccountDetailsRepository(this._client);

  final DioClient _client;

  Future<List<BankOption>> banks() async {
    final response = await _client.dio.get('/banks');
    final body = _body(response.data);
    final data = body['data'];
    if (data is! List) {
      throw ApiException(
        body['message']?.toString() ?? 'Unable to load banks.',
        statusCode: response.statusCode,
      );
    }
    return data
        .whereType<Map>()
        .map((item) => BankOption.fromJson(Map<String, dynamic>.from(item)))
        .where((bank) => bank.code.isNotEmpty && bank.name.isNotEmpty)
        .toList(growable: false);
  }

  Future<BankAccountDetails> resolve({
    required String bankCode,
    required String accountNumber,
  }) async {
    final response = await _client.dio.post(
      '/contributor/bank-account/resolve',
      data: FormData.fromMap({
        'bank_code': bankCode,
        'account_number': accountNumber,
      }),
      options: Options(
        contentType: Headers.multipartFormDataContentType,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    return _accountFromResponse(response);
  }

  Future<BankAccountDetails> add({
    required String bankCode,
    required String accountNumber,
  }) async {
    final response = await _client.dio.post(
      '/contributor/bank-account',
      data: FormData.fromMap({
        'bank_code': bankCode,
        'account_number': accountNumber,
      }),
      options: Options(
        contentType: Headers.multipartFormDataContentType,
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    return _accountFromResponse(response);
  }

  BankAccountDetails _accountFromResponse(Response<dynamic> response) {
    final body = _body(response.data);
    final data = body['data'];
    if (response.statusCode != null &&
        response.statusCode! < 300 &&
        data is Map) {
      return BankAccountDetails.fromJson(Map<String, dynamic>.from(data));
    }
    throw ApiException(
      body['message']?.toString() ?? 'Unable to verify account details.',
      statusCode: response.statusCode,
    );
  }

  Map<String, dynamic> _body(Object? value) {
    return value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
  }
}
