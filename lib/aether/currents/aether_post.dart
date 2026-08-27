import 'dart:convert';

import '../spire_orbit.dart';
import '../veil/aether_models.dart';
import '../veil/spire_trace.dart';
import 'sky_agent.dart';
import '../keep/spire_vault.dart';

class AetherPost {
  AetherPost(this._agent, this._vault);

  final SkyAgent _agent;
  final SpireVault _vault;

  Future<OrbitReply> request(Map<String, dynamic> payload) async {
    if (!SpireOrbit.grayCredentialsReady) {
      return OrbitReply.rejected('credentials_unavailable');
    }
    try {
      spireTrace(() => '[SPIRE.POST] request ${jsonEncode(payload)}');
      final response = await _agent
          .post(
            Uri.parse(SpireOrbit.endpoint),
            headers: const <String, String>{
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(milliseconds: 19700));
      spireTrace(
        () => '[SPIRE.POST] response ${response.statusCode} ${response.body}',
      );
      if (response.statusCode == 404) {
        return OrbitReply.rejected('no_data');
      }
      if (response.statusCode != 200) {
        return OrbitReply.rejected('http_${response.statusCode}');
      }
      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map) return OrbitReply.rejected('invalid_response');
      final OrbitReply reply = OrbitReply.fromJson(
        Map<String, dynamic>.from(decoded),
      );
      if (reply.hasDestination) {
        await _vault.cacheUrl(reply.url!, reply.expiresAt);
      }
      return reply;
    } catch (error) {
      spireTrace(() => '[SPIRE.POST] failed: $error');
      return OrbitReply.rejected('network_failure');
    }
  }
}
