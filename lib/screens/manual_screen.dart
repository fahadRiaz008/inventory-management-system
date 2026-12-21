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
              ? 'Har screen asaan alfaaz mein, example ke sath'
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
                _langChip('Roman Urdu', _urdu, () => setState(() => _urdu = true)),
                _langChip('English', !_urdu, () => setState(() => _urdu = false)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < _sections.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _SectionCard(
              section: _sections[i],
              urdu: _urdu,
              onNavigate: widget.onNavigate,
            ),
          ),
        const SizedBox(height: 6),
        Center(
          child: Text(
            _urdu
                ? 'Madad chahiye? WhatsApp / call: 0319 4432153'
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
              label: Text(urdu ? 'Wahan le chalo' : 'Take me there'),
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
    titleUr: 'Dashboard — dukaan ek nazar mein',
    linesEn: [
      'Top cards show total products, units in stock, stock value and customers. Numbers count up when the page opens.',
      'Category bars grow once to their final length — the longest bar holds the most money.',
      'Low-stock alerts list products that need reordering, with a small gauge bar.',
      'Dark mode: the moon button in the sidebar (web) or top bar (mobile).',
    ],
    linesUr: [
      'Upar walay cards mein total products, stock units, stock ki qeemat aur customers nazar aate hain. Number gin kar upar jate hain.',
      'Category wali bars ek dafa barh kar apni jagah ruk jati hain — sab se lambi bar mein sab se zyada paisa para hai.',
      'Low-stock alerts mein wo products hain jo dobara mangwane walay hain, chhoti gauge bar ke sath.',
      'Dark mode: sidebar ke neechay chand wala button (web) ya upar wala button (mobile).',
    ],
    exampleEn: 'Example: Grocery bar 32% means about a third of your stock money sits in Grocery.',
    exampleUr: 'Example: Grocery bar 32% ka matlab hai stock ke paisay ka takreeban teesra hissa Grocery mein para hai.',
  ),
  _Section(
    icon: Icons.inventory_2_rounded,
    color: Color(0xFF0D9488),
    target: 1,
    titleEn: 'Products — add and manage items',
    titleUr: 'Products — cheezein add aur manage karo',
    linesEn: [
      'Tap Add product. Product name: the item name, e.g. Basmati Rice 5kg.',
      'SKU: your own code for the item, different for every product, e.g. GROC-1001.',
      'Unit: how you count it — pcs, kg, box, bag. Category and Supplier: pick from the list; + New category makes a new one.',
      'Cost (Rs): your buying price. Sale (Rs): selling price — profit is calculated for you.',
      'Stock: how many you have right now. Reorder: when stock falls to this number, you get an alert.',
      'Open any product to see its barcode label and edit it if something is wrong.',
    ],
    linesUr: [
      'Add product dabao. Product name: cheez ka naam, jese Basmati Rice 5kg.',
      'SKU: product ka apna code, har product ka alag, jese GROC-1001.',
      'Unit: ginne ki ikai — pcs, kg, box, bag. Category aur Supplier list se chun lo; + New category se nayi ban jati hai.',
      'Cost (Rs): khareed qeemat. Sale (Rs): bechne ki qeemat — munafa system khud hisaab kar lega.',
      'Stock: is waqt kitna para hai. Reorder: stock itna reh jaye to alert aa jayega.',
      'Koi product kholo to uska barcode label milega, aur galti ho to Edit se theek kar sakte ho.',
    ],
    exampleEn: 'Example: Cost 1450, Sale 1650, Stock 40, Reorder 10 — at 10 bags left, Dashboard alerts you to order more.',
    exampleUr: 'Example: Cost 1450, Sale 1650, Stock 40, Reorder 10 — 10 bag reh jayein to Dashboard alert dega ke aur mangwa lo.',
  ),
  _Section(
    icon: Icons.local_shipping_rounded,
    color: Color(0xFF7C3AED),
    target: 2,
    titleEn: 'Suppliers — who you buy from',
    titleUr: 'Suppliers — kis se maal lete ho',
    linesEn: [
      'Add each supplier with name, contact person, phone and city.',
      'Every product is linked to a supplier, so you always know who to call for reordering.',
    ],
    linesUr: [
      'Har supplier ka naam, contact banda, phone aur sheher add karo.',
      'Har product supplier se jura hota hai, taake reorder ke waqt pata ho kis ko phone karna hai.',
    ],
    exampleEn: 'Example: Al-Noor Traders supplies your rice and grocery items.',
    exampleUr: 'Example: Al-Noor Traders se chawal aur grocery ka maal aata hai.',
  ),
  _Section(
    icon: Icons.people_alt_rounded,
    color: Color(0xFF2563EB),
    target: 6,
    titleEn: 'Customers — buyers and udhaar',
    titleUr: 'Customers — khareedar aur udhaar',
    linesEn: [
      'Add customers with name and phone. Their outstanding balance (udhaar) is tracked automatically.',
      'The credit bar shows how much of their credit limit is used.',
    ],
    linesUr: [
      'Customer ka naam aur phone add karo. Unka udhaar (outstanding) khud hisaab hota rehta hai.',
      'Credit wali bar batati hai ke unki udhaar limit kitni istemal ho gayi hai.',
    ],
    exampleEn: 'Example: Ahmed Store owes Rs 10,000 — it shows on his card until paid.',
    exampleUr: 'Example: Ahmed Store ke Rs 10,000 udhaar hain — jab tak ada na hon, uske card par nazar aayenge.',
  ),
  _Section(
    icon: Icons.receipt_long_rounded,
    color: Color(0xFFD97706),
    target: 4,
    titleEn: 'Purchase Orders — buying stock',
    titleUr: 'Purchase Orders — maal khareedna',
    linesEn: [
      'Create an order for a supplier and add the items and quantities.',
      'When the goods arrive, mark the order Received — stock increases automatically.',
    ],
    linesUr: [
      'Supplier ke liye order banao aur cheezein aur tadaad add karo.',
      'Maal aa jaye to order ko Received kar do — stock khud barh jayega.',
    ],
    exampleEn: 'Example: Rice stock 40, purchase order of 50 received → stock becomes 90.',
    exampleUr: 'Example: Chawal stock 40 tha, 50 ka purchase order receive hua → stock 90 ho gaya.',
  ),
  _Section(
    icon: Icons.point_of_sale_rounded,
    color: Color(0xFF059669),
    target: 5,
    titleEn: 'Sales Orders — selling stock',
    titleUr: 'Sales Orders — maal bechna',
    linesEn: [
      'Create an order for a customer and add items. Move it stage by stage: confirmed, packed, shipped, delivered.',
      'When shipped, stock decreases automatically — no manual counting.',
    ],
    linesUr: [
      'Customer ke liye order banao aur cheezein add karo. Phir stage by stage aage barhao: confirmed, packed, shipped, delivered.',
      'Ship hote hi stock khud ghat jata hai — haath se ginna nahi parta.',
    ],
    exampleEn: 'Example: Rice stock 90, sales order of 20 shipped → stock becomes 70.',
    exampleUr: 'Example: Chawal stock 90 tha, 20 ka sales order ship hua → stock 70 reh gaya.',
  ),
  _Section(
    icon: Icons.assignment_return_rounded,
    color: Color(0xFFDB2777),
    target: 7,
    titleEn: 'Returns — goods coming back',
    titleUr: 'Returns — wapas aaya maal',
    linesEn: [
      'Record returned items against the customer/order.',
      'Restock puts sellable items back into stock automatically.',
    ],
    linesUr: [
      'Wapas aayi cheez customer/order ke against record karo.',
      'Restock karne se bikne wala maal khud stock mein wapas aa jata hai.',
    ],
  ),
  _Section(
    icon: Icons.notifications_rounded,
    color: Color(0xFFDC2626),
    target: 10,
    titleEn: 'Alerts — what needs attention',
    titleUr: 'Alerts — kis cheez par dhyaan do',
    linesEn: [
      'The bell shows out-of-stock and low-stock products, plus overdue purchase and sales orders.',
      'Check alerts every morning before opening the shop.',
    ],
    linesUr: [
      'Ghanti walay button mein khatam hua stock, kam stock, aur late orders nazar aate hain.',
      'Roz subah dukaan kholne se pehle alerts dekh liya karo.',
    ],
  ),
  _Section(
    icon: Icons.assessment_rounded,
    color: Color(0xFF0891B2),
    target: 8,
    titleEn: 'Reports — numbers that matter',
    titleUr: 'Reports — kaam ke number',
    linesEn: [
      'The donut shows each category share of stock value; bars below show the same with percentages.',
      'Top products by value, a reorder list with suggested quantities, and CSV export for Excel.',
    ],
    linesUr: [
      'Donut graph har category ka hissa dikhata hai; neechay wali bars wahi cheez % ke sath batati hain.',
      'Sab se qeemti products, reorder list tajweez shuda tadaad ke sath, aur Excel ke liye CSV export.',
    ],
  ),
  _Section(
    icon: Icons.wb_sunny_rounded,
    color: Color(0xFFF59E0B),
    target: 0,
    titleEn: 'Daily routine',
    titleUr: 'Roz ka kaam',
    linesEn: [
      'Morning: open Dashboard, check alerts.',
      'Sale happens: make a Sales Order. Goods arrive: receive the Purchase Order.',
      'Evening: glance at Reports — what sold, what to reorder tomorrow.',
    ],
    linesUr: [
      'Subah: Dashboard kholo, alerts dekho.',
      'Sale ho to Sales Order banao. Maal aaye to Purchase Order receive karo.',
      'Shaam: Reports par ek nazar — kya bika, kal kya mangwana hai.',
    ],
  ),
  _Section(
    icon: Icons.help_rounded,
    color: Color(0xFF475569),
    target: 0,
    titleEn: 'Common questions',
    titleUr: 'Aam sawal',
    linesEn: [
      'Stock looks wrong? Open the product and Edit it, or record a stock movement with the reason.',
      'On mobile, open the link in Chrome and tap Add to Home Screen — it works like an app.',
      'The app currently shows sample demo data; replace it with your own products to start for real.',
    ],
    linesUr: [
      'Stock ghalat lag raha hai? Product khol kar Edit kar lo, ya wajah ke sath stock movement record kar do.',
      'Mobile par link Chrome mein kholo aur Add to Home Screen dabao — app ki tarah chalega.',
      'App mein abhi namuna (demo) data hai; apne asal products dalo to asal kaam shuru ho jayega.',
    ],
  ),
];
