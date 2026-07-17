import 'package:astrologer_app/core/config/theme_config.dart';
import 'package:astrologer_app/core/utils/size_config.dart';
import 'package:astrologer_app/service/apiService.dart';

import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';

class TermsAndConditionScreen extends StatelessWidget {
  const TermsAndConditionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c      = context.colors;
    final isDark = context.isDark;

    return Scaffold(
      backgroundColor: c.bg,

      /// AppBar
      appBar: AppBar(
        title: const Text('Terms & Conditions', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: AppTheme.divinPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [AppTheme.divinPurple, Color(0xFF5B2569)],
            ),
          ),
        ),
      ),

      /// Body
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: FigmaSize.w(20), vertical: FigmaSize.h(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            /// Heading
            Row(
              children: [
                Container(
                  width: 4, height: 18,
                  decoration: BoxDecoration(color: AppTheme.divinPurple, borderRadius: BorderRadius.circular(2)),
                ),
                SizedBox(width: FigmaSize.w(8)),
                Text(
                  'Terms of Use',
                  style: TextStyle(fontSize: FigmaSize.w(19), fontWeight: FontWeight.w800, color: c.text),
                ),
              ],
            ),

            SizedBox(height: FigmaSize.h(14)),

            /// HTML from API
            Expanded(
              child: FutureBuilder<String>(
                future: ApiService().TermsAndCondition(context),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator(color: AppTheme.divinPurple));
                  }

                  if (snapshot.hasError || !snapshot.hasData || snapshot.data!.trim().isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 72, height: 72,
                            decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.divinMagenta.withOpacity(0.10)),
                            child: Icon(Icons.error_outline_rounded, color: AppTheme.divinMagenta, size: 32),
                          ),
                          SizedBox(height: FigmaSize.h(14)),
                          Text('Could not load Terms & Conditions', style: TextStyle(color: c.text, fontWeight: FontWeight.w600)),
                          SizedBox(height: FigmaSize.h(4)),
                          Text('Please check your connection and try again', style: TextStyle(color: c.subText, fontSize: FigmaSize.w(12))),
                        ],
                      ),
                    );
                  }

                  return SingleChildScrollView(
                    padding: EdgeInsets.only(bottom: FigmaSize.h(24)),
                    child: Html(
                      data: snapshot.data!,
                      style: {
                        "body": Style(
                          fontSize: FontSize(FigmaSize.w(13.5)),
                          color: c.text,
                          fontFamily: 'Poppins',
                          lineHeight: const LineHeight(1.6),
                        ),
                        "a": Style(
                          color: AppTheme.divinPurple,
                          textDecoration: TextDecoration.underline,
                        ),
                        "h1, h2, h3": Style(
                          color: c.text,
                          fontWeight: FontWeight.w800,
                        ),
                        "strong, b": Style(
                          color: c.text,
                          fontWeight: FontWeight.w700,
                        ),
                        "li": Style(
                          color: c.text,
                        ),
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}