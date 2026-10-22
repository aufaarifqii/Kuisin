// GENERATED: ikon garis sesuai desain Kuisin v3 (stroke 2px, ujung bulat).
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

const _svgHead =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">';

const _bodies = <String, String>{
  'atom': '<circle cx="12" cy="12" r="1.6"/><ellipse cx="12" cy="12" rx="9" ry="3.6"/><ellipse cx="12" cy="12" rx="9" ry="3.6" transform="rotate(60 12 12)"/><ellipse cx="12" cy="12" rx="9" ry="3.6" transform="rotate(120 12 12)"/>',
  'leaf': '<path d="M5 19c0-8 5-14 15-15-1 10-7 15-15 15z"/><path d="M5 19l7-7"/>',
  'landmark': '<path d="M3 9l9-5 9 5M5 9v9M9.5 9v9M14.5 9v9M19 9v9M3 20h18"/>',
  'map': '<path d="M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2z"/><path d="M9 4v14M15 6v14"/>',
  'chat': '<path d="M4 5h16v11H9l-5 4z"/><path d="M8 9h8M8 12h5"/>',
  'palette': '<path d="M12 3a9 9 0 1 0 0 18c1.1 0 1.5-.8 1.5-1.5 0-.9-.7-1.3-.7-2.2 0-.9.7-1.6 1.6-1.6H16a5 5 0 0 0 5-5C21 6.6 17 3 12 3z"/><circle cx="7.5" cy="11" r="1"/><circle cx="10" cy="7" r="1"/><circle cx="15" cy="7.5" r="1"/>',
  'music': '<path d="M9 18V5l11-2v13"/><circle cx="6.5" cy="18" r="2.5"/><circle cx="17.5" cy="16" r="2.5"/>',
  'code': '<path d="M8 7l-5 5 5 5M16 7l5 5-5 5M14 4l-4 16"/>',
  'ball': '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3v18M5.6 5.6c3 3 3 9.8 0 12.8M18.4 5.6c-3 3-3 9.8 0 12.8"/>',
  'heart': '<path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z"/>',
  'trophy': '<path d="M8 4h8v5a4 4 0 0 1-8 0z"/><path d="M8 6H5a3 3 0 0 0 3 4M16 6h3a3 3 0 0 1-3 4M12 13v4M8 20h8M9.5 17h5"/>',
  'rocket': '<path d="M12 3c3 2 5 5.5 5 10l-2 3H9l-2-3c0-4.5 2-8 5-10z"/><circle cx="12" cy="10" r="1.6"/><path d="M9 16l-2 4 3-1M15 16l2 4-3-1"/>',
  'cap': '<path d="M2 9l10-5 10 5-10 5z"/><path d="M6 11v5c3 2 9 2 12 0v-5M22 9v6"/>',
  'alert': '<path d="M12 4l9 16H3z"/><path d="M12 10v4M12 17v.01"/>',
  'arrow': '<path d="M5 12h14M13 6l6 6-6 6"/>',
  'book': '<path d="M5 4h11a3 3 0 0 1 3 3v13H8a3 3 0 0 1-3-3zM5 17a3 3 0 0 1 3-3h11"/>',
  'cam': '<path d="M4 8.5A2.5 2.5 0 0 1 6.5 6h1.2l1.3-2h6l1.3 2h1.2A2.5 2.5 0 0 1 20 8.5v8a2.5 2.5 0 0 1-2.5 2.5h-11A2.5 2.5 0 0 1 4 16.5z"/><circle cx="12" cy="12.5" r="3.4"/>',
  'check': '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
  'chev': '<path d="M9 5l7 7-7 7"/>',
  'clip': '<path d="M9 4h6v3H9zM7 5.5H6a1 1 0 0 0-1 1V20a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V6.5a1 1 0 0 0-1-1h-1M9 14l2 2 4-4"/>',
  'close': '<path d="M6 6l12 12M18 6L6 18"/>',
  'cloud': '<path d="M7 18a4.5 4.5 0 0 1-.6-8.96A6 6 0 0 1 18 9.5a4 4 0 0 1-.5 8.5z"/>',
  'copy': '<rect x="9" y="9" width="11" height="11" rx="2.5"/><path d="M15 9V6.5A2.5 2.5 0 0 0 12.5 4h-6A2.5 2.5 0 0 0 4 6.5v6A2.5 2.5 0 0 0 6.5 15H9"/>',
  'dash': '<rect x="4" y="4" width="7" height="9" rx="2"/><rect x="13" y="4" width="7" height="5" rx="2"/><rect x="13" y="11" width="7" height="9" rx="2"/><rect x="4" y="15" width="7" height="5" rx="2"/>',
  'down': '<path d="M6 10l6 6 6-6"/>',
  'download': '<path d="M12 4v11M7 11l5 5 5-5M5 20h14"/>',
  'edit': '<path d="M4 20h4L19 9l-4-4L4 16zM13.5 6.5l4.5 4.5"/>',
  'exit': '<path d="M10 4H6a1 1 0 0 0-1 1v14a1 1 0 0 0 1 1h4M14 8l4 4-4 4M18 12H9"/>',
  'eye': '<path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12z"/><circle cx="12" cy="12" r="3"/>',
  'eyeoff': '<path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12z"/><circle cx="12" cy="12" r="3"/><path d="M4 4l16 16"/>',
  'file': '<path d="M7 3h7l5 5v11a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM14 3v5h5"/>',
  'home': '<path d="M4 11l8-7 8 7v8a1 1 0 0 1-1 1h-4v-6H9v6H5a1 1 0 0 1-1-1z"/>',
  'hourglass': '<path d="M7 3h10v3.5L12 12l5 5.5V21H7v-3.5L12 12 7 6.5z"/>',
  'img': '<rect x="3.5" y="4.5" width="17" height="15" rx="3"/><circle cx="9" cy="10" r="1.8"/><path d="M4 17l5-4.5 4 3.5 3-2.5 4 3.5"/>',
  'info': '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8v.01"/>',
  'key': '<circle cx="8" cy="15" r="3.8"/><path d="M10.8 12.2L20 3M16 7l3 3"/>',
  'left': '<path d="M15 5l-7 7 7 7"/>',
  'share': '<path d="M11 15V4M7 8l4-4 4 4M4 14v4a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-4"/>',
  'sort': '<path d="M7 5v14M4 16l3 3 3-3M17 19V5M14 8l3-3 3 3"/>',
  'undo': '<path d="M9 14L4 9l5-5M4 9h10a6 6 0 0 1 0 12h-2"/>',
  'shield': '<path d="M12 3l7 3v5.5c0 4.4-3 7.7-7 9.5-4-1.8-7-5.1-7-9.5V6z"/>',
  'lock': '<rect x="5" y="11" width="14" height="9" rx="2.5"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>',
  'mail': '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="M4 7l8 6 8-6"/>',
  'minus': '<path d="M5 12h14"/>',
  'calc': '<rect x="5" y="3.5" width="14" height="17" rx="3"/><path d="M8.5 8h7M9 12.5h.01M12 12.5h.01M15 12.5h.01M9 16h.01M12 16h.01M15 16h.01"/>',
  'flask': '<path d="M9 3h6M10 3v6l-5 9a2 2 0 0 0 1.8 3h10.4A2 2 0 0 0 19 18l-5-9V3"/>',
  'circlecheck': '<circle cx="12" cy="12" r="8.5"/><path d="M8.5 12.5l2.5 2.5 4.5-5"/>',
  'down2': '<path d="M12 5v14M6 13l6 6 6-6"/>',
  'up2': '<path d="M12 19V5M6 11l6-6 6 6"/>',
  'bullets': '<path d="M9 6h11M9 12h11M9 18h11M4.5 6h.01M4.5 12h.01M4.5 18h.01"/>',
  'hub': '<circle cx="12" cy="12" r="2.5"/><circle cx="5" cy="6" r="2"/><circle cx="19" cy="6" r="2"/><circle cx="12" cy="20" r="2"/><path d="M10 10.5L6.5 7.5M14 10.5l3.5-3M12 14.5V18"/>',
  'dots': '<circle cx="5" cy="12" r="1.6"/><circle cx="12" cy="12" r="1.6"/><circle cx="19" cy="12" r="1.6"/>',
  'lines': '<path d="M5 7h14M5 12h14M5 17h9"/>',
  'play': '<path d="M8 5.5v13l11-6.5z"/>',
  'bulb': '<path d="M9 18h6M10 21h4M12 3a6 6 0 0 0-3.5 10.9c.6.5 1 1.2 1 2.1h5c0-.9.4-1.6 1-2.1A6 6 0 0 0 12 3z"/>',
  'globe': '<circle cx="12" cy="12" r="8.5"/><path d="M3.5 12h17M12 3.5c2.5 2.5 3.5 5.5 3.5 8.5s-1 6-3.5 8.5c-2.5-2.5-3.5-5.5-3.5-8.5s1-6 3.5-8.5z"/>',
  'upload': '<path d="M12 16V5M7 10l5-5 5 5M5 20h14"/>',
  'radioon': '<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="3.5"/>',
  'radiooff': '<circle cx="12" cy="12" r="8.5"/>',
  'circleminus': '<circle cx="12" cy="12" r="8.5"/><path d="M8 12h8"/>',
  'repeat': '<path d="M4 11V9a3 3 0 0 1 3-3h12M16 3l3 3-3 3M20 13v2a3 3 0 0 1-3 3H5M8 21l-3-3 3-3"/>',
  'title': '<path d="M5 6h14M12 6v13M9 19h6"/>',
  'upfile': '<path d="M7 3h7l5 5v11a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM14 3v5h5M12 17v-5M9.5 14.5l2.5-2.5 2.5 2.5"/>',
  'zoom': '<circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5M11 8.5v5M8.5 11h5"/>',
  'person': '<circle cx="12" cy="8" r="3.6"/><path d="M5 20c0-3.6 3-6 7-6s7 2.4 7 6"/>',
  'plus': '<path d="M12 5v14M5 12h14"/>',
  'refresh': '<path d="M20 12a8 8 0 1 1-2.5-5.8M20 4v5h-5"/>',
  'search': '<circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/>',
  'send': '<path d="M4 12l16-8-6 16-3-7z"/>',
  'sparkle': '<path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8zM19 16l.8 2.2L22 19l-2.2.8L19 22l-.8-2.2L16 19l2.2-.8z"/>',
  'star': '<path d="M12 2.5l2.9 6.1 6.6.9-4.8 4.7 1.2 6.6-5.9-3.2-5.9 3.2 1.2-6.6-4.8-4.7 6.6-.9z"/>',
  'timer': '<circle cx="12" cy="13" r="7.5"/><path d="M12 9v4l2.5 1.5M9.5 3h5"/>',
  'trash': '<path d="M5 7h14M10 7V4h4v3M7 7l1 13h8l1-13"/>',
  'trend': '<path d="M4 16l5-5 4 4 7-8M15 7h5v5"/>',
  'up': '<path d="M6 14l6-6 6 6"/>',
  'users': '<circle cx="9" cy="8" r="3.2"/><path d="M3 20c0-3.3 2.7-5.5 6-5.5s6 2.2 6 5.5M16 5.2a3 3 0 0 1 0 5.6M18 14.7c2 .6 3.5 2.4 3.5 5.3"/>',
};

final Map<IconData, String> _iconToName = <IconData, String>{
  Icons.dashboard: 'dash',
  Icons.dashboard_outlined: 'dash',
  Icons.grid_view_rounded: 'dash',
  Icons.quiz: 'book',
  Icons.quiz_outlined: 'book',
  Icons.menu_book_rounded: 'book',
  Icons.book_rounded: 'book',
  Icons.class_: 'users',
  Icons.class_outlined: 'users',
  Icons.groups_rounded: 'users',
  Icons.group_add_rounded: 'users',
  Icons.people_outline_rounded: 'users',
  Icons.school_rounded: 'users',
  Icons.school_outlined: 'users',
  Icons.grading: 'clip',
  Icons.grading_outlined: 'clip',
  Icons.grading_rounded: 'clip',
  Icons.assignment_outlined: 'clip',
  Icons.assignment_turned_in_outlined: 'clip',
  Icons.assignment_turned_in: 'clip',
  Icons.check_circle_outline: 'circlecheck',
  Icons.check_circle_outline_rounded: 'circlecheck',
  Icons.check_circle_rounded: 'circlecheck',
  Icons.arrow_downward_rounded: 'down2',
  Icons.arrow_upward_rounded: 'up2',
  Icons.format_list_bulleted_rounded: 'bullets',
  Icons.hub_outlined: 'hub',
  Icons.more_horiz_rounded: 'dots',
  Icons.notes_rounded: 'lines',
  Icons.play_arrow_rounded: 'play',
  Icons.psychology_outlined: 'bulb',
  Icons.public_rounded: 'globe',
  Icons.publish_rounded: 'upload',
  Icons.radio_button_checked_rounded: 'radioon',
  Icons.radio_button_unchecked_rounded: 'radiooff',
  Icons.remove_circle_outline_rounded: 'circleminus',
  Icons.repeat_rounded: 'repeat',
  Icons.title_rounded: 'title',
  Icons.upload_file_rounded: 'upfile',
  Icons.zoom_in_rounded: 'zoom',
  Icons.home_rounded: 'home',
  Icons.calculate_rounded: 'calc',
  Icons.science_rounded: 'flask',
  Icons.home_outlined: 'home',
  Icons.groups_outlined: 'users',
  Icons.arrow_back_rounded: 'left',
  Icons.chevron_left_rounded: 'left',
  Icons.shield_outlined: 'shield',
  Icons.arrow_forward_rounded: 'arrow',
  Icons.check_rounded: 'check',
  Icons.add_rounded: 'plus',
  Icons.remove_rounded: 'minus',
  Icons.close_rounded: 'close',
  Icons.clear_rounded: 'close',
  Icons.refresh_rounded: 'refresh',
  Icons.chevron_right_rounded: 'chev',
  Icons.expand_more_rounded: 'down',
  Icons.expand_less_rounded: 'up',
  Icons.timer_outlined: 'timer',
  Icons.timer_off_outlined: 'timer',
  Icons.hourglass_top_rounded: 'hourglass',
  Icons.key_rounded: 'key',
  Icons.vpn_key_outlined: 'key',
  Icons.delete_outline_rounded: 'trash',
  Icons.warning_amber_rounded: 'alert',
  Icons.image_rounded: 'img',
  Icons.broken_image_rounded: 'img',
  Icons.copy_rounded: 'copy',
  Icons.auto_awesome_rounded: 'sparkle',
  Icons.visibility_outlined: 'eye',
  Icons.visibility_off_outlined: 'eyeoff',
  Icons.star_rounded: 'star',
  Icons.search_rounded: 'search',
  Icons.send_rounded: 'send',
  Icons.edit_rounded: 'edit',
  Icons.edit_outlined: 'edit',
  Icons.edit_note_rounded: 'edit',
  Icons.save_alt_rounded: 'download',
  Icons.save_rounded: 'download',
  Icons.file_download_outlined: 'download',
  Icons.picture_as_pdf_rounded: 'file',
  Icons.description_rounded: 'file',
  Icons.description_outlined: 'file',
  Icons.email_outlined: 'mail',
  Icons.lock_outline: 'lock',
  Icons.lock_outline_rounded: 'lock',
  Icons.lock_reset_rounded: 'lock',
  Icons.lock_reset_outlined: 'lock',
  Icons.info_outline: 'info',
  Icons.info_outline_rounded: 'info',
  Icons.error_outline: 'info',
  Icons.error_outline_rounded: 'info',
  Icons.help_outline_rounded: 'info',
  Icons.camera_alt_rounded: 'cam',
  Icons.photo_camera_outlined: 'cam',
  Icons.image_outlined: 'img',
  Icons.undo_rounded: 'undo',
  Icons.sort_rounded: 'sort',
  Icons.share_rounded: 'share',
  Icons.person_outline: 'person',
  Icons.logout_outlined: 'exit',
  Icons.exit_to_app_rounded: 'exit',
  Icons.bar_chart_rounded: 'trend',
  Icons.leaderboard_outlined: 'trend',
  Icons.analytics_outlined: 'trend',
  Icons.cloud_done_rounded: 'cloud',
  Icons.cloud_sync_rounded: 'cloud',
};

/// Pengganti `Icon` yang memakai ikon garis desain bila tersedia,
/// dan kembali ke ikon Material bila tidak ada padanannya.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  }) : svgName = null;

  /// Pakai ikon desain langsung lewat namanya (mis. dari KuisinIcons).
  const AppIcon.named(
    String this.svgName, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  }) : icon = null;

  /// Apakah nama ikon desain ini tersedia.
  static bool hasName(String name) => _bodies.containsKey(name);

  final IconData? icon;
  final String? svgName;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24.0;
    final c = color ?? theme.color ?? const Color(0xFF2E1E17);
    final name = svgName ?? (icon == null ? null : _iconToName[icon]);
    final body = name == null ? null : _bodies[name];
    if (body == null) {
      return Icon(icon, size: s, color: color, semanticLabel: semanticLabel);
    }
    // Align + SizedBox: menjaga ukuran ikon tetap `size` walaupun induknya
    // memberi batas ketat (mis. Container 48x48 atau prefixIcon TextField).
    return Align(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox(
        width: s,
        height: s,
        child: SvgPicture.string(
          '$_svgHead$body</svg>',
          width: s,
          height: s,
          colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
          semanticsLabel: semanticLabel,
        ),
      ),
    );
  }
}
