import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class DrugDatabaseHelper {
  static Database? _database;
  static const String _dbName = 'shafy_drugs_v2.db'; // تغيير الاسم لضمان إعادة الاستيراد النظيف
  static const int _dbVersion = 1; 
  static const String _tableDrugs = 'drugs';
  static const String _tableRadiology = 'radiology';
  static const String _tableLabs = 'lab_tests';

  // Web in-memory storage
  static List<Map<String, dynamic>> _webDrugs = [];
  static List<Map<String, dynamic>> _webRadiology = [];
  static List<Map<String, dynamic>> _webLabs = [];

  static Future<Database> get database async {
    if (kIsWeb) {
      throw UnsupportedError('sqflite database is not supported on Web.');
    }
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: (db, version) async {
        // 1. Drugs Table
        await db.execute('''
          CREATE TABLE $_tableDrugs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name_en TEXT,
            name_ar TEXT,
            scientific_name TEXT,
            manufacturer TEXT,
            drug_class TEXT,
            route TEXT,
            price REAL
          )
        ''');
        await db.execute('CREATE INDEX idx_drug_name_en ON $_tableDrugs (name_en)');

        // 2. Radiology Table
        await db.execute('''
          CREATE TABLE $_tableRadiology (
            id TEXT PRIMARY KEY,
            category TEXT,
            name TEXT
          )
        ''');
        await db.execute('CREATE INDEX idx_rad_name ON $_tableRadiology (name)');

        // 3. Lab Tests Table
        await db.execute('''
          CREATE TABLE $_tableLabs (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT
          )
        ''');
        await db.execute('CREATE INDEX idx_lab_name ON $_tableLabs (name)');
      },
    );
  }

  static final List<String> _labTestsList = [
    '(Dcp) decarboxy prothrombin', '11-Deoxy Cortisol', '17 Alpha OH Progesterone', '17-Ketosteroid, Urine',
    '5H.I.A.A.in 24 hrs urine', 'ABO Grouping', 'ACE', 'Acid phosphatase prostatic', 'Acid phosphatase Total (ACD)',
    'ACTH am / pm', 'Activated Protein C-Resistance (APCR)', 'Adenosine Deaminase (ADA)', 'Adenovirus ab',
    'ADH', 'Adrenal Cortical Ab.', 'Adrenaline (Epinephrine) in blood / urine', 'AFP',
    'Albumin (Serum, 24hrs urine, CSF, Albumin / Creatinine Ratio)', 'Aldolase / Aldosterone in serum',
    'ALPHA 1 ANTI TRYPSIN', 'AMA (M2)', 'Ammonia', 'Amylase (Serum, 24 hrs urine)', 'ANA / ANCA (Cytoplasmic & Perinuclear)',
    'Anti C.C.P. Antibodies', 'Anti DNA and Titre', 'Anti Endomysial / Anti Insulin / Anti Islet cell Ab',
    'Anti Mullerian Hormone (AMH)', 'Anti Sperm Ab (Serum / Seminal fluid)', 'Anti Thyroid / Anti Thyroglobulin / Anti TPO Ab',
    'Anti Cardiolipin IgG & IgM (ACL)', 'Antithrombin III', 'ASCA / ASMA / ASOT', 'B2 Microglobulin (Serum & Urine)',
    'Beta Subunit HCG (Qualitative & Quantitative)', 'Bilirubin Direct & Total', 'Blood Culture & Sensitivity',
    'Blood Film For Malaria / Microfilaria', 'Blood Gases (Acid Base)', 'Blood Grouping (ABO & Rh)', 'Blood Urea / BUN',
    'Bone Marrow Aspiration & Biopsy', 'Brucella Antibody (IgG & IgM)', 'C3 / C4 / C1 Esterase Inhibitor',
    'CA 19-9 / CA 125 / CA 15-3', 'Calcitonin / Calcium (Serum & 24 hrs urine)', 'Cardio CRP / CRP (Qualitative & Quantitative)',
    'CD Markers (CD 3, CD 4, CD 8, CD 19, CD 20, CD 34, CD 45, CD 56...)', 'CEA / Ceruloplasmin',
    'Cholesterol Total / HDL / LDL / Triglycerides', 'CK - MB / CPK- total', 'CMV IgG & IgM / CMV DNA by PCR',
    'Complete Blood Picture (CBC)', 'Coomb\'s Test (Direct & Indirect)', 'Cortisol (24 hrs, am, pm)', 'C-Peptide (Fasting & 2hrs)',
    'Creatinine Serum / Creatinine Clearance / 24 hrs Urine', 'CSF Chemistry, Culture & Examination', 'D-Dimer',
    'DHEA-S / DHT', 'EBV IgG & IgM', 'ESR / Estimated-GFR (e-GFR)', 'Estradiol-E2 / Estrogen (Er Receptors)',
    'Fasting Blood Sugar / Glucose After 2 hrs / HbA1c', 'Ferritin / Serum Iron / TIBC', 'Fibrinogen / FDPs in Plasma',
    'Folic Acid / Folate RBCs', 'Free T3 / Free T4 / TSH', 'FSH / LH / Prolactin / Progesterone', 'G6PD (Qualitative & Quantitative)',
    'Gamma GT / Gastrin', 'HAV / HBV / HCV / HDV / HEV Serology & PCR', 'Helicobacter Pylori (Ab, Ag in Stool)',
    'HIV Ab & Western Blot', 'HLA Class I & Class II Typing', 'HOMA-IR INDEX', 'HSV I & II (IgG & IgM)',
    'IgA / IgD / IgE / IgG / IgM quantitative', 'Immunohistochemistry Panels', 'Insulin (Fasting, 1 hr, 2 hr)',
    'Karyotyping / Genetic Profiles', 'LDH / Lipase / Total Lipids', 'Lithium / Lead / Copper / Zinc / Magnesium',
    'Lupus Anticoagulant', 'Occult Blood In Stool', 'PAP Smear / Cytological Examination', 'Parathyroid Hormone (PTH)',
    'Platelet Count / Reticulocytic Count / WBCs', 'Protein Total / Protein Electrophoresis / Protein C & S',
    'Prothrombin Time (PT) / PTT / Thrombin Time', 'PSA (Total & Free)', 'RF (Qualitative & Quantitative) / Rose-Waaler',
    'Rubella IgG & IgM / Toxoplasmosis IgG & IgM', 'Semen Analysis & Culture', 'SGPT / SGOT', 'Stool Analysis & Culture',
    'Stone Analysis', 'T.B. Examination, Culture & PCR', 'Troponine I Ultra', 'Urine Analysis & Culture',
    'Vit. B12 / Vit D 25 Hydroxy', 'Widal Test / VDRL / TPHA'
  ];

  static final List<Map<String, String>> _radiologyList = [
    {'id': 'ultrasound_pelvis_rectal', 'category': 'ultrasound', 'name': 'الحوض عن طريق فتحة الشرج'},
    {'id': 'ultrasound_pelvis_vaginal', 'category': 'ultrasound', 'name': 'الحوض عن طريق المهبل'},
    {'id': 'ultrasound_pregnancy', 'category': 'ultrasound', 'name': 'الحمل'},
    {'id': 'ultrasound_3d_4d', 'category': 'ultrasound', 'name': 'ثلاثية أو رباعية الأبعاد بالموجات الصوتية'},
    {'id': 'ultrasound_breast', 'category': 'ultrasound', 'name': 'الثدي'},
    {'id': 'ultrasound_thyroid', 'category': 'ultrasound', 'name': 'الغدة الدرقية'},
    {'id': 'ultrasound_neck', 'category': 'ultrasound', 'name': 'الرقبة'},
    {'id': 'ultrasound_abdomen', 'category': 'ultrasound', 'name': 'البطن'},
    {'id': 'ultrasound_pelvis', 'category': 'ultrasound', 'name': 'الحوض'},
    {'id': 'ultrasound_abdomen_pelvis', 'category': 'ultrasound', 'name': 'البطن والحوض'},
    {'id': 'ultrasound_brain', 'category': 'ultrasound', 'name': 'المخ'},
    {'id': 'ultrasound_eyes', 'category': 'ultrasound', 'name': 'موجات صوتية على العينين'},
    {'id': 'ultrasound_pediatric_heart', 'category': 'ultrasound', 'name': 'موجات صوتية على القلب (أطفال)'},
    {'id': 'ultrasound_musculoskeletal', 'category': 'ultrasound', 'name': 'أي جزء من أجزاء الجهاز الحركي'},
    {'id': 'ultrasound_color_doppler_heart', 'category': 'ultrasound', 'name': 'دوبلر ملون على القلب'},
    {'id': 'doppler_limb_arteries_single', 'category': 'doppler', 'name': 'شرايين الأطراف طرف واحد'},
    {'id': 'doppler_limb_veins_single', 'category': 'doppler', 'name': 'أوردة الأطراف طرف واحد'},
    {'id': 'doppler_neck_vessels', 'category': 'doppler', 'name': 'الأوعية الدموية للرقبة'},
    {'id': 'doppler_carotid', 'category': 'doppler', 'name': 'الشرايين السباتية'},
    {'id': 'doppler_renal_vessels', 'category': 'doppler', 'name': 'الأوعية الدموية للكلى'},
    {'id': 'doppler_eyes', 'category': 'doppler', 'name': 'العينان'},
    {'id': 'doppler_liver_portal_vein', 'category': 'doppler', 'name': 'الكبد والوريد البابي'},
    {'id': 'doppler_intestinal_vessels', 'category': 'doppler', 'name': 'الأوعية الدموية للأمعاء'},
    {'id': 'doppler_penis', 'category': 'doppler', 'name': 'القضيب'},
    {'id': 'doppler_pelvis', 'category': 'doppler', 'name': 'الحوض'},
    {'id': 'doppler_testicles', 'category': 'doppler', 'name': 'الخصيتان'},
    {'id': 'doppler_pregnancy', 'category': 'doppler', 'name': 'الحمل'},
    {'id': 'xray_hand_two_views', 'category': 'digital_xray', 'name': 'اليد وضعين'},
    {'id': 'xray_wrist_two_views', 'category': 'digital_xray', 'name': 'الرسغ وضعين'},
    {'id': 'xray_bone_age_wrist', 'category': 'digital_xray', 'name': 'أشعة عادية لتحديد العمر عن طريق الرسغ'},
    {'id': 'xray_forearm_two_views', 'category': 'digital_xray', 'name': 'الساعد وضعين'},
    {'id': 'xray_elbow_two_views', 'category': 'digital_xray', 'name': 'الكوع وضعين'},
    {'id': 'xray_humerus_two_views', 'category': 'digital_xray', 'name': 'العضد وضعين'},
    {'id': 'xray_clavicle_one_view', 'category': 'digital_xray', 'name': 'الترقوة وضع واحد'},
    {'id': 'xray_shoulder_one_view', 'category': 'digital_xray', 'name': 'الكتف وضع واحد'},
    {'id': 'xray_ribs_two_views', 'category': 'digital_xray', 'name': 'الضلوع وضعين'},
    {'id': 'xray_sternum_two_views', 'category': 'digital_xray', 'name': 'عظمة القص وضعين'},
    {'id': 'xray_sacroiliac_two_views', 'category': 'digital_xray', 'name': 'المفصل العجزي وضعين'},
    {'id': 'xray_cervical_spine_two_views', 'category': 'digital_xray', 'name': 'الفقرات العنقية وضعين'},
    {'id': 'xray_thoracic_spine_two_views', 'category': 'digital_xray', 'name': 'الفقرات الصدرية وضعين'},
    {'id': 'xray_thoracolumbar_spine', 'category': 'digital_xray', 'name': 'الفقرات الصدرية قطنية'},
    {'id': 'xray_lumbar_spine_two_views', 'category': 'digital_xray', 'name': 'الفقرات القطنية وضعين'},
    {'id': 'xray_pelvis', 'category': 'digital_xray', 'name': 'الحوض'},
    {'id': 'xray_hip_one_view', 'category': 'digital_xray', 'name': 'مفصل الفخذ وضع واحد'},
    {'id': 'xray_femur_two_views', 'category': 'digital_xray', 'name': 'الفخذ وضعين'},
    {'id': 'xray_knee_two_views', 'category': 'digital_xray', 'name': 'الركبة وضعين'},
    {'id': 'xray_leg_two_views', 'category': 'digital_xray', 'name': 'الساق وضعين'},
    {'id': 'xray_ankle_two_views', 'category': 'digital_xray', 'name': 'الكاحل وضعين'},
    {'id': 'xray_foot_two_views', 'category': 'digital_xray', 'name': 'القدم وضعين'},
    {'id': 'xray_calcaneus_one_view', 'category': 'digital_xray', 'name': 'الكعبين وضع واحد'},
    {'id': 'xray_skull_two_views', 'category': 'digital_xray', 'name': 'الجمجمة وضعين'},
    {'id': 'xray_temporomandibular_joints', 'category': 'digital_xray', 'name': 'مفاصل الفك'},
    {'id': 'xray_salivary_gland', 'category': 'digital_xray', 'name': 'الغدة اللعابية'},
    {'id': 'xray_abdomen', 'category': 'digital_xray', 'name': 'أشعة عادية على البطن'},
    {'id': 'xray_chest_one_view', 'category': 'digital_xray', 'name': 'الصدر وضع واحد'},
    {'id': 'xray_sinuses_one_view', 'category': 'digital_xray', 'name': 'الجيوب الأنفية وضع واحد'},
    {'id': 'xray_mastoid', 'category': 'digital_xray', 'name': 'النتوء الحلمي'},
    {'id': 'xray_larynx_one_view', 'category': 'digital_xray', 'name': 'الحنجرة وضع واحد'},
    {'id': 'xray_nose', 'category': 'digital_xray', 'name': 'عام الأنف'},
    {'id': 'xray_additional_view', 'category': 'digital_xray', 'name': 'أي وضع إضافي'},
    {'id': 'xray_urinary_tract', 'category': 'digital_xray', 'name': 'أشعة عادية على المسالك'},
    {'id': 'contrast_urinary_tract', 'category': 'contrast_xray', 'name': 'أشعة بالصبغة على المسالك البولية'},
    {'id': 'contrast_urinary_bladder', 'category': 'contrast_xray', 'name': 'أشعة صاعدة على المثانة'},
    {'id': 'contrast_penis', 'category': 'contrast_xray', 'name': 'أشعة بالصبغة على القضيب'},
    {'id': 'contrast_uterus_fallopian_tubes', 'category': 'contrast_xray', 'name': 'أشعة بالصبغة على الرحم والأنابيب'},
    {'id': 'barium_esophagus', 'category': 'contrast_xray', 'name': 'بالباريوم على المريء (شاملة)'},
    {'id': 'barium_stomach', 'category': 'contrast_xray', 'name': 'بالباريوم على المعدة (شاملة)'},
    {'id': 'barium_colon', 'category': 'contrast_xray', 'name': 'بالباريوم على القولون (شاملة)'},
    {'id': 'barium_stomach_small_intestine', 'category': 'contrast_xray', 'name': 'أشعة بالباريوم على المعدة والأمعاء الدقيقة'},
    {'id': 'gastrografin_esophagus', 'category': 'contrast_xray', 'name': 'جاستروجرافين على المريء'},
    {'id': 'gastrografin_stomach', 'category': 'contrast_xray', 'name': 'جاستروجرافين على المعدة'},
    {'id': 'gastrografin_colon', 'category': 'contrast_xray', 'name': 'جاستروجرافين على القولون'},
    {'id': 'gastrografin_stomach_small_intestine', 'category': 'contrast_xray', 'name': 'جاستروجرافين على المعدة والأمعاء الدقيقة'},
    {'id': 'contrast_salivary_gland_single', 'category': 'contrast_xray', 'name': 'أشعة بالصبغة على الغدة اللعابية (غدة واحدة)'},
    {'id': 'contrast_fistula', 'category': 'contrast_xray', 'name': 'أشعة بالصبغة على الناصور'},
    {'id': 'contrast_biliary_catheter', 'category': 'contrast_xray', 'name': 'حقن صبغة في القسطرة المرارية على جهاز الأشعة العادية'},
    {'id': 'digital_panorama_teeth', 'category': 'specialized', 'name': 'بانوراما على الأسنان'},
    {'id': 'digital_panorama_skull_measurement', 'category': 'specialized', 'name': 'قياس حجم الجمجمة'},
    {'id': 'digital_mammography', 'category': 'specialized', 'name': 'أشعة على الثديين شاملة الموجات الصوتية'},
    {'id': 'bone_density', 'category': 'specialized', 'name': 'قياس هشاشة العظام'},
    {'id': 'emg_nerve_conduction', 'category': 'specialized', 'name': 'رسم عضلات وسرعة توصيل عصب'},
    {'id': 'ecg', 'category': 'specialized', 'name': 'رسم قلب عادي'},
    {'id': 'stress_ecg', 'category': 'specialized', 'name': 'رسم قلب بالمجهود'},
    {'id': 'eeg', 'category': 'specialized', 'name': 'المسح الطبوغرافي ثلاثي الأبعاد لنشاط المخ الوظيفي'},
    {'id': 'isotope_brain', 'category': 'isotope', 'name': 'مسح ذري على المخ'},
    {'id': 'isotope_esophagus', 'category': 'isotope', 'name': 'مسح ذري على المريء'},
    {'id': 'isotope_stomach', 'category': 'isotope', 'name': 'مسح ذري على المعدة'},
    {'id': 'isotope_thyroid', 'category': 'isotope', 'name': 'مسح ذري على الغدة الدرقية'},
    {'id': 'isotope_parathyroid', 'category': 'isotope', 'name': 'مسح ذري على الغدة الجار درقية'},
    {'id': 'isotope_liver', 'category': 'isotope', 'name': 'مسح ذري على الكبد'},
    {'id': 'isotope_bones', 'category': 'isotope', 'name': 'مسح ذري على العظام'},
    {'id': 'isotope_kidneys', 'category': 'isotope', 'name': 'مسح ذري على الكلى'},
    {'id': 'isotope_heart', 'category': 'isotope', 'name': 'مسح ذري على القلب'},
    {'id': 'ct_brain', 'category': 'ct', 'name': 'أشعة مقطعية على المخ'},
    {'id': 'ct_inner_ear', 'category': 'ct', 'name': 'أشعة مقطعية على الأذن الداخلية'},
    {'id': 'ct_spine', 'category': 'ct', 'name': 'أشعة مقطعية على الفقرات'},
    {'id': 'ct_bones', 'category': 'ct', 'name': 'أشعة مقطعية على العظام'},
    {'id': 'ct_abdomen_pelvis', 'category': 'ct', 'name': 'أشعة مقطعية على البطن والحوض'},
    {'id': 'ct_chest', 'category': 'ct', 'name': 'أشعة مقطعية على الصدر'},
    {'id': 'ct_arteries_veins', 'category': 'ct', 'name': 'أشعة مقطعية على الشرايين والأوردة'},
    {'id': 'ct_biliary_tract', 'category': 'ct', 'name': 'أشعة مقطعية على القنوات المرارية'},
    {'id': 'ct_urinary_tract', 'category': 'ct', 'name': 'أشعة مقطعية على المسالك'},
    {'id': 'mri_brain', 'category': 'mri', 'name': 'رنين مغناطيسي على المخ'},
    {'id': 'mri_neck', 'category': 'mri', 'name': 'رنين مغناطيسي على الرقبة'},
    {'id': 'mri_chest', 'category': 'mri', 'name': 'رنين مغناطيسي على الصدر'},
    {'id': 'mri_abdomen', 'category': 'mri', 'name': 'رنين مغناطيسي على البطن'},
    {'id': 'mri_pelvis', 'category': 'mri', 'name': 'رنين مغناطيسي على الحوض'},
    {'id': 'mri_joints', 'category': 'mri', 'name': 'رنين مغناطيسي على المفاصل'},
    {'id': 'mri_biliary_tract', 'category': 'mri', 'name': 'رنين مغناطيسي على القنوات المرارية'},
  ];

  static Future<void> _initWebData() async {
    if (_webDrugs.isNotEmpty) return;
    try {
      print('DRUG_DB (WEB): Initializing data in memory...');
      final jsonString = await rootBundle.loadString('assets/data/egyptian-drugs.json');
      final List<dynamic> drugList = jsonDecode(jsonString);
      _webDrugs = drugList.map<Map<String, dynamic>>((drug) => {
        'name_en': drug['commercial_name_en'] ?? '',
        'name_ar': drug['commercial_name_ar'] ?? '',
        'scientific_name': drug['scientific_name'] ?? '',
        'manufacturer': drug['manufacturer'] ?? '',
        'drug_class': drug['drug_class'] ?? '',
        'route': drug['route'] ?? '',
        'price': (drug['price_egp'] ?? 0.0).toDouble(),
      }).toList();

      _webRadiology = List<Map<String, dynamic>>.from(_radiologyList);
      _webLabs = _labTestsList.map<Map<String, dynamic>>((name) => {'name': name}).toList();
      print('DRUG_DB (WEB): Loaded ${_webDrugs.length} drugs into memory.');
    } catch (e) {
      print('DRUG_DB (WEB) ERROR: $e');
    }
  }

  static Future<void> checkAndImportData() async {
    if (kIsWeb) {
      await _initWebData();
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final isImported = prefs.getBool('drugs_labs_rad_imported_v2') ?? false;

    if (isImported) return;

    try {
      print('DRUG_DB: Starting comprehensive import...');
      final db = await database;

      await db.transaction((txn) async {
        final batch = txn.batch();

        // --- 1. Import Drugs (from JSON) ---
        try {
          final jsonString = await rootBundle.loadString('assets/data/egyptian-drugs.json');
          final List<dynamic> drugList = jsonDecode(jsonString);
          for (var drug in drugList) {
            batch.insert(_tableDrugs, {
              'name_en': drug['commercial_name_en'] ?? '',
              'name_ar': drug['commercial_name_ar'] ?? '',
              'scientific_name': drug['scientific_name'] ?? '',
              'manufacturer': drug['manufacturer'] ?? '',
              'drug_class': drug['drug_class'] ?? '',
              'route': drug['route'] ?? '',
              'price': (drug['price_egp'] ?? 0.0).toDouble(),
            });
          }
        } catch (e) { print('DRUG_DB: Drugs import failed: $e'); }

        for (var rad in _radiologyList) {
          batch.insert(_tableRadiology, rad);
        }

        for (var lab in _labTestsList) {
          batch.insert(_tableLabs, {'name': lab});
        }

        await batch.commit(noResult: true);
      });

      await prefs.setBool('drugs_labs_rad_imported_v2', true);
      print('DRUG_DB: Import completed successfully.');
    } catch (e) {
      print('DRUG_DB_ERROR: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> searchDrugs(String query) async {
    if (query.length < 2) return [];
    if (kIsWeb) {
      if (_webDrugs.isEmpty) await _initWebData();
      final lowerQuery = query.toLowerCase();
      return _webDrugs
          .where((drug) => (drug['name_en'] ?? '').toLowerCase().startsWith(lowerQuery))
          .take(15)
          .toList();
    }
    final db = await database;
    return await db.query(_tableDrugs, where: 'name_en LIKE ?', whereArgs: ['$query%'], limit: 15, orderBy: 'name_en ASC');
  }

  static Future<List<Map<String, dynamic>>> searchRadiology(String query) async {
    if (query.isEmpty) return [];
    if (kIsWeb) {
      if (_webRadiology.isEmpty) await _initWebData();
      return _webRadiology
          .where((rad) => (rad['name'] ?? '').contains(query))
          .take(15)
          .toList();
    }
    final db = await database;
    return await db.query(_tableRadiology, where: 'name LIKE ?', whereArgs: ['%$query%'], limit: 15);
  }

  static Future<List<Map<String, dynamic>>> searchLabs(String query) async {
    if (query.isEmpty) return [];
    if (kIsWeb) {
      if (_webLabs.isEmpty) await _initWebData();
      final lowerQuery = query.toLowerCase();
      return _webLabs
          .where((lab) => (lab['name'] ?? '').toLowerCase().contains(lowerQuery))
          .take(15)
          .toList();
    }
    final db = await database;
    return await db.query(_tableLabs, where: 'name LIKE ?', whereArgs: ['%$query%'], limit: 15);
  }
}
