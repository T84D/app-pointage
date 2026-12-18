import 'package:icu4x/icu4x.dart' show CaseMapper;
import 'package:unorm_dart/unorm_dart.dart' as unorm;

final _caseMapper = CaseMapper();

String normalizedNameKey(String value) => unorm.nfc(
  _caseMapper.fold(unorm.nfc(value.trim().replaceAll(RegExp(r'\s+'), ' '))),
);
