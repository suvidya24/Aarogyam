import 'package:aarogyam/models/diet_wellness_plan.dart';
import 'package:aarogyam/models/prescription_model.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class PdfGenerator {
  static Future<Uint8List> generateDietPlanPdf(DietWellnessPlan plan) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            _buildHeader('Diet & Wellness Plan'),
            pw.SizedBox(height: 20),
            _buildPatientDoctorInfo(
              patientName: plan.patientName.isNotEmpty ? plan.patientName : 'Unknown Patient',
              doctorName: plan.doctorName.isNotEmpty ? plan.doctorName : 'Doctor',
              date: DateFormat('dd MMM yyyy').format(plan.startDate),
              additionalInfo: 'Duration: ${DateFormat('dd MMM').format(plan.startDate)} - ${DateFormat('dd MMM').format(plan.endDate)}',
            ),
            pw.SizedBox(height: 20),
            pw.Text('Meal Plan', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.teal800)),
            pw.Divider(),
            pw.SizedBox(height: 10),
            if (plan.breakfast.isNotEmpty) _buildSection('Breakfast', plan.breakfast),
            if (plan.lunch.isNotEmpty) _buildSection('Lunch', plan.lunch),
            if (plan.snack.isNotEmpty) _buildSection('Evening Snack', plan.snack),
            if (plan.dinner.isNotEmpty) _buildSection('Dinner', plan.dinner),
            if (plan.waterIntake.isNotEmpty) _buildSection('Water Intake', plan.waterIntake),
            if (plan.calories != null && plan.calories!.isNotEmpty) _buildSection('Calories', plan.calories!),
            if (plan.specialInstructions.isNotEmpty) ...[
              pw.SizedBox(height: 10),
              pw.Text('Special Instructions', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.orange800)),
              pw.SizedBox(height: 5),
              pw.Text(plan.specialInstructions, style: const pw.TextStyle(fontSize: 12, color: PdfColors.black)),
            ],
            if (plan.doctorNotes.isNotEmpty) ...[
              pw.SizedBox(height: 10),
              pw.Text('Doctor Remarks', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.teal800)),
              pw.SizedBox(height: 5),
              pw.Text(plan.doctorNotes, style: const pw.TextStyle(fontSize: 12, color: PdfColors.black)),
            ],
            if (plan.followUpDate != null) ...[
              pw.SizedBox(height: 20),
              pw.Text('Follow-up Date: ${DateFormat('dd MMM yyyy').format(plan.followUpDate!)}', 
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            ],
          ];
        },
        footer: (pw.Context context) => _buildFooter(),
      ),
    );

    return pdf.save();
  }

  static Future<Uint8List> generatePrescriptionPdf(PrescriptionModel prescription) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            _buildHeader('Medical Prescription'),
            pw.SizedBox(height: 20),
            _buildPatientDoctorInfo(
              patientName: prescription.patientName,
              doctorName: prescription.doctorName,
              date: DateFormat('dd MMM yyyy').format(prescription.createdAt),
              additionalInfo: 'Prescription ID: ${prescription.prescriptionId.length > 8 ? prescription.prescriptionId.substring(0, 8) : prescription.prescriptionId}',
            ),
            pw.SizedBox(height: 20),
            pw.Text('Medicines & Instructions', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.teal800)),
            pw.Divider(),
            pw.SizedBox(height: 10),
            if (prescription.medicines.isNotEmpty) 
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.teal50),
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Medicine Name', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Dosage', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Frequency', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Duration', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Instructions', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11))),
                    ],
                  ),
                  ...prescription.medicines.map((m) {
                    return pw.TableRow(
                      children: [
                        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(m.name, style: const pw.TextStyle(fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(m.dosage, style: const pw.TextStyle(fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text([if (m.morning) 'M', if (m.afternoon) 'A', if (m.night) 'N'].join('-'), style: const pw.TextStyle(fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('${m.days} days', style: const pw.TextStyle(fontSize: 10))),
                        pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(m.notes ?? '', style: const pw.TextStyle(fontSize: 10))),
                      ],
                    );
                  }),
                ],
              )
            else 
               pw.Text('No medicines prescribed', style: const pw.TextStyle(color: PdfColors.grey)),
               
            pw.SizedBox(height: 20),
            if (prescription.notes.isNotEmpty) ...[
              pw.Text('Clinical Notes', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.teal800)),
              pw.SizedBox(height: 5),
              pw.Text(prescription.notes, style: const pw.TextStyle(fontSize: 12, color: PdfColors.black)),
            ],
            pw.SizedBox(height: 40),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Container(
                      width: 100,
                      decoration: const pw.BoxDecoration(
                        border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1)),
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text('Dr. ${prescription.doctorName}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                    pw.Text('Signature', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
                  ],
                ),
              ],
            ),
          ];
        },
        footer: (pw.Context context) => _buildFooter(),
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildHeader(String title) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('AAROGYAM', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.teal)),
                pw.Text('Smart AI Health Assistant', style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey600)),
              ],
            ),
            pw.Text(title, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.teal800)),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Divider(color: PdfColors.teal, thickness: 2),
      ],
    );
  }

  static pw.Widget _buildPatientDoctorInfo({
    required String patientName,
    required String doctorName,
    required String date,
    required String additionalInfo,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Prepared For:', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
            pw.Text(patientName, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 5),
            pw.Text('Prepared By:', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
            pw.Text('Dr. $doctorName', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('Date:', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
            pw.Text(date, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 5),
            pw.Text(additionalInfo, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildSection(String title, String content) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 12),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.teal700)),
          pw.SizedBox(height: 4),
          pw.Text(content, style: const pw.TextStyle(fontSize: 12, color: PdfColors.black)),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter() {
    return pw.Column(
      children: [
        pw.Divider(color: PdfColors.grey300),
        pw.SizedBox(height: 5),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Generated by Aarogyam Smart AI Health Assistant', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey)),
            pw.Text('Generated on ${DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey)),
          ],
        ),
      ],
    );
  }
}
