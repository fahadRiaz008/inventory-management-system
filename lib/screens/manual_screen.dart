import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/common.dart';

/// In-app bilingual user manual (English + Roman Urdu), added at
/// Fahad's order 2026-12-21 so shopkeepers can learn the app from
/// inside the app itself.
class ManualScreen extends StatefulWidget {
  const ManualScreen({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<ManualScreen> createState() => _ManualScreenState();
}

class _ManualScreenState extends State<ManualScreen> {
  bool _urdu = true;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: pagePadding(context),
      children: [
        PageHeader(
          title: _urdu ? 'User Manual' : 'User Manual',
          subtitle: _urdu
              ? 'ہر اسکرین آسان الفاظ میں، مثال کے ساتھ'
              : 'Every screen in simple words, with examples',
        ),
        const SizedBox(height: 16),
        Center(
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _langChip('اردو', _urdu, () => setState(() => _urdu = true)),
                _langChip('English', !_urdu, () => setState(() => _urdu = false)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < _sections.length; i++)
          Directionality(
            textDirection: _urdu ? TextDirection.rtl : TextDirection.ltr,
            child: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _SectionCard(
              section: _sections[i],
              urdu: _urdu,
              onNavigate: widget.onNavigate,
            ),
            ),
          ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            _urdu
                ? 'مدد چاہیے؟ واٹس ایپ / کال: 0319 4432153'
                : 'Need help? WhatsApp / call: 0319 4432153',
            style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _langChip(String label, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.heroGradient : null,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : AppColors.muted,
          ),
        ),
      ),
    );
  }
}

class _Section {
  const _Section({
    required this.icon,
    required this.color,
    required this.titleEn,
    required this.titleUr,
    required this.linesEn,
    required this.linesUr,
    required this.target,
    this.exampleEn,
    this.exampleUr,
  });

  final IconData icon;
  final Color color;
  final String titleEn;
  final String titleUr;
  final List<String> linesEn;
  final List<String> linesUr;
  final int target;
  final String? exampleEn;
  final String? exampleUr;
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section, required this.urdu, required this.onNavigate});

  final _Section section;
  final bool urdu;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final lines = urdu ? section.linesUr : section.linesEn;
    final example = urdu ? section.exampleUr : section.exampleEn;
    return SectionCard(
      title: urdu ? section.titleUr : section.titleEn,
      trailing: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: section.color.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(section.icon, color: section.color, size: 20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: section.color.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: section.color,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      lines[i],
                      style: TextStyle(color: AppColors.ink, height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
          if (example != null) ...[
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: section.color.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: section.color.withValues(alpha: 0.25)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline_rounded, color: section.color, size: 19),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      example,
                      style: TextStyle(color: AppColors.ink, height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () => onNavigate(section.target),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: Text(urdu ? 'وہاں لے چلو' : 'Take me there'),
            ),
          ),
        ],
      ),
    );
  }
}

const _sections = <_Section>[
  _Section(
    icon: Icons.dashboard_rounded,
    color: AppColors.primary,
    target: 0,
    titleEn: 'Dashboard — your shop at a glance',
    titleUr: 'ڈیش بورڈ — دکان ایک نظر میں',
    linesEn: [
      'Top cards show total products, units in stock, stock value and customers. Numbers count up when the page opens.',
      'Category bars grow once to their final length — the longest bar holds the most money.',
      'Low-stock alerts list products that need reordering, with a small gauge bar.',
      'Dark mode: the moon button in the sidebar (web) or top bar (mobile).',
    ],
    linesUr: [
      'اوپر والے کارڈز میں کل مصنوعات، اسٹاک کی تعداد، اسٹاک کی قیمت اور گاہک نظر آتے ہیں۔ اعداد گن کر اوپر جاتے ہیں۔',
      'زمرے والی پٹیاں ایک دفعہ بڑھ کر اپنی جگہ رک جاتی ہیں — سب سے لمبی پٹی میں سب سے زیادہ پیسہ پڑا ہے۔',
      'کم اسٹاک کی تنبیہات میں وہ مصنوعات ہیں جو دوبارہ منگوانے والی ہیں، چھوٹی پٹی کے ساتھ۔',
      'ڈارک موڈ: سائیڈ بار کے نیچے چاند والا بٹن (ویب) یا اوپر والا بٹن (موبائل)۔',
    ],
    exampleEn: 'Example: Grocery bar 32% means about a third of your stock money sits in Grocery.',
    exampleUr: 'مثال: گروسری پٹی 32٪ کا مطلب ہے اسٹاک کے پیسے کا تقریباً تیسرا حصہ گروسری میں پڑا ہے۔',
  ),
  _Section(
    icon: Icons.inventory_2_rounded,
    color: Color(0xFF0D9488),
    target: 1,
    titleEn: 'Products — add and manage items',
    titleUr: 'مصنوعات — چیزیں شامل اور سنبھالیں',
    linesEn: [
      'Tap Add product. Product name: the item name, e.g. Basmati Rice 5kg.',
      'SKU: your own code for the item, different for every product, e.g. GROC-1001.',
      'Unit: how you count it — pcs, kg, box, bag. Category and Supplier: pick from the list; + New category makes a new one.',
      'Cost (Rs): your buying price. Sale (Rs): selling price — profit is calculated for you.',
      'Stock: how many you have right now. Reorder: when stock falls to this number, you get an alert.',
      'Open any product to see its barcode label and edit it if something is wrong.',
    ],
    linesUr: [
      'Add product دبائیں۔ Product name: چیز کا نام، جیسے Basmati Rice 5kg۔',
      'SKU: مصنوعہ کا اپنا کوڈ، ہر مصنوعہ کا الگ، جیسے GROC-1001۔',
      'Unit: گننے کی اکائی — pcs، kg، box، bag۔ Category اور Supplier فہرست سے چن لیں؛ + New category سے نئی بن جاتی ہے۔',
      'Cost (Rs): خرید قیمت۔ Sale (Rs): بیچنے کی قیمت — منافع نظام خود حساب کر لے گا۔',
      'Stock: اس وقت کتنا پڑا ہے۔ Reorder: اسٹاک اتنا رہ جائے تو تنبیہ آ جائے گی۔',
      'کوئی مصنوعہ کھولیں تو اس کا بارکوڈ لیبل ملے گا، اور غلطی ہو تو Edit سے ٹھیک کر سکتے ہیں۔',
    ],
    exampleEn: 'Example: Cost 1450, Sale 1650, Stock 40, Reorder 10 — at 10 bags left, Dashboard alerts you to order more.',
    exampleUr: 'مثال: Cost 1450، Sale 1650، Stock 40، Reorder 10 — 10 تھیلے رہ جائیں تو ڈیش بورڈ تنبیہ دے گا کہ اور منگوا لو۔',
  ),
  _Section(
    icon: Icons.local_shipping_rounded,
    color: Color(0xFF7C3AED),
    target: 2,
    titleEn: 'Suppliers — who you buy from',
    titleUr: 'سپلائرز — کس سے مال لیتے ہیں',
    linesEn: [
      'Add each supplier with name, contact person, phone and city.',
      'Every product is linked to a supplier, so you always know who to call for reordering.',
    ],
    linesUr: [
      'ہر سپلائر کا نام، رابطہ شخص، فون اور شہر شامل کریں۔',
      'ہر مصنوعہ سپلائر سے جڑا ہوتا ہے، تاکہ دوبارہ منگواتے وقت پتا ہو کس کو فون کرنا ہے۔',
    ],
    exampleEn: 'Example: Al-Noor Traders supplies your rice and grocery items.',
    exampleUr: 'مثال: النور ٹریڈرز سے چاول اور گروسری کا مال آتا ہے۔',
  ),
  _Section(
    icon: Icons.people_alt_rounded,
    color: Color(0xFF2563EB),
    target: 6,
    titleEn: 'Customers — buyers and udhaar',
    titleUr: 'گاہک — خریدار اور ادھار',
    linesEn: [
      'Add customers with name and phone. Their outstanding balance (udhaar) is tracked automatically.',
      'The credit bar shows how much of their credit limit is used.',
    ],
    linesUr: [
      'گاہک کا نام اور فون شامل کریں۔ ان کا ادھار خود حساب ہوتا رہتا ہے۔',
      'ادھار والی پٹی بتاتی ہے کہ ان کی ادھار حد کتنی استعمال ہو گئی ہے۔',
    ],
    exampleEn: 'Example: Ahmed Store owes Rs 10,000 — it shows on his card until paid.',
    exampleUr: 'مثال: احمد اسٹور کے 10,000 روپے ادھار ہیں — جب تک ادا نہ ہوں، اس کے کارڈ پر نظر آئیں گے۔',
  ),
  _Section(
    icon: Icons.receipt_long_rounded,
    color: Color(0xFFD97706),
    target: 4,
    titleEn: 'Purchase Orders — buying stock',
    titleUr: 'خرید آرڈرز — مال خریدنا',
    linesEn: [
      'Create an order for a supplier and add the items and quantities.',
      'When the goods arrive, mark the order Received — stock increases automatically.',
    ],
    linesUr: [
      'سپلائر کے لیے آرڈر بنائیں اور چیزیں اور تعداد شامل کریں۔',
      'مال آ جائے تو آرڈر کو Received کر دیں — اسٹاک خود بڑھ جائے گا۔',
    ],
    exampleEn: 'Example: Rice stock 40, purchase order of 50 received → stock becomes 90.',
    exampleUr: 'مثال: چاول اسٹاک 40 تھا، 50 کا خرید آرڈر موصول ہوا ← اسٹاک 90 ہو گیا۔',
  ),
  _Section(
    icon: Icons.point_of_sale_rounded,
    color: Color(0xFF059669),
    target: 5,
    titleEn: 'Sales Orders — selling stock',
    titleUr: 'فروخت آرڈرز — مال بیچنا',
    linesEn: [
      'Create an order for a customer and add items. Move it stage by stage: confirmed, packed, shipped, delivered.',
      'When shipped, stock decreases automatically — no manual counting.',
    ],
    linesUr: [
      'گاہک کے لیے آرڈر بنائیں اور چیزیں شامل کریں۔ پھر مرحلہ وار آگے بڑھائیں: confirmed، packed، shipped، delivered۔',
      'بھیجتے ہی اسٹاک خود گھٹ جاتا ہے — ہاتھ سے گننا نہیں پڑتا۔',
    ],
    exampleEn: 'Example: Rice stock 90, sales order of 20 shipped → stock becomes 70.',
    exampleUr: 'مثال: چاول اسٹاک 90 تھا، 20 کا فروخت آرڈر بھیجا گیا ← اسٹاک 70 رہ گیا۔',
  ),
  _Section(
    icon: Icons.assignment_return_rounded,
    color: Color(0xFFDB2777),
    target: 7,
    titleEn: 'Returns — goods coming back',
    titleUr: 'واپسی — واپس آیا مال',
    linesEn: [
      'Record returned items against the customer/order.',
      'Restock puts sellable items back into stock automatically.',
    ],
    linesUr: [
      'واپس آئی چیز گاہک/آرڈر کے مقابل درج کریں۔',
      'Restock کرنے سے بکنے والا مال خود اسٹاک میں واپس آ جاتا ہے۔',
    ],
  ),
  _Section(
    icon: Icons.notifications_rounded,
    color: Color(0xFFDC2626),
    target: 10,
    titleEn: 'Alerts — what needs attention',
    titleUr: 'تنبیہات — کس چیز پر دھیان دیں',
    linesEn: [
      'The bell shows out-of-stock and low-stock products, plus overdue purchase and sales orders.',
      'Check alerts every morning before opening the shop.',
    ],
    linesUr: [
      'گھنٹی والے بٹن میں ختم ہوا اسٹاک، کم اسٹاک، اور دیر والے آرڈرز نظر آتے ہیں۔',
      'روز صبح دکان کھولنے سے پہلے تنبیہات دیکھ لیا کریں۔',
    ],
  ),
  _Section(
    icon: Icons.assessment_rounded,
    color: Color(0xFF0891B2),
    target: 8,
    titleEn: 'Reports — numbers that matter',
    titleUr: 'رپورٹس — کام کے اعداد',
    linesEn: [
      'The donut shows each category share of stock value; bars below show the same with percentages.',
      'Top products by value, a reorder list with suggested quantities, and CSV export for Excel.',
    ],
    linesUr: [
      'ڈونٹ گراف ہر زمرے کا حصہ دکھاتا ہے؛ نیچے والی پٹیاں وہی چیز فیصد کے ساتھ بتاتی ہیں۔',
      'سب سے قیمتی مصنوعات، دوبارہ منگوانے کی فہرست تجویز کردہ تعداد کے ساتھ، اور ایکسل کے لیے CSV برآمد۔',
    ],
  ),
  _Section(
    icon: Icons.wb_sunny_rounded,
    color: Color(0xFFF59E0B),
    target: 0,
    titleEn: 'Daily routine',
    titleUr: 'روز کا کام',
    linesEn: [
      'Morning: open Dashboard, check alerts.',
      'Sale happens: make a Sales Order. Goods arrive: receive the Purchase Order.',
      'Evening: glance at Reports — what sold, what to reorder tomorrow.',
    ],
    linesUr: [
      'صبح: ڈیش بورڈ کھولیں، تنبیہات دیکھیں۔',
      'فروخت ہو تو فروخت آرڈر بنائیں۔ مال آئے تو خرید آرڈر موصول کریں۔',
      'شام: رپورٹس پر ایک نظر — کیا بکا، کل کیا منگوانا ہے۔',
    ],
  ),
  _Section(
    icon: Icons.help_rounded,
    color: Color(0xFF475569),
    target: 0,
    titleEn: 'Common questions',
    titleUr: 'عام سوالات',
    linesEn: [
      'Stock looks wrong? Open the product and Edit it, or record a stock movement with the reason.',
      'On mobile, open the link in Chrome and tap Add to Home Screen — it works like an app.',
      'The app currently shows sample demo data; replace it with your own products to start for real.',
    ],
    linesUr: [
      'اسٹاک غلط لگ رہا ہے؟ مصنوعہ کھول کر Edit کر لیں، یا وجہ کے ساتھ اسٹاک حرکت درج کر دیں۔',
      'موبائل پر لنک کروم میں کھولیں اور Add to Home Screen دبائیں — ایپ کی طرح چلے گا۔',
      'ایپ میں ابھی نمونہ ڈیٹا ہے؛ اپنے اصل مصنوعات ڈالیں تو اصل کام شروع ہو جائے گا۔',
    ],
  ),
];
