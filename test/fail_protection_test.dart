import 'package:flutter_test/flutter_test.dart';

void main() {
  test('故意失败的测试：用于验证分支保护拦截', () {
    expect(1, 2);
  });
}
