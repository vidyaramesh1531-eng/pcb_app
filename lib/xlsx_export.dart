import 'package:excel/excel.dart';
import 'file_saver.dart';

Future<String> saveTableAsXlsx(List<Map<String,double>> table, String filename) async {
  var excel = Excel.createExcel();
  Sheet sheet = excel['Sheet1'];
  sheet.appendRow(['freq_MHz','C_nF','L_uH']);
  for (var r in table) {
    sheet.appendRow([
      r['f_mhz'],
      (r['c_f']! * 1e9),
      (r['l_h']! * 1e6),
    ]);
  }
  var fileBytes = excel.encode();
  if (fileBytes == null) throw Exception('Failed to encode xlsx');
  return saveBytesFile(filename, fileBytes);
}
