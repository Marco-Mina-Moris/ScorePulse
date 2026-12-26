import 'package:flutter/material.dart';

/// Keeps a "sample data" label above every screen of a demo build.
class SampleDataFrame extends StatelessWidget {
  final Widget child;

  const SampleDataFrame({super.key, required this.child});

  static const _amber = Color(0xFFFFC857);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Material(
          color: Color(0xFF0D1B2A),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, size: 14, color: _amber),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Sample data: fictional teams and scores',
                      style: TextStyle(
                        color: _amber,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}
