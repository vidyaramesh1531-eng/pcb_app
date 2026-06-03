import 'package:flutter_test/flutter_test.dart';
import 'package:pcb_app/llc_utils.dart' as utils;

void main() {
  test('racFromVoutPower basic', () {
    double rac = utils.racFromVoutPower(10, 12, 100);
    expect(rac, greaterThan(0));
  });

  test('cr and lr roundtrip', () {
    double fr = 1e6;
    double q = 0.5;
    double rac = 10.0;
    double c = utils.crFromFrQrac(fr, q, rac);
    expect(c, greaterThan(0));
    double l = utils.lrFromFrCr(fr, c);
    expect(l, greaterThan(0));
  });

  test('qFromLrCrRac expected', () {
    double l = 1e-6;
    double c = 44e-9;
    double rac = 10.0;
    double q = utils.qFromLrCrRac(l, c, rac);
    expect(q, greaterThan(0));
  });

  test('couplingFromLpLlk clamps', () {
    double k = utils.couplingFromLpLlk(1e-6, 2e-6); // llk > lp
    expect(k, lessThanOrEqualTo(0.0011));
  });
}
