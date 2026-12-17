import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/samples.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'generated/ip_quality.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

@Riverpod(keepAlive: true)
Duration ipQualityFailureCooldown(Ref ref) => const Duration(minutes: 5);

@Riverpod(keepAlive: true)
Duration ipQualityMaxAge(Ref ref) => const Duration(days: 3);

@Riverpod(retry: _noRetry)
Future<IpQuality> ipQuality(Ref ref, String ip) async {
  await Future<void>.delayed(const Duration(milliseconds: 350));
  if ((ref.read(sampleSceneProvider) == 'quality' || ip == '192.0.2.99') &&
      !ref.isRefresh) {
    throw StateError('模拟查询失败');
  }
  return IpQuality(
    ip: ip,
    type: IpType.residential,
    organization: '示例网络',
    reports: const [
      IpSourceReport(
        source: IpQualitySource.ipQuery,
        vpn: false,
        proxy: false,
        tor: false,
        abuser: false,
      ),
    ],
  );
}
