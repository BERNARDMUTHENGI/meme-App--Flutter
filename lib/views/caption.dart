import 'package:flutter/material.dart';

class ExpandableCaption extends StatefulWidget {
  final String caption;
  final TextStyle style;
  final int maxChars; // <-- how many characters before truncation

  const ExpandableCaption({
    super.key,
    required this.caption,
    required this.style,
    this.maxChars = 0, // <-- default truncation length
  });

  @override
  _ExpandableCaptionState createState() => _ExpandableCaptionState();
}

class _ExpandableCaptionState extends State<ExpandableCaption> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    // Determine if caption is longer than allowed
    final bool isLong = widget.caption.length > widget.maxChars;

    // Show either truncated or full text
    final displayText = !_isExpanded && isLong
        ? '${widget.caption.substring(0, widget.maxChars)}'
        : widget.caption;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0), // <-- More whitespace
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            displayText,
            style: widget.style,
            textAlign: TextAlign.left, // or TextAlign.center if you prefer
          ),
          if (isLong)
            GestureDetector(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              child: Padding(
                padding: const EdgeInsets.only(top: 4.0), // <-- small gap
                child: Text(
                  _isExpanded ? "..." : "...",
                  style: const TextStyle(
                    color: Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
