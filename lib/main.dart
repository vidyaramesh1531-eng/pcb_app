import 'dart:math';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter/services.dart';
import 'file_saver.dart';
import 'xlsx_export.dart' as xlsx_export;

/// Utility functions for LLC calculations.

double racFromVoutPower(double turnsRatio, double vout, double power) {
  if (power <= 0) return 0.0;
  return 8 * pow(turnsRatio, 2) * pow(vout, 2) / (pow(pi, 2) * power);
}

double crFromFrQrac(double fr, double q, double rac) {
  if (fr <= 0 || q <= 0 || rac <= 0) return 0.0;
  return 1 / (2 * pi * fr * q * rac);
}

double lrFromFrCr(double fr, double cr) {
  if (fr <= 0 || cr <= 0) return 0.0;
  return 1 / (pow(2 * pi * fr, 2) * cr);
}

double qFromLrCrRac(double lr, double cr, double rac) {
  if (lr <= 0 || cr <= 0 || rac <= 0) return 0.0;
  return sqrt(lr / cr) / rac;
}

double couplingFromLpLlk(double lp, double llk) {
  if (lp <= 0) return 0.0;
  double ratio = llk / lp;
  ratio = ratio.clamp(0.0, 0.999999);
  return sqrt(1 - ratio);
}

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

void main() {
  runApp(MyApp());
}

const Color kPrimaryColor = Color(0xFF0A5CC9);
const Color kAccentColor = Color(0xFF1976D2);
const double kDefaultFontSize = 15.0;
const double kHeadingSize = 20.0;

// App style guide
const double kCardRadius = 14.0;
const double kCardPadding = 16.0;
const double kControlSpacing = 12.0;
const Color kInputFillColor = Color(0xFFF3F7FB);
const TextStyle kResultValueStyle = TextStyle(fontSize: 18, color: Color(0xFF1B5E20), fontWeight: FontWeight.w700);
const TextStyle kResultLabelStyle = TextStyle(fontSize: 14, color: Color(0xFF5F6B73));
const TextStyle kCardTitleStyle = TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kPrimaryColor);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {

    return MaterialApp(

      debugShowCheckedModeBanner: false,

      title: "PCB Calculator",

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kPrimaryColor),
        useMaterial3: true,
        scaffoldBackgroundColor: Color(0xFFF6F8FB),
        textTheme: TextTheme(
          bodyMedium: TextStyle(fontSize: kDefaultFontSize, color: Colors.black87),
          titleLarge: TextStyle(fontSize: kHeadingSize, fontWeight: FontWeight.bold, color: kPrimaryColor),
          headlineSmall: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Color.fromRGBO(10, 92, 201, 0.04),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimaryColor,
            foregroundColor: Colors.white,
            textStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: EdgeInsets.symmetric(vertical: 14, horizontal: 18),
          ),
        ),
      ),

      home: DashboardPage(),
    );
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: Text("PCB Calculator Dashboard"),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
      ),

      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 800;
          return SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 1100),
                child: isWide
                    ? Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        children: [
                          SizedBox(width: 520, child: dashboardButton(context, "Ohm Law", OhmLawPage())),
                          SizedBox(width: 520, child: dashboardButton(context, "LLC Resonant Calculator", LLCPage())),
                          SizedBox(width: 520, child: dashboardButton(context, "Extracted LLC Report", ExtractedReportPage())),
                        ],
                      )
                    : Column(
                        children: [
                          dashboardButton(context, "Ohm Law", OhmLawPage()),
                          dashboardButton(context, "LLC Resonant Calculator", LLCPage()),
                          dashboardButton(context, "Extracted LLC Report", ExtractedReportPage()),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget dashboardButton(
    BuildContext context,
    String title,
    Widget page,
  ) {

    return Padding(
      padding: EdgeInsets.all(12),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => page,
              ),
            );
          },
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              title,
              style: TextStyle(fontSize: 18),
            ),
          ),
        ),
      ),
    );
  }
}

class OhmLawPage extends StatefulWidget {
  const OhmLawPage({super.key});

  @override
  State<OhmLawPage> createState() => _OhmLawPageState();
}

class _OhmLawPageState
    extends State<OhmLawPage> {

  TextEditingController voltageController =
      TextEditingController();

  TextEditingController resistanceController =
      TextEditingController();

  double current = 0;
  bool calculated = false;

  void calculateCurrent() {

    double voltage =
        double.tryParse(voltageController.text) ?? 0;

    double resistance =
        double.tryParse(resistanceController.text) ?? 1;

    setState(() {

      current = voltage / resistance;
      calculated = true;
    });
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: Text("Ohm Law"),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
      ),

      body: Padding(

        padding: EdgeInsets.all(20),

        child: Column(

          children: [

            inputField(
              voltageController,
              "Voltage (V)",
            ),

            inputField(
              resistanceController,
              "Resistance (Ω)",
            ),

            SizedBox(height: 20),

            ElevatedButton(
              onPressed: calculateCurrent,
              child: Text("Calculate"),
            ),

            SizedBox(height: 30),

            Text(
              calculated ? "Current = ${current.toStringAsFixed(2)} A" : "Current = -",
              style: TextStyle(
                fontSize: 35,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LLCPage extends StatefulWidget {
  const LLCPage({super.key});

  @override
  State<LLCPage> createState() => _LLCPageState();
}

class _LLCPageState extends State<LLCPage> {

  TextEditingController vinController =
      TextEditingController();

  TextEditingController voutController =
      TextEditingController();

  TextEditingController powerController =
      TextEditingController();

  TextEditingController freqController =
      TextEditingController();

    TextEditingController lpMeasController =
      TextEditingController(); // µH

    TextEditingController llkController =
      TextEditingController(); // µH

      TextEditingController sweepStartController =
        TextEditingController(); // MHz

      TextEditingController sweepEndController =
        TextEditingController(); // MHz

      TextEditingController sweepPointsController =
        TextEditingController();

        TextEditingController qmaxController =
          TextEditingController();

        TextEditingController switchingFreqController =
          TextEditingController();

        TextEditingController mManualController =
          TextEditingController();

        TextEditingController targetFreqController =
          TextEditingController(); // MHz for special-point calculations

      TextEditingController boardCapController =
        TextEditingController(); // nF for board capacitance

      TextEditingController fixedTurnsController =
        TextEditingController(); // n_fix

      TextEditingController parallelSecController =
        TextEditingController(); // secondary count

      TextEditingController coreAreaController =
        TextEditingController(); // Ae mm^2

      TextEditingController fluxDensityController =
        TextEditingController(); // ΔB T

      TextEditingController dutyCycleController =
        TextEditingController(); // D_max

      TextEditingController resonantF1Controller =
        TextEditingController(); // f_r1 Hz

      TextEditingController lmManualController =
        TextEditingController(); // µH

      TextEditingController lrManualController =
        TextEditingController(); // µH

      TextEditingController crManualController =
        TextEditingController(); // nF

  double vinMin = 380;
  double vinMax = 420;

  double mmax = 1.053;
  double kmax = 1.091;
  double mmin = 0.952;

  double qmax = 0.5;

  double turnsRatio = 16.667;

  double resonantRatio = 8;

  // Reflected load and resonant tank components
  double racMin = 0.0; // reflected load at full load (Ω)
  double cr = 0.0; // resonant capacitor (F)
  double lr = 0.0; // resonant inductor (H)

  // Transformer / magnetics calculations
  double kCoupling = 0.0;
  double lpMeasured = 0.0; // H
  double llk = 0.0; // H
  double lmCalc = 0.0; // H
  double lrCalc = 0.0; // H
  double crReal = 0.0; // F
  double cBoard = 33e-9; // F
  double fReal = 0.0; // MHz
  double outCurrent = 0.0; // A
  double outCurrentPerSecondary = 0.0; // A
  double fixedTurns = 16.0;
  double nPrimaryCalc = 0.0;
  double nSecondary = 1.0;
  double i1 = 0.0;
  double iPriPk = 0.0;
  double iPriRms = 0.0;
  double iLm = 0.0;
  double vCmax = 0.0;
  double vCmin = 0.0;
  double vCpKPK = 0.0;
  double vCrms = 0.0;
  double dutyCycle = 0.5;
  double coreAreaMm2 = 194.0;
  double fluxDensity = 0.03;
  double fr1 = 1000000.0;
  double nParallelSec = 4.0;
  double mCal = 0.0;
  double lmFromM = 0.0;

  // Frequency sweep results
  List<double> sweepFreqs = [];
  List<double> sweepCrList = [];
  List<double> sweepLrList = [];

  double rac1 = 0.0;
  double rac2 = 0.0;
  double rac3 = 0.0;
  double rl1 = 0.0;
  double rl2 = 0.0;
  double rl3 = 0.0;
  double m1 = 0.0;

  double q1 = 0.0;
  double q2 = 0.0;
  double q3 = 0.0;

  double cAtTarget = 0.0;
  double lAtTarget = 0.0;
  double cAtStart = 0.0;
  double lAtStart = 0.0;
  double cAtEnd = 0.0;
  double lAtEnd = 0.0;

  double m = 8;
  bool hasCalculated = false;
  bool showDetails = false;
  bool isSavingSweep = false;

  @override
  void initState() {
    super.initState();
    // Pre-calculate with default values so graphs render immediately
    WidgetsBinding.instance.addPostFrameCallback((_) {
      calculateLLC();
      calculateSweep();
    });
  }

  void calculateLLC() {
    // require core inputs: vin, vout, power, freq
    if (vinController.text.trim().isEmpty || voutController.text.trim().isEmpty || powerController.text.trim().isEmpty || freqController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Please enter Vin, Vout, Power and Freq before calculating')));
      return;
    }

    double vin = double.tryParse(vinController.text) ?? 0.0;
    double vout = double.tryParse(voutController.text) ?? 0.0;
    double power = double.tryParse(powerController.text) ?? 0.0;
    double fr = double.tryParse(freqController.text) ?? 0.0;

    setState(() {

      vinMin = vin * 0.95;

      vinMax = vin * 1.05;

      turnsRatio =
          vin / (2 * vout);

      mmax =
          vin / vinMin;

      mmin =
          vin / vinMax;

        // parse Qmax and switching frequency from inputs
        qmax = double.tryParse(qmaxController.text) ?? qmax;
        double switchingFreq = double.tryParse(switchingFreqController.text) ?? 125000;
      resonantRatio = switchingFreq > 0 ? fr / switchingFreq : 0.0;

      // Parse manual m value for gain graph and Lm calculation
      double manualM = double.tryParse(mManualController.text) ?? m;
      m = manualM > 0 ? manualM : m;

      // Reflected load at full load (Ω)
      // R_ac_min = 8 * n^2 * Vout^2 / (pi^2 * Po)
      racMin = 8 * pow(turnsRatio, 2) * pow(vout, 2) / (pow(pi, 2) * power);

      // Resonant capacitor: C_r = 1 / (2*pi*fr*Qmax*R_ac_min)
      if (racMin > 0 && qmax > 0 && fr > 0) {
        cr = 1 / (2 * pi * fr * qmax * racMin);

        // Resonant inductor: L_r = 1 / ((2*pi*fr)^2 * C_r)
        lr = 1 / (pow(2 * pi * fr, 2) * cr);
      } else {
        cr = 0.0;
        lr = 0.0;
      }

      // Parse measured primary and leakage (user inputs in µH)
      double lpMeasUh = double.tryParse(lpMeasController.text) ?? 1.759;
      double llkUh = double.tryParse(llkController.text) ?? 0.81;

      lpMeasured = lpMeasUh * 1e-6;
      llk = llkUh * 1e-6;

      // coupling coefficient: k = sqrt(1 - Llk / Lp_meas)
      if (lpMeasured > 0) {
        double ratio = llk / lpMeasured;
        if (ratio < 0) ratio = 0;
        if (ratio > 0.999999) ratio = 0.999999;
        kCoupling = sqrt(1 - ratio);
      } else {
        kCoupling = 0.0;
      }

      // Calculated magnetizing and resonant inductances
      lmCalc = kCoupling * lpMeasured;
      lrCalc = (1 - kCoupling) * lpMeasured;

      // Additional transformer design and currents
      outCurrent = vout > 0 ? power / vout : 0.0;
      nParallelSec = double.tryParse(parallelSecController.text) ?? nParallelSec;
      outCurrentPerSecondary = nParallelSec > 0 ? outCurrent / nParallelSec : 0.0;
      fixedTurns = double.tryParse(fixedTurnsController.text) ?? fixedTurns;
      dutyCycle = double.tryParse(dutyCycleController.text) ?? dutyCycle;
      if (dutyCycle > 1) dutyCycle = dutyCycle / 100.0;
      coreAreaMm2 = double.tryParse(coreAreaController.text) ?? coreAreaMm2;
      fluxDensity = double.tryParse(fluxDensityController.text) ?? fluxDensity;
      fr1 = double.tryParse(resonantF1Controller.text) ?? fr1;

      final lmManualH = (double.tryParse(lmManualController.text) ?? (lmCalc * 1e6)) * 1e-6;
      final effectiveLm = lmManualH > 0 ? lmManualH : lmCalc;
      final fR1 = fr1 > 0 ? fr1 : 1e6;
      final nFix = fixedTurns > 0 ? fixedTurns : 16.0;
      final ae = max(coreAreaMm2, 1.0) * 1e-6; // mm^2 -> m^2
      nPrimaryCalc = (vinMin * dutyCycle) / (2 * fluxDensity * ae * fR1);
      nSecondary = nParallelSec;
      i1 = (effectiveLm > 0 && fR1 > 0) ? (nFix * vout) / (2 * effectiveLm * 2 * fR1) : 0.0;
      iPriPk = sqrt(pow((outCurrentPerSecondary * pi) / (2 * nFix), 2) + pow(i1, 2));
      iPriRms = iPriPk / sqrt(2);
      iLm = nFix > 0 ? iPriRms / turnsRatio : 0.0;

      // Calculated resonant capacitance (real) using fr: C = 1/((2*pi*fr)^2 * Lr)
      if (lrCalc > 0 && fr > 0) {
        crReal = 1 / (pow(2 * pi * fr, 2) * lrCalc);
      } else {
        crReal = 0.0;
      }

      // Calculate m_cal = (Lm_cal + Lr_calc) / Lr_calc
      if (lrCalc > 0) {
        mCal = (lmCalc + lrCalc) / lrCalc;
      } else {
        mCal = 0.0;
      }

      // Lm from current m and the resonant inductance Lr
      lmFromM = (m - 1) * lr;

      // Parse board capacitance for real resonance calculation
      double boardCapNf = double.tryParse(boardCapController.text) ?? 33.0;
      cBoard = boardCapNf * 1e-9;
      fReal = (lrCalc > 0 && cBoard > 0)
          ? 1 / (2 * pi * sqrt(lrCalc * cBoard)) / 1e6
          : 0.0;

      // Parse manual Lm/Lr/Cr inputs (µH and nF)
      double lmManualUh = double.tryParse(lmManualController.text) ?? (lmCalc * 1e6);
      double lrManualUh = double.tryParse(lrManualController.text) ?? (lrCalc * 1e6);
      double lm1 = lmManualUh * 1e-6;
      double lr1 = lrManualUh * 1e-6;

      // m1 = (Lm1 + Lr1) / Lr1
      if (lr1 > 0) {
        m1 = (lm1 + lr1) / lr1;
      } else {
        m1 = 0.0;
      }

      final c_r1 = double.tryParse(crManualController.text) ?? (crReal * 1e9);
      final c_r1_f = c_r1 * 1e-9;
      vCmax = (turnsRatio * vout) + (iPriPk * sqrt(lr1 > 0 && c_r1_f > 0 ? lr1 / c_r1_f : 0.0));
      vCmin = vinMin - (nFix * vout) - (iPriPk * sqrt(lr1 > 0 && c_r1_f > 0 ? lr1 / c_r1_f : 0.0));
      vCpKPK = vCmax - vCmin;
      vCrms = (fR1 > 0 && c_r1_f > 0) ? iPriRms / (2 * pi * fR1 * c_r1_f) : 0.0;

      // Load resistances for 100%, 75%, 50% load
      rl1 = (vout * vout) / power; // 100%
      rl2 = (vout * vout) / (power * 0.75); // 75%
      rl3 = (vout * vout) / (power * 0.5); // 50%

      // Reflected loads Rac = 8 * n^2 * R_load / pi^2
      rac1 = 8 * pow(turnsRatio, 2) * rl1 / (pow(pi, 2));
      rac2 = 8 * pow(turnsRatio, 2) * rl2 / (pow(pi, 2));
      rac3 = 8 * pow(turnsRatio, 2) * rl3 / (pow(pi, 2));

      // Parse manual Cr (nF) for Q calculations
      double crManualNf = double.tryParse(crManualController.text) ?? (crReal * 1e9);
      double cr1 = crManualNf * 1e-9;

      // Calculate C and L at target frequency (MHz)
      double targetMHz = double.tryParse(targetFreqController.text) ?? 3.0;
      double targetF = targetMHz * 1e6;
      if (targetF > 0 && qmax > 0 && racMin > 0) {
        cAtTarget = 1 / (2 * pi * targetF * qmax * racMin);
        lAtTarget = 1 / (pow(2 * pi * targetF, 2) * cAtTarget);
      } else {
        cAtTarget = 0.0;
        lAtTarget = 0.0;
      }

      // Quality factors Q1/Q2/Q3 using Q = sqrt(Lr/Cr) / Rac
      if (cr1 > 0) {
        double sqrtLc = sqrt(lr1 / cr1);
        q1 = rac1 > 0 ? sqrtLc / rac1 : 0.0;
        q2 = rac2 > 0 ? sqrtLc / rac2 : 0.0;
        q3 = rac3 > 0 ? sqrtLc / rac3 : 0.0;
      } else {
        q1 = q2 = q3 = 0.0;
      }

      kmax = mmax * 1.036;
      hasCalculated = true;
      showDetails = false; // start with compact summary
    });
  }

  void calculateSweep() {
    double startMHz = double.tryParse(sweepStartController.text) ?? 1.0;
    double endMHz = double.tryParse(sweepEndController.text) ?? 2.0;
    int points = int.tryParse(sweepPointsController.text) ?? 11;

    sweepFreqs.clear();
    sweepCrList.clear();
    sweepLrList.clear();

    if (points < 2) points = 2;
    double step = (endMHz - startMHz) / (points - 1);

    for (int i = 0; i < points; i++) {
      double fMHz = startMHz + step * i;
      double f = fMHz * 1e6;

      double crSweep = 0.0;
      double lrSweep = 0.0;

      if (racMin > 0 && qmax > 0 && f > 0) {
        crSweep = 1 / (2 * pi * f * qmax * racMin);
        lrSweep = 1 / (pow(2 * pi * f, 2) * crSweep);
      }

      sweepFreqs.add(fMHz);
      sweepCrList.add(crSweep);
      sweepLrList.add(lrSweep);
    }

    if (racMin > 0 && qmax > 0) {
      final fStart = startMHz * 1e6;
      final fEnd = endMHz * 1e6;
      if (fStart > 0) {
        cAtStart = 1 / (2 * pi * fStart * qmax * racMin);
        lAtStart = 1 / (pow(2 * pi * fStart, 2) * cAtStart);
      } else {
        cAtStart = 0.0;
        lAtStart = 0.0;
      }
      if (fEnd > 0) {
        cAtEnd = 1 / (2 * pi * fEnd * qmax * racMin);
        lAtEnd = 1 / (pow(2 * pi * fEnd, 2) * cAtEnd);
      } else {
        cAtEnd = 0.0;
        lAtEnd = 0.0;
      }
    } else {
      cAtStart = lAtStart = cAtEnd = lAtEnd = 0.0;
    }

    setState(() {});
  }

  LineChartBarData createGainCurve(
    double q,
    Color color,
  ) {
    final spots = <FlSpot>[];

    for (double fx = 0.01; fx <= 10; fx += 0.01) {
      final numerator = (fx * fx) * (m - 1);
      final a = (m * fx * fx) - 1;
      final b = (fx * fx) - 1;
      final denominator = sqrt(
        (a * a) +
        (fx * fx) *
        (b * b) *
        ((m - 1) * (m - 1)) *
        (q * q),
      );

      final gain = numerator / denominator;
      final x = log(fx) / ln10;
      spots.add(FlSpot(x, gain));
    }

    return LineChartBarData(
      spots: spots,
      isCurved: true,
      curveSmoothness: 0.22,
      color: color,
      barWidth: 3,
      isStrokeCapRound: true,
      dotData: FlDotData(show: false),
      belowBarData: BarAreaData(show: false),
    );
  }

  // Reusable graph + sweep section for both large and small screens
  Widget llcGraphSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 20),
        Text(
          "LLC Gain Graph",
          style: TextStyle(
            fontSize: 22,
            color: Colors.deepPurple,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            gainLegend(Colors.red, "Q = 0.1"),
            gainLegend(Colors.blue, "Q = 0.2"),
            gainLegend(Colors.orange, "Q = 0.4"),
            gainLegend(Colors.black, "Qmax = 0.5"),
          ],
        ),
        SizedBox(height: 12),
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("LLC Gain Equations", style: TextStyle(fontSize: 18, color: Colors.deepPurple, fontWeight: FontWeight.bold)),
              SizedBox(height: 12),
              Math.tex(r'K_{0.1}(f_x)=\frac{f_x^2(m-1)}{\sqrt{(mf_x^2-1)^2+f_x^2(f_x^2-1)^2(m-1)^2Q_{0}^2}}'),
              SizedBox(height: 8),
              Math.tex(r'K_{0.2}(f_x)=\frac{f_x^2(m-1)}{\sqrt{(mf_x^2-1)^2+f_x^2(f_x^2-1)^2(m-1)^2Q_{1}^2}}'),
              SizedBox(height: 8),
              Math.tex(r'K_{0.4}(f_x)=\frac{f_x^2(m-1)}{\sqrt{(mf_x^2-1)^2+f_x^2(f_x^2-1)^2(m-1)^2Q_{2}^2}}'),
              SizedBox(height: 8),
              Math.tex(r'K_{0.5}(f_x)=\frac{f_x^2(m-1)}{\sqrt{(mf_x^2-1)^2+f_x^2(f_x^2-1)^2(m-1)^2Q_{max}^2}}'),
              SizedBox(height: 12),
              SizedBox(
                height: 260,
                child: LineChart(
                  LineChartData(
                    minX: -2,
                    maxX: 1,
                    minY: 0,
                    maxY: 5,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: true,
                      drawHorizontalLine: true,
                      verticalInterval: 1,
                      horizontalInterval: 0.5,
                      getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade300, strokeWidth: 1),
                      getDrawingVerticalLine: (value) => FlLine(color: Colors.grey.shade300, strokeWidth: 1),
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: Border.all(color: Colors.grey.shade400, width: 1),
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      leftTitles: AxisTitles(
                        axisNameWidget: Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text('Gain K', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87)),
                        ),
                        axisNameSize: 16,
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          reservedSize: 40,
                          getTitlesWidget: (value, meta) => Text(value.toStringAsFixed(0), style: TextStyle(fontSize: 12, color: Colors.black87)),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        axisNameWidget: Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text('f_x (log scale)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87)),
                        ),
                        axisNameSize: 20,
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          reservedSize: 28,
                          getTitlesWidget: (value, meta) {
                            const labels = {
                              -2: '10⁻²',
                              -1: '10⁻¹',
                               0: '10⁰',
                               1: '10¹',
                            };
                            return Text(labels[value] ?? '', style: TextStyle(fontSize: 12, color: Colors.black87));
                          },
                        ),
                      ),
                    ),
                    lineTouchData: LineTouchData(
                      enabled: true,
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipItems: (touchedSpots) {
                          return touchedSpots.map((spot) {
                            final fxValue = pow(10, spot.x);
                            return LineTooltipItem(
                              '${spot.bar.color == Colors.red ? 'Q=0.1' : spot.bar.color == Colors.blue ? 'Q=0.2' : spot.bar.color == Colors.orange ? 'Q=0.4' : 'Q=0.5'}\n',
                              TextStyle(fontWeight: FontWeight.bold, color: spot.bar.color),
                              children: [
                                TextSpan(text: 'f_x=${fxValue.toStringAsFixed(2)}\n', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.normal)),
                                TextSpan(text: 'K=${spot.y.toStringAsFixed(2)}', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.normal)),
                              ],
                            );
                          }).toList();
                        },
                      ),
                    ),
                    lineBarsData: [
                      createGainCurve(0.1, Colors.red),
                      createGainCurve(0.2, Colors.blue),
                      createGainCurve(0.4, Colors.orange),
                      createGainCurve(0.5, Colors.black),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 20),
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text("Frequency Sweep (MHz)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kPrimaryColor)),
            SizedBox(height: 8),
            Row(children: [Expanded(child: inputField(sweepStartController, "Start (MHz)")), SizedBox(width: 8), Expanded(child: inputField(sweepEndController, "End (MHz)")), SizedBox(width: 8), Expanded(child: inputField(sweepPointsController, "Points"))]),
            SizedBox(height: 8),
            SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () { calculateLLC(); calculateSweep(); }, child: Padding(padding: EdgeInsets.all(10), child: Text('SWEEP FREQUENCY')))),
          ]),
        ),
        if (sweepFreqs.isNotEmpty) ...[
          SizedBox(height: 16),
          Text("Sweep Results", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kPrimaryColor)),
          SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: ListView.builder(
              itemCount: sweepFreqs.length,
              itemBuilder: (context, idx) {
                return Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      SizedBox(width: 80, child: Text("${sweepFreqs[idx].toStringAsFixed(3)} MHz")),
                      SizedBox(width: 140, child: Text("C = ${(sweepCrList[idx] * 1e9).toStringAsFixed(3)} nF")),
                      SizedBox(width: 140, child: Text("L = ${(sweepLrList[idx] * 1e6).toStringAsFixed(3)} µH")),
                    ],
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: Row(
              children: [
                Expanded(
                  child: LineChart(
                    LineChartData(
                      minX: sweepFreqs.first,
                      maxX: sweepFreqs.last,
                      minY: sweepCrList.reduce((a, b) => a < b ? a : b) * 1e9,
                      maxY: sweepCrList.reduce((a, b) => a > b ? a : b) * 1e9,
                      titlesData: FlTitlesData(show: true, bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)), leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true))),
                      lineBarsData: [
                        LineChartBarData(
                          spots: List.generate(sweepFreqs.length, (i) => FlSpot(sweepFreqs[i], sweepCrList[i] * 1e9)),
                          isCurved: false,
                          color: Colors.blue,
                          barWidth: 2,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: LineChart(
                    LineChartData(
                      minX: sweepFreqs.first,
                      maxX: sweepFreqs.last,
                      minY: sweepLrList.reduce((a, b) => a < b ? a : b) * 1e6,
                      maxY: sweepLrList.reduce((a, b) => a > b ? a : b) * 1e6,
                      titlesData: FlTitlesData(show: true, bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)), leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true))),
                      lineBarsData: [
                        LineChartBarData(
                          spots: List.generate(sweepFreqs.length, (i) => FlSpot(sweepFreqs[i], sweepLrList[i] * 1e6)),
                          isCurved: false,
                          color: Colors.orange,
                          barWidth: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLargeScreen = MediaQuery.of(context).size.width > 1200;

    return Scaffold(

      appBar: AppBar(
        title: Text("LLC Resonant Calculator"),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(

        child: Padding(

          padding: EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              isLargeScreen
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 1, child: llcInputCard()),
                        SizedBox(width: 16),
                        Expanded(flex: 1, child: llcResultAndKmaxPanel()),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        llcInputCard(),
                        SizedBox(height: 16),
                        llcResultAndKmaxPanel(),
                      ],
                    ),
              SizedBox(height: 20),
              equationsCard(),
              SizedBox(height: 20),
              if (hasCalculated) ...[
                compactSummary(vinMin, vinMax, mmax, mmin, qmax, resonantRatio, kmax, turnsRatio, hasCalculated, () {
                  setState(() {
                    showDetails = !showDetails;
                  });
                }, showDetails),
                SizedBox(height: 12),
                if (showDetails) ...[
                  llcGraphSection(),
                  SizedBox(height: 20),
                  llcResonantDetailCard(),
                  SizedBox(height: 20),
                  llcResonantComponentCard(),
                  SizedBox(height: 20),
                  llcTransformerCard(),
                  SizedBox(height: 20),
                  llcOutputVoltageCard(),
                ]
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)]),
                  child: Center(child: Text('Enter input values and press CALCULATE to see results', style: TextStyle(fontSize: 16, color: Colors.black54))),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget llcResonantDetailCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(kCardPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(kCardRadius),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            Text("Resonant Tank & Voltage Gain", style: kCardTitleStyle),
            SizedBox(height: kControlSpacing),
          Math.tex(r'K(f_x) = \frac{f_x^2 (m-1)}{\sqrt{(m f_x^2 - 1)^2 + f_x^2 (f_x^2 - 1)^2 (m-1)^2 Q^2}}', textStyle: TextStyle(fontSize: 14)),
          SizedBox(height: 10),
          Wrap(spacing: 12, runSpacing: 12, children: [
            SizedBox(width: 150, child: resultItem("Resonant Ratio", hasCalculated ? resonantRatio.toStringAsFixed(3) : "-")),
            SizedBox(width: 150, child: resultItem("C_r (nF)", hasCalculated ? (cr * 1e9).toStringAsFixed(3) : "-")),
            SizedBox(width: 150, child: resultItem("L_r (µH)", hasCalculated ? (lr * 1e6).toStringAsFixed(3) : "-")),
            SizedBox(width: 150, child: resultItem("C_real (nF)", hasCalculated ? (crReal * 1e9).toStringAsFixed(3) : "-")),
            SizedBox(width: 150, child: resultItem("f_real (MHz)", hasCalculated ? fReal.toStringAsFixed(3) : "-")),
            SizedBox(width: 150, child: resultItem("m_calc", hasCalculated ? mCal.toStringAsFixed(3) : "-")),
          ]),
          SizedBox(height: 14),
          Text("Output & Transformer Currents", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
          SizedBox(height: 10),
          Wrap(spacing: 12, runSpacing: 12, children: [
            SizedBox(width: 150, child: resultItem("P_out (W)", hasCalculated ? (double.tryParse(powerController.text) ?? 0).toStringAsFixed(0) : "-")),
            SizedBox(width: 150, child: resultItem("I_out (A)", hasCalculated ? outCurrent.toStringAsFixed(3) : "-")),
            SizedBox(width: 150, child: resultItem("I_out/sec (A)", hasCalculated ? outCurrentPerSecondary.toStringAsFixed(3) : "-")),
            SizedBox(width: 150, child: resultItem("I_p_pk (A)", hasCalculated ? iPriPk.toStringAsFixed(3) : "-")),
            SizedBox(width: 150, child: resultItem("I_p_rms (A)", hasCalculated ? iPriRms.toStringAsFixed(3) : "-")),
            SizedBox(width: 150, child: resultItem("I_sec_rms (A)", hasCalculated ? (outCurrentPerSecondary / sqrt(2)).toStringAsFixed(3) : "-")),
          ]),
          SizedBox(height: 14),
          Text("Primary / Secondary Turns", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
          SizedBox(height: 10),
          Wrap(spacing: 12, runSpacing: 12, children: [
            SizedBox(width: 150, child: resultItem("Turns n", hasCalculated ? turnsRatio.toStringAsFixed(3) : "-")),
            SizedBox(width: 150, child: resultItem("N_primary", hasCalculated ? nPrimaryCalc.toStringAsFixed(2) : "-")),
            SizedBox(width: 150, child: resultItem("Parallel sec.", hasCalculated ? nSecondary.toStringAsFixed(0) : "-")),
            SizedBox(width: 150, child: resultItem("N_sec est", hasCalculated ? nSecondary.toStringAsFixed(0) : "-")),
          ]),
          SizedBox(height: 14),
          Text("Resonant Capacitor Voltage Rating", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
          SizedBox(height: 10),
          Wrap(spacing: 12, runSpacing: 12, children: [
            SizedBox(width: 150, child: resultItem("V_Cmax", hasCalculated ? vCmax.toStringAsFixed(2) : "-")),
            SizedBox(width: 150, child: resultItem("V_Cmin", hasCalculated ? vCmin.toStringAsFixed(2) : "-")),
            SizedBox(width: 150, child: resultItem("V_C pk-pk", hasCalculated ? vCpKPK.toStringAsFixed(2) : "-")),
            SizedBox(width: 150, child: resultItem("V_C rms", hasCalculated ? vCrms.toStringAsFixed(2) : "-")),
          ]),
        ],
      ),
    );
  }

  Widget llcResonantComponentCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Resonant Component Values", style: TextStyle(fontSize: 18, color: kPrimaryColor, fontWeight: FontWeight.bold)),
          SizedBox(height: 14),
          Math.tex(r'R_{ac,min} = \frac{8 n^2 V_{out}^2}{\pi^2 P_o}'),
          SizedBox(height: 8),
          Math.tex(r'C_r = \frac{1}{2 \pi f_r Q_{max} R_{ac,min}}'),
          SizedBox(height: 8),
          Math.tex(r'L_r = \frac{1}{(2 \pi f_r)^2 C_r}'),
          SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              resultItem("R_ac_min", hasCalculated ? "${racMin.toStringAsFixed(3)} Ω" : "-"),
              resultItem("C_r", hasCalculated ? "${(cr * 1e9).toStringAsFixed(3)} nF" : "-"),
              resultItem("L_r", hasCalculated ? "${(lr * 1e6).toStringAsFixed(3)} µH" : "-"),
            ],
          ),
        ],
      ),
    );
  }

  Widget llcInputCard() {
    return Container(
      padding: EdgeInsets.all(kCardPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(kCardRadius),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            Text("LLC Input Parameters", style: kCardTitleStyle),
            SizedBox(height: kControlSpacing),
          inputField(vinController, "Vin (V)"),
          inputField(voutController, "Vout (V)"),
          inputField(powerController, "Power (W)"),
          inputField(freqController, "Freq (Hz)"),
          inputField(lpMeasController, "Lp (µH)"),
          inputField(llkController, "Llk (µH)"),
          inputField(boardCapController, "Board C (nF)"),
          inputField(qmaxController, "Qmax"),
          inputField(switchingFreqController, "Switching Freq (Hz)"),
          SizedBox(height: 16),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: calculateLLC, child: Padding(padding: EdgeInsets.all(12), child: Text("CALCULATE", style: TextStyle(fontSize: 16))))),
        ],
      ),
    );
  }

  Widget llcResultAndKmaxPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("LLC Results", style: TextStyle(fontSize: 18, color: kPrimaryColor, fontWeight: FontWeight.bold)),
              SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [resultItem("Vin Min", hasCalculated ? "${vinMin.toStringAsFixed(1)} V" : "-"), resultItem("Vin Max", hasCalculated ? "${vinMax.toStringAsFixed(1)} V" : "-")]),
              SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [resultItem("Mmax", hasCalculated ? mmax.toStringAsFixed(3) : "-"), resultItem("Mmin", hasCalculated ? mmin.toStringAsFixed(3) : "-")]),
              SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [resultItem("Qmax", hasCalculated ? qmax.toString() : "-"), resultItem("Turns (n)", hasCalculated ? turnsRatio.toStringAsFixed(3) : "-")]),
              SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [resultItem("Resonant Ratio", hasCalculated ? resonantRatio.toStringAsFixed(3) : "-"), resultItem("m_calc", hasCalculated ? mCal.toStringAsFixed(3) : "-")]),
            ],
          ),
        ),
        SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFFE3F2FD), Color(0xFFBBDEFB)]),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Color(0xFF1976D2), width: 1.5),
          ),
          child: Column(
            children: [
              Text("Kmax = ${hasCalculated ? kmax.toStringAsFixed(3) : '-'}", style: TextStyle(fontSize: 20, color: Color(0xFF1976D2), fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text("Kmax > Mmax", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
              SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), borderRadius: BorderRadius.circular(10)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text("✓ No tuning needed", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Color(0xFF2E7D32))),
                    SizedBox(height: 8),
                    Text("R_ac = ${hasCalculated ? racMin.toStringAsFixed(3) : '-'} Ω", style: TextStyle(fontSize: 13, color: Colors.black87)),
                    SizedBox(height: 4),
                    Text("C = ${hasCalculated ? (cr * 1e9).toStringAsFixed(2) : '-'} nF", style: TextStyle(fontSize: 13, color: Colors.black87)),
                    SizedBox(height: 4),
                    Text("L = ${hasCalculated ? (lr * 1e6).toStringAsFixed(2) : '-'} µH", style: TextStyle(fontSize: 13, color: Colors.black87)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget llcTransformerCard() {
    return Container(
      padding: EdgeInsets.all(kCardPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(kCardRadius),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            Text("Resonant Component Values", style: kCardTitleStyle),
            SizedBox(height: kControlSpacing),
          Math.tex(r'k = \sqrt{1 - \frac{L_{lk}}{L_p}}', textStyle: TextStyle(fontSize: 14)),
          SizedBox(height: 6),
          Math.tex(r'L_{m,calc} = k \cdot L_p', textStyle: TextStyle(fontSize: 14)),
          SizedBox(height: 6),
          Math.tex(r'L_{r1} = (1 - k) \cdot L_p', textStyle: TextStyle(fontSize: 14)),
          SizedBox(height: 6),
          Math.tex(r'C_{real} = \frac{1}{(2\pi f_r)^2 L_{r1}}', textStyle: TextStyle(fontSize: 14)),
          SizedBox(height: 6),
          Math.tex(r'f_{real} = \frac{1}{2\pi \sqrt{L_{r1} C_{board}}}', textStyle: TextStyle(fontSize: 14)),
          SizedBox(height: 18),
          Text("Transformer Design Inputs", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
          SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(width: 180, child: inputField(fixedTurnsController, "Fixed n")),
              SizedBox(width: 180, child: inputField(parallelSecController, "Parallel sec.")),
              SizedBox(width: 180, child: inputField(coreAreaController, "Core Ae (mm²)")),
              SizedBox(width: 180, child: inputField(fluxDensityController, "ΔB (T)")),
              SizedBox(width: 180, child: inputField(dutyCycleController, "Duty D")),
              SizedBox(width: 180, child: inputField(resonantF1Controller, "Resonant f1 (Hz)")),
            ],
          ),
          SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: calculateLLC,
              child: Padding(padding: EdgeInsets.all(12), child: Text("UPDATE TRANSFORMER", style: TextStyle(fontSize: 16))),
            ),
          ),
          SizedBox(height: 18),
          Text("Calculated Transformer Results", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
          SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(width: 160, child: resultItem("Lp_meas (µH)", hasCalculated ? (lpMeasured * 1e6).toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("Llk (µH)", hasCalculated ? (llk * 1e6).toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("k", hasCalculated ? kCoupling.toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("Lm_calc (µH)", hasCalculated ? (lmCalc * 1e6).toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("Lr1 (µH)", hasCalculated ? (lrCalc * 1e6).toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("C_real (nF)", hasCalculated ? (crReal * 1e9).toStringAsFixed(3) : "-")),
            ],
          ),
          SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(width: 160, child: resultItem("I_out (A)", hasCalculated ? outCurrent.toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("I_out/sec (A)", hasCalculated ? outCurrentPerSecondary.toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("N_primary", hasCalculated ? nPrimaryCalc.toStringAsFixed(2) : "-")),
              SizedBox(width: 160, child: resultItem("Fixed n", hasCalculated ? fixedTurns.toStringAsFixed(0) : "-")),
              SizedBox(width: 160, child: resultItem("Parallel sec.", hasCalculated ? nSecondary.toStringAsFixed(0) : "-")),
              SizedBox(width: 160, child: resultItem("I_pk (A)", hasCalculated ? iPriPk.toStringAsFixed(3) : "-")),
            ],
          ),
          SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(width: 160, child: resultItem("I_rms (A)", hasCalculated ? iPriRms.toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("I_Lm (A)", hasCalculated ? iLm.toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("V_Cmax", hasCalculated ? vCmax.toStringAsFixed(2) : "-")),
              SizedBox(width: 160, child: resultItem("V_Cmin", hasCalculated ? vCmin.toStringAsFixed(2) : "-")),
              SizedBox(width: 160, child: resultItem("V_C pk-pk", hasCalculated ? vCpKPK.toStringAsFixed(2) : "-")),
              SizedBox(width: 160, child: resultItem("V_C rms", hasCalculated ? vCrms.toStringAsFixed(2) : "-")),
            ],
          ),
          SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(width: 160, child: resultItem("C_board (nF)", hasCalculated ? (cBoard * 1e9).toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("f_real (MHz)", hasCalculated ? fReal.toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("Lm = m·Lr (µH)", hasCalculated ? (lmFromM * 1e6).toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("m_calc", hasCalculated ? mCal.toStringAsFixed(3) : "-")),
              SizedBox(width: 160, child: resultItem("m_manual", hasCalculated ? m.toStringAsFixed(3) : "-")),
            ],
          ),
        ],
      ),
    );
  }

  Widget llcOutputVoltageCard() {
    return Container(
      padding: EdgeInsets.all(kCardPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: Colors.deepPurple.shade50),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            Text("Transformer / Magnetics", style: kCardTitleStyle.copyWith(fontSize: 20)),
            SizedBox(height: kControlSpacing),
          Row(children: [Expanded(child: inputField(lmManualController, "Magnetizing Lm (µH)")), SizedBox(width: 12), Expanded(child: inputField(lrManualController, "Resonant Lr (µH)")), SizedBox(width: 12), Expanded(child: inputField(crManualController, "Resonant Cr (nF)"))]),
          SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            resultItem("m1", hasCalculated ? m1.toStringAsFixed(3) : "-"),
            resultItem("Lm1 (µH)", hasCalculated ? (double.tryParse(lmManualController.text) ?? 0.0).toStringAsFixed(3) : "-"),
            resultItem("Lr1 (µH)", hasCalculated ? (double.tryParse(lrManualController.text) ?? 0.0).toStringAsFixed(3) : "-"),
          ]),
          SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            resultItem("R_load 100% (Ω)", hasCalculated ? rl1.toStringAsFixed(3) : "-"),
            resultItem("R_ac1 (Ω)", hasCalculated ? rac1.toStringAsFixed(3) : "-"),
            resultItem("R_load 75% (Ω)", hasCalculated ? rl2.toStringAsFixed(3) : "-"),
          ]),
          SizedBox(height: 12),
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: calculateSweep, child: Padding(padding: EdgeInsets.all(12), child: Text('Update Sweep')))),
          SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            resultItem("R_ac2 (Ω)", hasCalculated ? rac2.toStringAsFixed(3) : "-"),
            resultItem("R_load 50% (Ω)", hasCalculated ? rl3.toStringAsFixed(3) : "-"),
            resultItem("R_ac3 (Ω)", hasCalculated ? rac3.toStringAsFixed(3) : "-"),
          ]),
          SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            resultItem("Q1", hasCalculated ? q1.toStringAsFixed(3) : "-"),
            resultItem("Q2", hasCalculated ? q2.toStringAsFixed(3) : "-"),
            resultItem("Q3", hasCalculated ? q3.toStringAsFixed(3) : "-"),
          ]),
          SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            resultItem("Manual m", hasCalculated ? m.toStringAsFixed(3) : "-"),
            resultItem("m1", hasCalculated ? m1.toStringAsFixed(3) : "-"),
            resultItem("Lm@m", hasCalculated ? (lmFromM * 1e6).toStringAsFixed(3) : "-"),
          ]),
          SizedBox(height: 12),
          Row(children: [
            Expanded(child: inputField(targetFreqController, "Target freq (MHz)")),
            SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("C@f (nF)", style: TextStyle(fontWeight: FontWeight.w600)), SizedBox(height: 6), Text(hasCalculated ? '${(cAtTarget*1e9).toStringAsFixed(4)} nF' : '-', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))])),
            SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text("L@f (µH)", style: TextStyle(fontWeight: FontWeight.w600)), SizedBox(height: 6), Text(hasCalculated ? '${(lAtTarget*1e6).toStringAsFixed(4)} µH' : '-', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))])),
          ]),
        ],
      ),
    );
  }
}

Widget inputField(
  TextEditingController controller,
  String label,
) {

  return Padding(
    padding: EdgeInsets.symmetric(vertical: 8),

    child: TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: TextStyle(fontSize: 16, color: Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        filled: true,
        fillColor: kInputFillColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(kCardRadius),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    ),
  );
}

Widget resultItem(
  String title,
  String value,
) {

  return Container(
    padding: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
    child: Column(
      children: [
        Text(title, style: kResultLabelStyle),
        SizedBox(height: 6),
        Text(value, style: kResultValueStyle),
      ],
    ),
  );
}

Widget equationsCard() {
  return Container(
    width: double.infinity,
    padding: EdgeInsets.all(kCardPadding),
    margin: EdgeInsets.symmetric(vertical: 8),
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: [Color.fromRGBO(10, 92, 201, 0.06), Colors.white]),
      borderRadius: BorderRadius.circular(kCardRadius),
      border: Border.all(color: Color.fromRGBO(10, 92, 201, 0.15)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Key Equations', style: kCardTitleStyle),
        SizedBox(height: 8),
        Math.tex(r'r_f = \frac{1}{2\pi\sqrt{L_r C_r}}', textStyle: TextStyle(fontSize: 14)),
        SizedBox(height: 6),
        Math.tex(r'C_r = \frac{1}{2\pi f_r Q_{max} R_{ac}}', textStyle: TextStyle(fontSize: 14)),
        SizedBox(height: 6),
        Math.tex(r'L_r = \frac{1}{(2\pi f_r)^2 C_r}', textStyle: TextStyle(fontSize: 14)),
        SizedBox(height: 6),
        Math.tex(r'm = \frac{L_m + L_r}{L_r}', textStyle: TextStyle(fontSize: 14)),
      ],
    ),
  );
}

Widget gainLegend(
  Color color,
  String text,
) {

  return Row(

    children: [

      Container(
        width: 40,
        height: 4,
        color: color,
      ),

      SizedBox(width: 10),

      Text(text),
    ],
  );
}

class ExtractedReportPage extends StatelessWidget {
  const ExtractedReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Extracted LLC Report'), backgroundColor: kPrimaryColor, foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Extracted LLC Resonant Converter Notes', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: kPrimaryColor)),
            SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(18),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  sectionTitle('Step 4 — Voltage Gain Verification'),
                  sectionText('Kmax = 1.091 is greater than Mmax = 1.053. No need for tuning the m value.'),
                  sectionText('Gain formulas:'),
                  preText('K0.1(fx) = f_x^2*(m-1) / sqrt( (m*f_x^2 -1)^2 + f_x^2*(f_x^2 -1)^2*(m-1)^2 * Q_0^2 )\nK0.2(fx) = ...\nK0.4(fx) = ...\nK0.5(fx) = ...'),
                  SizedBox(height: 16),
                  sectionTitle('Step 5 — Resonant Component Calculations'),
                  sectionText('R_ac_min = 10.808 Ω'),
                  sectionText('Resonant Capacitor C_r = 29.452 nF'),
                  sectionText('Resonant Inductor L_r = 0.86 μH'),
                  SizedBox(height: 16),
                  sectionTitle('Transformer / Magnetics'),
                  sectionText('Measured Lp = 1.759 μH'),
                  sectionText('Primary leakage Llk = 0.81 μH'),
                  sectionText('Coupling k = 0.735'),
                  sectionText('Lm_calc = 1.292 μH'),
                  sectionText('Lr1 = 0.467 μH'),
                  sectionText('Cr_real = 54.242 nF'),
                  sectionText('f_real = 1.282 MHz'),
                  sectionText('m_cal = 3.767'),
                  SizedBox(height: 16),
                  sectionTitle('Sweep examples'),
                  sectionText('Sweep 1 MHz → 2 MHz: C = 14.726 nF, L = 0.43 μH'),
                  sectionText('Sweep 1 MHz → 3 MHz: C = 9.817 nF, L = 0.287 μH'),
                  SizedBox(height: 16),
                  sectionTitle('Output voltage example'),
                  sectionText('Lm1 = 1.86 μH, Lr1 = 1 μH, Cr1 = 44 nF'),
                  sectionText('m1 = 2.86'),
                  SizedBox(height: 16),
                  sectionTitle('Load and Q values'),
                  sectionText('R_l1 = 0.048 Ω (100% load) → R_ac1 = 10.808 Ω'),
                  sectionText('R_l2 = 0.064 Ω (75% load) → R_ac2 = 14.41 Ω'),
                  sectionText('R_l3 = 0.096 Ω (50% load)'),
                  sectionText('Q1 = 0.441, Q2 = 0.331, Q3 = 0.221'),
                  SizedBox(height: 16),
                  sectionTitle('Transformer currents & turns'),
                  sectionText('Vin_min = 380 V, D_max = 0.5, n ≈ 16, Vout = 12 V'),
                  sectionText('Per-secondary I_out1 = 62.5 A'),
                  sectionText('I_spk ≈ 98.125 A'),
                  sectionText('I_rms ≈ 49.063 A'),
                  SizedBox(height: 16),
                  sectionTitle('Capacitor selection'),
                  sectionText('Selected Cr part: GRM32D5C2J123FWA1L'),
                  sectionText('Capacitance: 0.012 uF, Voltage rating: 630 VDC, Dielectric: C0G (NP0), Tolerance: 1%'),
                  SizedBox(height: 16),
                  Text('Notes: This report is generated from the scanned pages and should be checked against the original document for exact values.', style: TextStyle(fontSize: 13, color: Colors.black54)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget sectionTitle(String text) => Text(text, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kPrimaryColor));
  Widget sectionText(String text) => Padding(padding: EdgeInsets.only(top: 6), child: Text(text, style: TextStyle(fontSize: 15, height: 1.45)));
  Widget preText(String text) => Container(
        width: double.infinity,
        margin: EdgeInsets.only(top: 8),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(color: Color(0xFFF3F7FB), borderRadius: BorderRadius.circular(10)),
        child: Text(text, style: TextStyle(fontSize: 14, fontFamily: 'Courier', height: 1.4)),
      );
}

class LLCReportPage extends StatefulWidget {
  final List<Map<String, double>> table;
  final double vout;
  final double power;

  const LLCReportPage({super.key, required this.table, required this.vout, required this.power});

  @override
  State<LLCReportPage> createState() => _LLCReportPageState();
}

class _LLCReportPageState extends State<LLCReportPage> {
  bool isSaving = false;

  Future<void> _saveCsvToFile() async {
    if (mounted) setState(() => isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final content = StringBuffer();
      content.writeln('freq_MHz,C_nF,L_uH');
      for (var r in widget.table) {
        content.writeln('${r['f_mhz']!.toStringAsFixed(6)},${(r['c_f']! * 1e9).toStringAsFixed(9)},${(r['l_h']! * 1e6).toStringAsFixed(9)}');
      }
      await saveTextFile('llc_extended_report.csv', content.toString());
      messenger.showSnackBar(SnackBar(content: Text('Saved report to llc_extended_report.csv')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Failed to save report: $e')));
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> _saveXlsx() async {
    if (mounted) setState(() => isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await xlsx_export.saveTableAsXlsx(widget.table, 'llc_extended_report.xlsx');
      messenger.showSnackBar(SnackBar(content: Text('Saved XLSX to llc_extended_report.xlsx')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Failed to save XLSX: $e')));
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('LLC Extended Report'), backgroundColor: kPrimaryColor, foregroundColor: Colors.white),
      body: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Extended sweep: C (nF) and L (µH)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: widget.table.length,
                itemBuilder: (context, i) {
                  final row = widget.table[i];
                  return ListTile(
                    dense: true,
                    title: Text('${row['f_mhz']!.toStringAsFixed(3)} MHz'),
                    subtitle: Text('C=${(row['c_f']! * 1e9).toStringAsFixed(6)} nF  L=${(row['l_h']! * 1e6).toStringAsFixed(6)} µH'),
                  );
                },
              ),
            ),
            SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  StringBuffer sb = StringBuffer();
                  sb.writeln('freq_MHz,C_nF,L_uH');
                  for (var r in widget.table) {
                    sb.writeln('${r['f_mhz']!.toStringAsFixed(6)},${(r['c_f']! * 1e9).toStringAsFixed(9)},${(r['l_h']! * 1e6).toStringAsFixed(9)}');
                  }
                  Clipboard.setData(ClipboardData(text: sb.toString()));
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Extended report CSV copied to clipboard')));
                },
                child: Padding(padding: EdgeInsets.all(12), child: Text('Export Report CSV')),
              ),
            ),
            SizedBox(height:8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isSaving ? null : _saveCsvToFile,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: isSaving ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                      SizedBox(width: 12),
                      Text('Saving...'),
                    ],
                  ) : Text('Save Report CSV to file'),
                ),
              ),
            ),
            SizedBox(height:8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isSaving ? null : _saveXlsx,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: isSaving ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
                      SizedBox(width: 12),
                      Text('Saving...'),
                    ],
                  ) : Text('Save Report XLSX'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget compactSummary(
  double vinMin,
  double vinMax,
  double mmax,
  double mmin,
  double qmax,
  double resonantRatio,
  double kmax,
  double turnsRatio,
  bool hasCalculated,
  VoidCallback onToggle,
  bool showDetails,
) {
  return Container(
    width: double.infinity,
    padding: EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)]),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kPrimaryColor)),
            ElevatedButton(
              onPressed: onToggle,
              child: Text(showDetails ? 'Hide Details' : 'Show Details'),
            ),
          ],
        ),
        SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Column(children: [Text('Vin Min', style: TextStyle(color: Colors.grey[700])), SizedBox(height: 6), Text(hasCalculated ? '${vinMin.toStringAsFixed(1)} V' : '-', style: TextStyle(color: Colors.green[800], fontWeight: FontWeight.bold))]),
            Column(children: [Text('Mmax', style: TextStyle(color: Colors.grey[700])), SizedBox(height: 6), Text(hasCalculated ? mmax.toStringAsFixed(3) : '-', style: TextStyle(color: Colors.green[800], fontWeight: FontWeight.bold))]),
            Column(children: [Text('Qmax', style: TextStyle(color: Colors.grey[700])), SizedBox(height: 6), Text(hasCalculated ? qmax.toStringAsFixed(3) : '-', style: TextStyle(color: Colors.green[800], fontWeight: FontWeight.bold))]),
            Column(children: [Text('Kmax', style: TextStyle(color: Colors.grey[700])), SizedBox(height: 6), Text(hasCalculated ? kmax.toStringAsFixed(3) : '-', style: TextStyle(color: Colors.green[800], fontWeight: FontWeight.bold))]),
            Column(children: [Text('Turns n', style: TextStyle(color: Colors.grey[700])), SizedBox(height: 6), Text(hasCalculated ? turnsRatio.toStringAsFixed(3) : '-', style: TextStyle(color: Colors.green[800], fontWeight: FontWeight.bold))]),
          ],
        ),
      ],
    ),
  );
}