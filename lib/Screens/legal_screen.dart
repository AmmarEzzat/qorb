// lib/Screens/legal/legal_screen.dart
//
// شاشة "سياسة الخصوصية" و"شروط الاستخدام" (تابين).
//
// ⚠️ ده نص مبدئي مكتوب على حسب إمكانيات التطبيق الحالية، مش استشارة قانونية.
// لازم محامي يراجعه قبل الإطلاق، وأي جملة هنا لازم تطابق اللي التطبيق بيعمله فعلاً.
//
// قبل الإطلاق غيّر الثوابت اللي تحت (الإيميل والواتساب واسم الجهة).
//
// فتح الشاشة:
//   Navigator.pushNamed(context, LegalScreen.route);                       // سياسة الخصوصية
//   Navigator.pushNamed(context, LegalScreen.route, arguments: 'terms');   // شروط الاستخدام

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shafy/utils/Colors.dart';

// ───────────────────────── ثوابت لازم تتعدل ─────────────────────────
const String kLegalLastUpdated = '27 نوفمبر 2026';

/// رقم نسخة النص. غيّره كل ما تعدّل في الشروط أو الخصوصية تعديل جوهري،
/// وهو اللي بيتسجل مع موافقة المستخدم.
const String kLegalVersion = '2026-11-27';
const String kLegalSupportEmail = 'marzt088@gmail.com'; // TODO إيميل الدعم الحقيقي
const String kLegalSupportPhone = '+201144671072'; // TODO رقم واتساب الدعم
const String kLegalOwnerName = 'فريق قرب'; // TODO اسم الكيان القانوني بعد تأسيس الشركة

class Section {
  final String title;
  final List<String> paragraphs;
  final List<String> bullets;
  const Section(
      this.title, {
        this.paragraphs = const [],
        this.bullets = const [],
      });
}

// ═════════════════════════ سياسة الخصوصية ═════════════════════════
const String _privacyIntro =
    'تطبيق «قرب» منصة تربط المرضى بالأطباء لحجز المواعيد وحفظ الروشتات والسجلات '
    'الصحية ومتابعة الأدوية، وتساعد الأطباء ومساعديهم على إدارة عياداتهم. '
    'توضح هذه السياسة ما البيانات التي نجمعها، ولماذا، ومن يطّلع عليها، وكيف '
    'نحميها، وما هي حقوقك. تُقدَّم الخدمة من $kLegalOwnerName.';

const List<Section> _privacySections = [
  Section(
    '1. البيانات التي نجمعها',
    bullets: [
      'بيانات الحساب: الاسم، البريد الإلكتروني، رقم الهاتف، الصورة الشخصية، المحافظة والمنطقة، ودورك في التطبيق (مريض أو طبيب أو مساعد).',
      'للمرضى: الملف الطبي والبيانات الصحية التي تدخلها (مثل العلامات الحيوية وتقارير السكر)، الروشتات والأدوية ونتائج التحاليل والأشعة، مواعيد الحجز، تذكيرات الدواء، تقييماتك، وبيانات أفراد الأسرة التي تضيفها.',
      'للأطباء: التخصص ورقم القيد بالنقابة وصورة الكارنيه والمستندات المهنية، بيانات العيادات (الاسم والعنوان والأسعار والمواعيد)، وبيانات الاشتراك وإيصالات السداد.',
      'للمساعدين: الاسم والبريد الإلكتروني والصلاحيات والطبيب المرتبط بهم.',
      'بيانات تقنية: رمز الإشعارات ونوع الجهاز والنظام، وإحصاءات استخدام عامة (مثل الشاشات التي تُفتح) لتحسين التطبيق.',
    ],
  ),
  Section(
    '2. كيف نستخدم بياناتك',
    bullets: [
      'إنشاء حسابك وتسجيل دخولك وتحديد صلاحياتك.',
      'حجز المواعيد وإدارة قوائم الانتظار.',
      'كتابة الروشتات وحفظها وعرضها ومشاركتها بحسب اختيارك.',
      'إرسال إشعارات المواعيد وتذكيرات الأدوية.',
      'مراجعة طلبات الأطباء والتحقق من مستنداتهم المهنية وإدارة الاشتراكات.',
      'الدعم الفني والرد على استفساراتك.',
      'حماية التطبيق ومنع إساءة الاستخدام وتحسين الخدمة.',
      'الالتزام بالقوانين المعمول بها.',
    ],
    paragraphs: [
      'لا نبيع بياناتك، ولا نستخدمها في الإعلانات.',
    ],
  ),
  Section(
    '3. من يطّلع على بياناتك',
    bullets: [
      'الطبيب: يطّلع على البيانات اللازمة لرعايتك في إطار علاقة علاجية، مثل حجز عنده أو روشتة كتبها لك أو روشتة شاركتها معه.',
      'مساعد الطبيب: بحسب الصلاحيات التي يمنحها له الطبيب فقط.',
      'مرضى آخرون: لا يستطيعون الاطلاع على بياناتك.',
      'فريق قرب الإداري: بالقدر اللازم للمراجعة والدعم والأمان.',
      'مزودو الخدمات التقنية: Google Firebase (المصادقة وقواعد البيانات والإشعارات والتحليلات) وCloudinary (تخزين الصور والملفات)، بالقدر اللازم لتشغيل التطبيق.',
      'الجهات الرسمية: عند وجود إلزام قانوني.',
    ],
    paragraphs: [
      'قد تُخزَّن البيانات وتُعالَج على خوادم خارج مصر لدى مزودي الخدمات المذكورين.',
    ],
  ),
  Section(
    '4. الموافقة على معالجة البيانات الصحية',
    paragraphs: [
      'بياناتك الصحية بيانات حساسة. بتسجيلك واستخدامك التطبيق ومشاركتك لهذه البيانات تمنحنا موافقتك الصريحة على معالجتها للأغراض المذكورة في هذه السياسة. يمكنك سحب موافقتك في أي وقت بحذف حسابك أو بالتواصل معنا، وقد يؤثر ذلك على قدرتك على استخدام بعض الخدمات.',
    ],
  ),
  Section(
    '5. الاحتفاظ بالبيانات وحذف الحساب',
    paragraphs: [
      'نحتفظ ببياناتك طالما حسابك نشط. يمكنك حذف حسابك من الملف الشخصي، وعندها يُوقَف الحساب ويُؤرشف مع سبب الحذف، وتُحذف بيانات تسجيل الدخول.',
      'قد نحتفظ ببعض السجلات (مثل الروشتات التي أصدرها الأطباء وسجلات الحجز والاشتراكات) للمدة التي يتطلبها القانون أو لحماية حقوق الأطراف أو لحل النزاعات. لطلب حذف بياناتك نهائياً تواصل معنا.',
    ],
  ),
  Section(
    '6. أمان البيانات',
    paragraphs: [
      'نعتمد على بنية Google Firebase التي توفر تشفير البيانات أثناء نقلها وتخزينها، ونطبّق قواعد وصول تقيّد من يستطيع قراءة البيانات وتعديلها، ونراجع طلبات الأطباء قبل اعتمادهم.',
      'لا يوجد نظام آمن بالكامل، لذلك احرص على سرية كلمة مرورك، وأبلغنا فوراً إن اشتبهت في اختراق حسابك.',
    ],
  ),
  Section(
    '7. حقوقك',
    paragraphs: [
      'وفقاً لقانون حماية البيانات الشخصية المصري رقم 151 لسنة 2020، يحق لك:',
    ],
    bullets: [
      'معرفة البيانات التي نحتفظ بها عنك والاطلاع عليها.',
      'تصحيح بياناتك أو تحديثها.',
      'سحب موافقتك على المعالجة.',
      'طلب حذف بياناتك أو تقييد معالجتها.',
      'الاعتراض على معالجة بياناتك في غير الأغراض المتفق عليها.',
      'تقديم شكوى إلى مركز حماية البيانات الشخصية.',
    ],
  ),
  Section(
    '8. الأطفال وأفراد الأسرة',
    paragraphs: [
      'التطبيق مخصص لمن بلغ 18 سنة فأكثر. يمكن للوالد أو الوصي إضافة بيانات أطفاله أو أفراد أسرته بصفته مسؤولاً عنهم قانوناً، ويتحمل مسؤولية صحة هذه البيانات وحصوله على موافقتهم.',
    ],
  ),
  Section(
    '9. الإشعارات',
    paragraphs: [
      'نرسل إشعارات بالمواعيد والأدوية والتنبيهات المهمة. يمكنك إيقافها من إعدادات جهازك.',
    ],
  ),
  Section(
    '10. تعديل السياسة',
    paragraphs: [
      'قد نحدّث هذه السياسة من وقت لآخر، وسنعلمك بالتغييرات الجوهرية داخل التطبيق. استمرارك في استخدام التطبيق بعد التحديث يعني موافقتك عليه.',
    ],
  ),
  Section(
    '11. التواصل معنا',
    paragraphs: [
      'لأي استفسار أو طلب يخص بياناتك:',
      'البريد الإلكتروني: $kLegalSupportEmail',
      'واتساب: $kLegalSupportPhone',
    ],
  ),
];

// ═════════════════════════ شروط الاستخدام ═════════════════════════
const String _termsIntro =
    'مرحباً بك في «قرب». باستخدامك التطبيق أو إنشاء حساب فيه فإنك توافق على '
    'هذه الشروط وعلى سياسة الخصوصية. إذا لم توافق عليها فلا تستخدم التطبيق.';

const List<Section> _termsSections = [
  Section(
    '1. طبيعة الخدمة',
    paragraphs: [
      'قرب منصة تقنية لحجز المواعيد وحفظ السجلات الصحية وإدارة العيادات. نحن لسنا مقدم خدمة طبية، ولا طرفاً في العلاقة العلاجية بين المريض والطبيب، ولا نضمن جودة أي علاج أو نتيجته. المعلومات داخل التطبيق لا تغني عن استشارة الطبيب.',
    ],
  ),
  Section(
    '2. ليس للطوارئ',
    paragraphs: [
      'التطبيق غير مخصص للحالات الطارئة. في الطوارئ اتصل بالإسعاف على 123 أو توجه فوراً لأقرب مستشفى.',
    ],
  ),
  Section(
    '3. الأهلية والحساب',
    bullets: [
      'يجب أن يكون عمرك 18 سنة فأكثر.',
      'قدّم بيانات صحيحة وحدّثها عند تغيّرها.',
      'أنت مسؤول عن سرية كلمة مرورك وعن كل نشاط يتم من حسابك.',
      'لا يجوز مشاركة حسابك مع غيرك.',
    ],
  ),
  Section(
    '4. التزامات المرضى',
    bullets: [
      'إدخال بيانات صحية صحيحة ودقيقة بقدر علمك.',
      'الالتزام بمواعيد الحجز، وإلغاء الموعد مسبقاً إذا تعذر حضورك.',
      'عدم إنشاء حجوزات وهمية أو متكررة بغرض الإزعاج.',
      'كتابة تقييمات صادقة ومحترمة.',
    ],
  ),
  Section(
    '5. التزامات الأطباء',
    bullets: [
      'أن تكون مرخصاً ومقيداً بالنقابة وترخيصك ساري، وأن تكون المستندات التي ترفعها صحيحة.',
      'اعتماد حسابك بعد مراجعتنا لا يعني أننا نضمن كفاءتك أو نتائج علاجك.',
      'أنت المسؤول الكامل عن قراراتك الطبية والروشتات التي تكتبها، وعن التزامك بالقانون وآداب المهنة.',
      'الحفاظ على سرية بيانات المرضى، وعدم استخدامها لغير غرض رعايتهم.',
      'صحة بيانات عياداتك وأسعارك ومواعيدك.',
      'أنت مسؤول عن مساعديك وعن الصلاحيات التي تمنحها لهم.',
    ],
  ),
  Section(
    '6. المساعدون',
    paragraphs: [
      'يُدعى المساعد من الطبيب ويعمل بالصلاحيات التي يحددها الطبيب. يلتزم المساعد بسرية بيانات المرضى. لا يرتبط المساعد بأكثر من طبيب في الوقت نفسه، ويمكن للطبيب إنهاء الربط في أي وقت.',
    ],
  ),
  Section(
    '7. الحجز ورسوم الكشف',
    paragraphs: [
      'تُحجز المواعيد مع الطبيب مباشرة وفق جدوله، وتخضع سياسة الإلغاء والتأجيل لما يحدده الطبيب أو العيادة. سعر الكشف المعروض يحدده الطبيب، ويُدفع له مباشرة في العيادة ما لم يُذكر خلاف ذلك داخل التطبيق. لا تحصّل قرب رسوم الكشف ولا تتحمل أي خلاف حول الأسعار.',
    ],
  ),
  Section(
    '8. اشتراك الأطباء',
    paragraphs: [
      'تُقدَّم الخدمة للأطباء باشتراك بحسب الباقة المعروضة داخل التطبيق. يتم السداد حالياً بتحويل يدوي (مثل فودافون كاش) مع رفع إيصال، ويُفعَّل الاشتراك بعد مراجعته. ينتهي الاشتراك في تاريخه ويُقيَّد الوصول حتى التجديد، ولا يتجدد تلقائياً.',
      'لا يُسترد الاشتراك بعد تفعيله إلا بقرار من إدارة قرب في حالات استثنائية.',
    ],
  ),
  Section(
    '9. المحتوى والتقييمات',
    paragraphs: [
      'أنت مسؤول عن أي محتوى تنشره في التطبيق. يجوز لنا حذف أي محتوى مسيء أو كاذب أو مخالف لهذه الشروط.',
    ],
  ),
  Section(
    '10. الاستخدام المحظور',
    bullets: [
      'انتحال شخصية أو صفة طبيب أو غيره.',
      'رفع مستندات مزورة أو بيانات مضللة.',
      'محاولة الوصول إلى بيانات الآخرين أو إلى أجزاء من النظام غير مصرح لك بها.',
      'استخراج البيانات آلياً أو الضغط غير الطبيعي على الخدمة.',
      'أي استخدام مخالف للقانون.',
    ],
  ),
  Section(
    '11. إيقاف الحساب وإنهاؤه',
    paragraphs: [
      'يجوز لقرب إيقاف أو إنهاء أي حساب يخالف هذه الشروط أو القانون أو يقدّم بيانات غير صحيحة، مع بيان السبب حيثما أمكن. ويمكنك حذف حسابك في أي وقت من الملف الشخصي.',
    ],
  ),
  Section(
    '12. إخلاء المسؤولية',
    paragraphs: [
      'تُقدَّم الخدمة «كما هي». لا نضمن عدم انقطاعها أو خلوها من الأخطاء، ولا نتحمل مسؤولية القرارات الطبية أو أي ضرر ناتج عن علاقة المريض بالطبيب، أو عن بيانات غير صحيحة أدخلها مستخدمون، أو عن سوء استخدامك للتطبيق، وذلك في الحدود التي يسمح بها القانون.',
    ],
  ),
  Section(
    '13. الملكية الفكرية',
    paragraphs: [
      'التطبيق وشعاره وتصميمه ملك لقرب، ولا يجوز نسخه أو إعادة توزيعه دون إذن. وتبقى بياناتك ملكاً لك، وتمنحنا ترخيصاً محدوداً لمعالجتها لتشغيل الخدمة.',
    ],
  ),
  Section(
    '14. تعديل الشروط',
    paragraphs: [
      'قد نعدّل هذه الشروط، وسنعلمك بالتغييرات الجوهرية داخل التطبيق. استمرارك في الاستخدام بعد التعديل يعني موافقتك عليه.',
    ],
  ),
  Section(
    '15. القانون الواجب التطبيق',
    paragraphs: [
      'تخضع هذه الشروط لقوانين جمهورية مصر العربية، وتختص محاكمها بأي نزاع، وذلك بعد محاولة تسوية ودية.',
    ],
  ),
  Section(
    '16. التواصل معنا',
    paragraphs: [
      'البريد الإلكتروني: $kLegalSupportEmail',
      'واتساب: $kLegalSupportPhone',
    ],
  ),
];

// ═════════════════════════ الشاشة ═════════════════════════
class LegalScreen extends StatelessWidget {
  static const String route = "LegalScreen";
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // تذكير في وضع التطوير بس: ماتنساش تغيّر الثوابت قبل النشر
    assert(
    !kLegalSupportEmail.contains('YOUR-DOMAIN') &&
        !kLegalSupportPhone.contains('XXXX'),
    'غيّر kLegalSupportEmail و kLegalSupportPhone في legal_screen.dart',
    );

    final args = ModalRoute.of(context)?.settings.arguments;
    final initialIndex = (args == 'terms') ? 1 : 0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DefaultTabController(
        length: 2,
        initialIndex: initialIndex,
        child: Scaffold(
          backgroundColor: const Color(0xFFF4F6F8),
          appBar: AppBar(
            backgroundColor: AppColors.blueColor,
            iconTheme: const IconThemeData(color: Colors.white),
            centerTitle: true,
            title: const Text(
              'الخصوصية والشروط',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
            bottom: const TabBar(
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              tabs: [
                Tab(text: 'سياسة الخصوصية'),
                Tab(text: 'شروط الاستخدام'),
              ],
            ),
          ),
          body: const TabBarView(
            children: [
              _LegalDocView(
                title: 'سياسة الخصوصية',
                intro: _privacyIntro,
                sections: _privacySections,
              ),
              _LegalDocView(
                title: 'شروط الاستخدام',
                intro: _termsIntro,
                sections: _termsSections,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegalDocView extends StatelessWidget {
  final String title;
  final String intro;
  final List<Section> sections;

  const _LegalDocView({
    required this.title,
    required this.intro,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        // ━━━ رأس المستند ━━━
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.blueColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: AppColors.blueColor.withValues(alpha: 0.18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.blueColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'آخر تحديث: $kLegalLastUpdated',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              const SizedBox(height: 10),
              Text(
                intro,
                style: const TextStyle(fontSize: 13.5, height: 1.7),
              ),
            ],
          ),
        ),

        // ━━━ الأقسام ━━━
        for (final s in sections) _SectionCard(section: s),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Section section;
  const _SectionCard({required this.section});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.title,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: AppColors.blueColor,
            ),
          ),
          const SizedBox(height: 8),
          for (final p in section.paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(p, style: const TextStyle(fontSize: 13.5, height: 1.75)),
            ),
          for (final b in section.bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 9, left: 8),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppColors.greenColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(b,
                        style: const TextStyle(fontSize: 13.5, height: 1.75)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ═════════════════════════ رابط جاهز للاستخدام ═════════════════════════
/// سطر "بالمتابعة أنت توافق على شروط الاستخدام وسياسة الخصوصية" بروابط
/// بتفتح الشاشة على التاب المناسب. حطه تحت زرار التسجيل أو في الـ drawer.
class LegalLinks extends StatelessWidget {
  final Color? textColor;
  const LegalLinks({super.key, this.textColor});

  Widget _link(BuildContext context, String label, String tab) {
    return InkWell(
      onTap: () =>
          Navigator.pushNamed(context, LegalScreen.route, arguments: tab),
      child: Text(
        label,
        style: TextStyle(
          color: AppColors.blueColor,
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      color: textColor ?? Colors.grey.shade700,
      fontSize: 12.5,
    );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('بالمتابعة أنت توافق على ', style: base),
          _link(context, 'شروط الاستخدام', 'terms'),
          Text(' و', style: base),
          _link(context, 'سياسة الخصوصية', 'privacy'),
        ],
      ),
    );
  }
}


// ═════════════════════════ Checkbox الموافقة ═════════════════════════
/// Checkbox إجباري في شاشة التسجيل. الموافقة هنا هي الموافقة الصريحة على
/// الشروط وعلى معالجة البيانات الصحية.
///
///   bool _acceptedLegal = false;
///   bool _showLegalError = false;
///
///   LegalConsentCheckbox(
///     value: _acceptedLegal,
///     showError: _showLegalError,
///     onChanged: (v) => setState(() {
///       _acceptedLegal = v;
///       _showLegalError = false;
///     }),
///   ),
///
/// وفي زرار التسجيل:
///   if (!_acceptedLegal) { setState(() => _showLegalError = true); return; }
class LegalConsentCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  /// يظهر رسالة حمرا تحت الـ checkbox (بعد ما المستخدم يضغط تسجيل من غير موافقة).
  final bool showError;

  const LegalConsentCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.showError = false,
  });

  Widget _link(BuildContext context, String label, String tab) {
    return InkWell(
      onTap: () =>
          Navigator.pushNamed(context, LegalScreen.route, arguments: tab),
      child: Text(
        label,
        style: TextStyle(
          color: AppColors.blueColor,
          fontWeight: FontWeight.w800,
          fontSize: 13,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const base = TextStyle(fontSize: 13, height: 1.6);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onChanged(!value),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: value,
                    activeColor: AppColors.greenColor,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (v) => onChanged(v ?? false),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('أوافق على ', style: base),
                          _link(context, 'شروط الاستخدام', 'terms'),
                          const Text(' و', style: base),
                          _link(context, 'سياسة الخصوصية', 'privacy'),
                          const Text(
                            '، وأوافق صراحةً على معالجة بياناتي الصحية '
                                'للأغراض الموضحة فيها.',
                            style: base,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (showError && !value)
            const Padding(
              padding: EdgeInsets.only(right: 12, top: 2),
              child: Text(
                'لازم توافق على الشروط وسياسة الخصوصية عشان تكمّل',
                style: TextStyle(color: Colors.red, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

// ═════════════════════════ تسجيل الموافقة ═════════════════════════
class LegalConsent {
  LegalConsent._();

  /// بيسجّل وقت موافقة المستخدم ورقم نسخة النص على مستند المستخدم.
  /// نادِ عليها بعد نجاح التسجيل (أول ما مستند المستخدم يتعمل).
  /// الحقلين مش من الحقول المحمية في الـ rules، فالتحديث مسموح (القاعدة U2).
  /// لو فشل (مستند لسه ما اتعملش مثلاً) بيتجاهل بصمت ومابيكسرش التسجيل.
  static Future<void> record() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'acceptedTermsAt': FieldValue.serverTimestamp(),
        'termsVersion': kLegalVersion,
      });
    } catch (e) {
      debugPrint('LEGAL CONSENT not recorded: $e');
    }
  }
}