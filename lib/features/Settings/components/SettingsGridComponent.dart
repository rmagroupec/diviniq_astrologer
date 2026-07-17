import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/features/Settings/BankDetails.dart';
import 'package:astrologer_app/features/Settings/DownloadForm16A.dart';
import 'package:astrologer_app/features/Settings/GalleryScreen.dart';
import 'package:astrologer_app/features/Settings/Invoice.dart';
import 'package:astrologer_app/features/Settings/MyMembership.dart';
import 'package:astrologer_app/features/Settings/PaySlipScreen.dart';
import 'package:astrologer_app/features/Settings/PriceChangeRequest.dart';
import 'package:astrologer_app/features/Settings/ReferAstrologer.dart';
import 'package:astrologer_app/features/Settings/TermsAndConditions.dart';
import 'package:astrologer_app/features/Settings/TrainingVideos.dart';
import 'package:astrologer_app/features/Settings/UpdatePhoneNumber.dart';
import 'package:astrologer_app/features/Settings/UpdateBillingAddress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

class SettingsIconGrid extends StatelessWidget {
  const SettingsIconGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> menuItems = [
      {
        "icon": "phone-call.svg",
        "label": "Update Phone Number",
        "page": const Updatephonenumber(),
      },
      
      {
        "icon": "videos.svg",
        "label": "Training Videos",
        "page": const TrainingVideosScreen(),
      },
      {
        "icon": "terms-and-conditions.svg",
        "label": "Terms & Conditions",
        "page": const TermsAndConditionScreen(), // replace
      },
      {
        "icon": "bank.svg",
        "label": "Bank Details",
        "page": const Bankdetails(), // replace
      },
      {
        "icon": "price-tag.svg",
        "label": "Price Change Request",
        "page": const Pricechangerequest(), // replace
      },
      {
        "icon": "price-tag.svg",
        "label": "Download Form 16A",
        "page": const Downloadform16a(),
      },
      {
        "icon": "download-file.svg",
        "label": "Pay Slip",
        "page": const Payslipscreen(), // replace
      },
      
      {
        "icon": "review.svg",
        "label": "Refer an Astrologer",
        "page": const Referastrologer(),
      },
      {
        "icon": "gallery.svg",
        "label": "Gallery",
        "page": const Galleryscreen(), // replace
      },
      {
        "icon": "bill.svg",
        "label": "Update Billing Address",
        "page": const UpdateBillingAddress(), // replace
      },
      {
        "icon": "invoice.svg",
        "label": "Invoice",
        "page": const Invoice(),
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(6)),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: FigmaSize.h(14),
        crossAxisSpacing: FigmaSize.w(14),
        childAspectRatio: 0.82,
      ),
      itemCount: menuItems.length,
      itemBuilder: (context, index) {
        return _PremiumSettingsTile(
          iconPath: "assets/images/${menuItems[index]['icon']}",
          label: menuItems[index]['label']!,
          // Cycle through the brand accents so the grid doesn't look
          // monochrome — deterministic per-index, not random, so it's
          // stable across rebuilds.
          accentIndex: index,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => menuItems[index]['page']),
            );
          },
        );
      },
    );
  }
}

class _PremiumSettingsTile extends StatefulWidget {
  final String iconPath;
  final String label;
  final int accentIndex;
  final VoidCallback onTap;

  const _PremiumSettingsTile({
    required this.iconPath,
    required this.label,
    required this.accentIndex,
    required this.onTap,
  });

  @override
  State<_PremiumSettingsTile> createState() => _PremiumSettingsTileState();
}

class _PremiumSettingsTileState extends State<_PremiumSettingsTile> {
  bool _pressed = false;

  static const List<List<Color>> _accentSets = [
    [AppTheme.divinGolden, AppTheme.divinPurple],
    [AppTheme.divinMagenta, AppTheme.divinPurple],
    [AppTheme.divinOrange, AppTheme.divinGolden],
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final gradient = _accentSets[widget.accentIndex % _accentSets.length];

    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
            boxShadow: [
              BoxShadow(
                color: AppTheme.divinPurple.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradient,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: gradient.last.withOpacity(0.30),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(11),
                child: SvgPicture.asset(
                  widget.iconPath,
                  colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                ),
              ),
              const SizedBox(height: 9),
              Text(
                widget.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: c.text,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}