import 'dart:math';

/// Utility functions for LLC calculations.

double racFromVoutPower(double turnsRatio, double vout, double power) {
  if (power <= 0) return 0.0;
  return 8 * pow(turnsRatio, 2) * pow(vout, 2) / (pow(pi, 2) * power);
}

/// Resonant capacitor from fr (Hz), Q and reflected load Rac
/// C = 1 / (2*pi*fr*Q*Rac)
double crFromFrQrac(double fr, double q, double rac) {
  if (fr <= 0 || q <= 0 || rac <= 0) return 0.0;
  return 1 / (2 * pi * fr * q * rac);
}

/// Resonant inductor from fr (Hz) and cr
/// L = 1 / ((2*pi*fr)^2 * C)
double lrFromFrCr(double fr, double cr) {
  if (fr <= 0 || cr <= 0) return 0.0;
  return 1 / (pow(2 * pi * fr, 2) * cr);
}

/// Quality factor Q given Lr, Cr and Rac: Q = sqrt(Lr/Cr) / Rac
double qFromLrCrRac(double lr, double cr, double rac) {
  if (lr <= 0 || cr <= 0 || rac <= 0) return 0.0;
  return sqrt(lr / cr) / rac;
}

/// Coupling coefficient from measured primary Lp and leakage Llk: k = sqrt(1 - Llk/Lp)
double couplingFromLpLlk(double lp, double llk) {
  if (lp <= 0) return 0.0;
  double ratio = llk / lp;
  ratio = ratio.clamp(0.0, 0.999999);
  return sqrt(1 - ratio);
}

/// Generate sweep table for frequencies (MHz input list) returning pairs (C, L) in SI units.
List<Map<String, double>> generateSweep(List<double> freqsMHz, double q, double rac) {
  List<Map<String, double>> out = [];
  for (double fMHz in freqsMHz) {
    double f = fMHz * 1e6;
    double c = crFromFrQrac(f, q, rac);
    double l = lrFromFrCr(f, c);
    out.add({'f_mhz': fMHz, 'c_f': c, 'l_h': l});
  }
  return out;
}
