import 'package:flutter/material.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/forum/pages/forum_page.dart';
import 'package:thriftio_mobile/features/news/pages/news_page.dart';
import 'package:thriftio_mobile/shared/widgets/thriftio_app_bar.dart';

enum CommunitySection {
  forum('Forum'),
  news('Berita');

  const CommunitySection(this.label);

  final String label;
}

class CommunityPage extends StatelessWidget {
  const CommunityPage({
    super.key,
    required this.selectedSection,
    required this.onSectionChanged,
  });

  final CommunitySection selectedSection;
  final ValueChanged<CommunitySection> onSectionChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Scaffold(
      appBar: const ThriftioAppBar(title: 'Komunitas'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border, width: 1.5),
              ),
              child: Row(
                children: [
                  for (final section in CommunitySection.values)
                    Expanded(
                      child: _SectionSwitchButton(
                        label: section.label,
                        selected: selectedSection == section,
                        onTap: () => onSectionChanged(section),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: selectedSection.index,
              children: const [ForumPage(), NewsPage()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionSwitchButton extends StatelessWidget {
  const _SectionSwitchButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.mustard : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: selected
                ? Border.all(color: c.border, width: 1.5)
                : Border.all(color: Colors.transparent, width: 1.5),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: c.shadow,
                      offset: const Offset(1.5, 1.5),
                      blurRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? AppColors.ink : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
