import 'package:supabase_flutter/supabase_flutter.dart';

/// Thin injectable seam over Supabase PostgREST RPC calls.
///
/// Keeping this contract minimal lets unit tests supply a fake RPC client
/// without instantiating [SupabaseClient] or performing network requests.
abstract interface class HazardRpcClient {
  /// Invokes the database RPC function [fn] with optional named [params].
  Future<dynamic> rpc(String fn, {Map<String, dynamic>? params});
}

/// Production [HazardRpcClient] backed by [SupabaseClient].
final class SupabaseHazardRpcClient implements HazardRpcClient {
  /// Creates a [SupabaseHazardRpcClient] wrapping [_client].
  const SupabaseHazardRpcClient(this._client);

  final SupabaseClient _client;

  @override
  Future<dynamic> rpc(String fn, {Map<String, dynamic>? params}) {
    return _client.rpc<dynamic>(fn, params: params);
  }
}
