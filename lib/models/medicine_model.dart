class MedicineModel {
  String name;
  String dosage;
  bool morning;
  bool afternoon;
  bool night;
  int days;
  String? notes;

  MedicineModel({
    required this.name,
    required this.dosage,
    this.morning = false,
    this.afternoon = false,
    this.night = false,
    required this.days,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'dosage': dosage,
      'morning': morning,
      'afternoon': afternoon,
      'night': night,
      'days': days,
      'notes': notes,
    };
  }

  factory MedicineModel.fromMap(Map<String, dynamic> map) {
    return MedicineModel(
      name: map['name'] ?? '',
      dosage: map['dosage'] ?? '',
      morning: map['morning'] == true,
      afternoon: map['afternoon'] == true,
      night: map['night'] == true,
      days: map['days'] ?? 0,
      notes: map['notes'],
    );
  }
}